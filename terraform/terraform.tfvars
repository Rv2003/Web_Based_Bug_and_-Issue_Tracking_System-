# ──────────────────────────────────────────────────────────────────
#  terraform.tfvars  —  Your environment values
#  !! Add this file to .gitignore — do NOT commit it !!
# ──────────────────────────────────────────────────────────────────

aws_region      = "ap-southeast-2"
app_name        = "task-tracker"
environment     = "dev"
instance_type   = "t2.micro"
public_key_path = "~/.ssh/task_tracker_key.pub"
