# No port 22. Shell access goes through SSM Session Manager instead,
# so there is no SSH key to lose and nothing listening for brute force.
resource "aws_security_group" "web" {
  name        = "${var.project}-web"
  description = "HTTP from anywhere, Grafana from admin IP only"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${var.project}-web-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.web.id
  description       = "Public website"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "grafana" {
  security_group_id = aws_security_group.web.id
  description       = "Grafana, admin only"
  cidr_ipv4         = var.admin_cidr
  ip_protocol       = "tcp"
  from_port         = 3000
  to_port           = 3000
}

# Outbound is needed for ECR pulls, dnf updates and the SSM agent
resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
