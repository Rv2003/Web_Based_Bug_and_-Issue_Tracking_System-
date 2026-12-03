# ──────────────────────────────────────────────
#  Latest Ubuntu 24.04 LTS AMI (Canonical)
# ──────────────────────────────────────────────
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# ──────────────────────────────────────────────
#  Default VPC
# ──────────────────────────────────────────────
data "aws_vpc" "default" {
  default = true
}

# ──────────────────────────────────────────────
#  Security Group
#  Opens: SSH (22), HTTP (80), Frontend (3000), Backend API (5000)
# ──────────────────────────────────────────────
resource "aws_security_group" "task_tracker_sg" {
  name        = "${var.app_name}-sg"
  description = "Security group for ${var.app_name} application"
  vpc_id      = data.aws_vpc.default.id

  dynamic "ingress" {
    for_each = [
      { port = 22, desc = "SSH" },
      { port = 80, desc = "HTTP" },
      { port = 3000, desc = "Frontend" },
      { port = 5000, desc = "Backend API" }
    ]
    content {
      description = ingress.value.desc
      from_port   = ingress.value.port
      to_port     = ingress.value.port
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.app_name}-sg"
    Project     = var.app_name
    Environment = var.environment
  }
}

# ──────────────────────────────────────────────
#  SSH Key Pair
# ──────────────────────────────────────────────
resource "aws_key_pair" "task_tracker_key" {
  key_name   = "${var.app_name}-key"
  public_key = file(var.public_key_path)
}

# ──────────────────────────────────────────────
#  EC2 Instance (configured afterward by Ansible)
# ──────────────────────────────────────────────
resource "aws_instance" "vm" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.task_tracker_key.key_name
  vpc_security_group_ids      = [aws_security_group.task_tracker_sg.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
  }

  tags = {
    Name        = "${var.app_name}-ec2"
    Project     = var.app_name
    Environment = var.environment
  }
}

# ──────────────────────────────────────────────
#  Elastic IP — keeps the public IP stable
# ──────────────────────────────────────────────
resource "aws_eip" "public_ip" {
  instance = aws_instance.vm.id
  domain   = "vpc"

  tags = {
    Name        = "${var.app_name}-eip"
    Project     = var.app_name
    Environment = var.environment
  }
}
