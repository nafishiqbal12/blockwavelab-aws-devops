output "site_url" {
  value = "http://${aws_instance.web.public_dns}"
}

output "instance_id" {
  description = "Put this in the GitHub repo variable INSTANCE_ID"
  value       = aws_instance.web.id
}

output "ecr_repository_url" {
  value = aws_ecr_repository.web.repository_url
}

output "github_deploy_role_arn" {
  description = "Put this in the GitHub repo variable AWS_ROLE_ARN"
  value       = aws_iam_role.github_deploy.arn
}

output "ssm_session_command" {
  value = "aws ssm start-session --target ${aws_instance.web.id} --region ${var.aws_region}"
}
