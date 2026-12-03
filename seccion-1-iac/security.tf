resource "aws_security_group" "devops_sg" {
  name        = "devops-junior-test-sg"
  description = "Security Group devops-test"
}


resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.devops_sg.id

  description = "Allow SSH only from public IP"

  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"

  cidr_ipv4 = var.my_ip_cidr
}


resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.devops_sg.id

  description = "Allow HTTP from Internet"

  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"

  cidr_ipv4 = "0.0.0.0/0"
}


resource "aws_vpc_security_group_egress_rule" "all_outbound" {
  security_group_id = aws_security_group.devops_sg.id

  description = "Allow outbound traffic"

  ip_protocol = "-1"
  cidr_ipv4   = "0.0.0.0/0"
}