# Always the latest Amazon Linux 2023 image, no hardcoded AMI IDs
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_instance" "web" {
  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.web.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    deploy_script = file("${path.module}/../scripts/deploy.sh")
  })
  # Changing deploy.sh rebuilds the instance, which gives it a new ID.
  # After that apply, update the INSTANCE_ID variable in GitHub.
  user_data_replace_on_change = true

  # IMDSv2 only
  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  tags = { Name = "${var.project}-web" }

  lifecycle {
    # A new AMI shouldn't silently replace the running server on the next apply
    ignore_changes = [ami]
  }
}
