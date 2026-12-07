// CI Pipeline: builds images → smoke tests → pushes to Docker Hub → triggers CD pipeline
pipeline {
    agent { label 'rootless-user-agent' }

    options {
        timeout(time: 25, unit: 'MINUTES')
    }

    environment {
        APP_NAME    = 'bugtracker'
        EC2_IP      = credentials('aws-ec2-ip')  // Used to bake VITE_API_URL into frontend build
        CD_JOB_NAME = 'task-tracker-cd'          // Must match your CD pipeline job name in Jenkins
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

        // ── 5. Trigger CD Pipeline ────────────────────────────────
        stage('Trigger CD') {
            steps {
                build job: "${CD_JOB_NAME}",
                      parameters: [
                          string(name: 'IMAGE_TAG', value: "${BUILD_NUMBER}")
                      ],
                      wait: false
            }
        }
    }

    post {
        success {
            echo "CI succeeded! Pushed tag ${BUILD_NUMBER} and triggered ${CD_JOB_NAME}."
        }
        failure {
            sh 'docker compose logs --tail 50 || true'
        }
        cleanup {
            // Tear down the local smoke test stack, after the failure logs are printed
            sh 'docker compose down --remove-orphans || true'
        }
    }
}
