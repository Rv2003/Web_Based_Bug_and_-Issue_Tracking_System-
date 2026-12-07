// Builds images → smoke tests → pushes to Docker Hub → configures & deploys to AWS EC2 via Ansible
pipeline {
    agent { label 'rootless-user-agent' }

    options {
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        APP_NAME       = 'bugtracker'
        EC2_IP         = credentials('aws-ec2-ip')  // Jenkins secret text: your EC2 Elastic IP
        EC2_USER       = 'ubuntu'
        ANSIBLE_CONFIG = 'ansible/ansible.cfg'
    }

    stages {

        // ── 1. Build ──────────────────────────────────────────────
        stage('Build images') {
            steps {
                sh 'VITE_API_URL="http://${EC2_IP}:5000/api" docker compose build'
            }
        }

        // ── 2. Local Deploy (for smoke test) ──────────────────────
        stage('Deploy locally') {
            steps {
                sh 'docker compose up -d'
            }
        }

        // ── 3. Smoke Test ─────────────────────────────────────────
        stage('Smoke test') {
            steps {
                sh '''
                    for i in $(seq 1 12); do
                        if curl -sf http://localhost:5000/api/issues > /dev/null && \
                           curl -sf http://localhost:3000 > /dev/null; then
                            echo "App is up"
                            exit 0
                        fi
                        echo "Waiting... attempt $i"
                        sleep 5
                    done
                    echo "App did not come up in time"
                    exit 1
                '''
            }
        }

        // ── 4. Push to Docker Hub ─────────────────────────────────
        stage('Push to Docker Hub') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub',
                    usernameVariable: 'DH_USER',
                    passwordVariable: 'DH_TOKEN'
                )]) {
                    sh '''
                        trap 'docker logout' EXIT
                        echo "$DH_TOKEN" | docker login -u "$DH_USER" --password-stdin

                        for name in backend frontend; do
                            docker tag ${APP_NAME}-${name}:latest $DH_USER/${APP_NAME}-${name}:latest
                            docker tag ${APP_NAME}-${name}:latest $DH_USER/${APP_NAME}-${name}:${BUILD_NUMBER}
                            docker push $DH_USER/${APP_NAME}-${name}:latest
                            docker push $DH_USER/${APP_NAME}-${name}:${BUILD_NUMBER}
                        done
                    '''
                }
            }
        }

        // ── 5. Configure AWS EC2 (Ansible) ────────────────────────
        stage('Configure AWS EC2') {
            steps {
                withCredentials([sshUserPrivateKey(
                    credentialsId: 'aws-ec2-ssh-key',
                    keyFileVariable: 'SSH_KEY_FILE'
                )]) {
                    sh '''
                        ansible-playbook \
                            -i "${EC2_IP}," \
                            -u "${EC2_USER}" \
                            --private-key="${SSH_KEY_FILE}" \
                            ansible/playbooks/setup-vm.yml
                    '''
                }
            }
        }

        // ── 6. Deploy to AWS EC2 (Ansible) ────────────────────────
        stage('Deploy to AWS EC2') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub',
                        usernameVariable: 'DH_USER',
                        passwordVariable: 'DH_TOKEN'
                    ),
                    sshUserPrivateKey(
                        credentialsId: 'aws-ec2-ssh-key',
                        keyFileVariable: 'SSH_KEY_FILE'
                    )
                ]) {
                    sh '''
                        ansible-playbook \
                            -i "${EC2_IP}," \
                            -u "${EC2_USER}" \
                            --private-key="${SSH_KEY_FILE}" \
                            -e "dockerhub_user=${DH_USER} app_name=${APP_NAME} image_tag=${BUILD_NUMBER}" \
                            ansible/playbooks/deploy.yml
                    '''
                }
            }
        }

        // ── 7. Seed Demo Data (Ansible) ───────────────────────────
        stage('Seed demo data') {
            steps {
                withCredentials([sshUserPrivateKey(
                    credentialsId: 'aws-ec2-ssh-key',
                    keyFileVariable: 'SSH_KEY_FILE'
                )]) {
                    sh '''
                        ansible all \
                            -i "${EC2_IP}," \
                            -u "${EC2_USER}" \
                            --private-key="${SSH_KEY_FILE}" \
                            -b \
                            -m ansible.builtin.command \
                            -a "chdir=/opt/task-tracker docker compose exec -T backend npm run seed"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo "Pipeline succeeded! App running at http://${EC2_IP}:3000"
        }
        failure {
            sh 'docker compose logs --tail 50 || true'
        }
        cleanup {
            // tear down the local smoke test stack, after the failure logs are printed
            sh 'docker compose down --remove-orphans || true'
        }
    }
}
