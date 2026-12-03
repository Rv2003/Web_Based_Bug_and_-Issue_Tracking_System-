# ──────────────────────────────────────────────
#  Outputs
# ──────────────────────────────────────────────

output "instance_id" {
  description = "EC2 Instance ID"
  value       = aws_instance.vm.id
}

output "public_ip" {
  description = "Elastic public IP of the EC2 instance"
  value       = aws_eip.public_ip.public_ip
}

output "public_dns" {
  description = "Public DNS name of the EC2 instance"
  value       = aws_instance.vm.public_dns
}

output "ssh_command" {
  description = "SSH command to connect to the EC2 instance"
  value       = "ssh -i ~/.ssh/task_tracker_key ubuntu@${aws_eip.public_ip.public_ip}"
}

output "frontend_url" {
  description = "URL to access the React frontend"
  value       = "http://${aws_eip.public_ip.public_ip}:3000"
}

output "backend_url" {
  description = "URL to access the Node.js backend API"
  value       = "http://${aws_eip.public_ip.public_ip}:5000"
}
