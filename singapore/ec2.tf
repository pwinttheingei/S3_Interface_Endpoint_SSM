data "aws_ami" "al2023_sg" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

data "aws_ami" "al2023_tokyo" {
  provider    = aws.tokyo
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

data "aws_ami" "al2023_ireland" {
  provider    = aws.ireland
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

resource "aws_security_group" "instances_sg" {
  for_each = {
    hub    = aws_vpc.hub.id
    spoke1 = aws_vpc.spoke1.id
  }

  name        = "${var.lab_name}-${each.key}-instances"
  description = "Private lab EC2 instance security group"
  vpc_id      = each.value

  ingress {
    description = "ICMP for private connectivity testing"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = local.sg_peer_cidrs
  }

  ingress {
    description = "HTTPS for in-VPC application testing"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = local.sg_peer_cidrs
  }

  ingress {
    description = "HTTP for direct private connectivity testing"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = local.sg_peer_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${var.lab_name}-${each.key}-instances" })
}

resource "aws_security_group" "instances_tokyo" {
  provider    = aws.tokyo
  name        = "${var.lab_name}-spoke2-instances"
  description = "Private lab EC2 instance security group for Spoke 2 (Tokyo)"
  vpc_id      = data.terraform_remote_state.tokyo.outputs.spoke2_vpc_id

  ingress {
    description = "ICMP for private connectivity testing"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = local.sg_peer_cidrs
  }

  ingress {
    description = "HTTPS for in-VPC application testing"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = local.sg_peer_cidrs
  }

  ingress {
    description = "HTTP for direct private connectivity testing"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = local.sg_peer_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${var.lab_name}-spoke2-instances" })
}

resource "aws_security_group" "instances_ireland" {
  provider    = aws.ireland
  name        = "${var.lab_name}-spoke3-instances"
  description = "Private lab EC2 instance security group for Spoke 3 (Ireland)"
  vpc_id      = data.terraform_remote_state.ireland.outputs.spoke3_vpc_id

  ingress {
    description = "ICMP for private connectivity testing"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = local.sg_peer_cidrs
  }

  ingress {
    description = "HTTPS for in-VPC application testing"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = local.sg_peer_cidrs
  }

  ingress {
    description = "HTTP for direct private connectivity testing"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = local.sg_peer_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${var.lab_name}-spoke3-instances" })
}

resource "aws_instance" "lab_sg" {
  for_each = {
    hub = {
      subnet_id = aws_subnet.hub[0].id
      sg_id     = aws_security_group.instances_sg["hub"].id
    }
    spoke1 = {
      subnet_id = aws_subnet.spoke1[0].id
      sg_id     = aws_security_group.instances_sg["spoke1"].id
    }
  }

  ami                         = data.aws_ami.al2023_sg.id
  instance_type               = var.instance_type
  subnet_id                   = each.value.subnet_id
  vpc_security_group_ids      = [each.value.sg_id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y amazon-ssm-agent bind-utils iputils curl
    systemctl enable amazon-ssm-agent
    systemctl restart amazon-ssm-agent
  EOF

  tags = merge(local.common_tags, {
    Name = "${var.lab_name}-${each.key}-ec2"
  })
}

resource "aws_instance" "lab_spoke2" {
  provider                    = aws.tokyo
  ami                         = data.aws_ami.al2023_tokyo.id
  instance_type               = var.instance_type
  subnet_id                   = data.terraform_remote_state.tokyo.outputs.spoke2_subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.instances_tokyo.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y amazon-ssm-agent bind-utils iputils curl
    systemctl enable amazon-ssm-agent
    systemctl restart amazon-ssm-agent
  EOF

  tags = merge(local.common_tags, {
    Name = "${var.lab_name}-spoke2-ec2"
  })
}

resource "aws_instance" "lab_spoke3" {
  provider                    = aws.ireland
  ami                         = data.aws_ami.al2023_ireland.id
  instance_type               = var.instance_type
  subnet_id                   = data.terraform_remote_state.ireland.outputs.spoke3_subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.instances_ireland.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y amazon-ssm-agent bind-utils iputils curl
    systemctl enable amazon-ssm-agent
    systemctl restart amazon-ssm-agent
  EOF

  tags = merge(local.common_tags, {
    Name = "${var.lab_name}-spoke3-ec2"
  })
}