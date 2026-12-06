locals {
  ssm_endpoint_names_sg = [
    "com.amazonaws.${var.primary_region}.ssm",
    "com.amazonaws.${var.primary_region}.ssmmessages",
    "com.amazonaws.${var.primary_region}.ec2messages",
  ]

  ssm_endpoint_names_tokyo = [
    "com.amazonaws.${var.tokyo_region}.ssm",
    "com.amazonaws.${var.tokyo_region}.ssmmessages",
    "com.amazonaws.${var.tokyo_region}.ec2messages",
  ]

  ssm_endpoint_names_ireland = [
    "com.amazonaws.${var.ireland_region}.ssm",
    "com.amazonaws.${var.ireland_region}.ssmmessages",
    "com.amazonaws.${var.ireland_region}.ec2messages",
  ]
}

resource "aws_security_group" "ssm_endpoints_sg" {
  for_each = {
    hub    = { vpc_id = aws_vpc.hub.id, cidr_block = var.hub_cidr }
    spoke1 = { vpc_id = aws_vpc.spoke1.id, cidr_block = var.spoke1_cidr }
  }

  name        = "${var.lab_name}-${each.key}-ssm-endpoints"
  description = "Allow HTTPS from private instances to SSM interface endpoints"
  vpc_id      = each.value.vpc_id

  ingress {
    description = "HTTPS from the VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [each.value.cidr_block]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${var.lab_name}-${each.key}-ssm-endpoints" })
}

resource "aws_security_group" "ssm_endpoints_tokyo" {
  provider    = aws.tokyo
  name        = "${var.lab_name}-spoke2-ssm-endpoints"
  description = "Allow HTTPS from Spoke 2 instances to Tokyo SSM interface endpoints"
  vpc_id      = data.terraform_remote_state.tokyo.outputs.spoke2_vpc_id

  ingress {
    description = "HTTPS from Spoke 2 VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.spoke2_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${var.lab_name}-spoke2-ssm-endpoints" })
}

resource "aws_security_group" "ssm_endpoints_ireland" {
  provider    = aws.ireland
  name        = "${var.lab_name}-spoke3-ssm-endpoints"
  description = "Allow HTTPS from Spoke 3 instances to Ireland SSM interface endpoints"
  vpc_id      = data.terraform_remote_state.ireland.outputs.spoke3_vpc_id

  ingress {
    description = "HTTPS from Spoke 3 VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.spoke3_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${var.lab_name}-spoke3-ssm-endpoints" })
}

resource "aws_vpc_endpoint" "ssm_sg" {
  for_each = {
    for combo in flatten([
      for k, v in {
        hub    = { vpc_id = aws_vpc.hub.id, subnet_ids = aws_subnet.hub[*].id, sg_id = aws_security_group.ssm_endpoints_sg["hub"].id }
        spoke1 = { vpc_id = aws_vpc.spoke1.id, subnet_ids = aws_subnet.spoke1[*].id, sg_id = aws_security_group.ssm_endpoints_sg["spoke1"].id }
      } : [
        for ep in local.ssm_endpoint_names_sg : {
          key           = "${k}-${ep}"
          vpc_key       = k
          vpc_id        = v.vpc_id
          subnet_ids    = v.subnet_ids
          sg_id         = v.sg_id
          endpoint_name = ep
        }
      ]
    ]) : combo.key => combo
  }

  vpc_id              = each.value.vpc_id
  service_name        = each.value.endpoint_name
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = each.value.subnet_ids
  security_group_ids  = [each.value.sg_id]

  tags = merge(local.common_tags, {
    Name = "${var.lab_name}-${each.value.vpc_key}-${split(".", each.value.endpoint_name)[2]}"
  })
}

resource "aws_vpc_endpoint" "ssm_tokyo" {
  provider = aws.tokyo
  for_each = toset(local.ssm_endpoint_names_tokyo)

  vpc_id              = data.terraform_remote_state.tokyo.outputs.spoke2_vpc_id
  service_name        = each.value
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = data.terraform_remote_state.tokyo.outputs.spoke2_subnet_ids
  security_group_ids  = [aws_security_group.ssm_endpoints_tokyo.id]

  tags = merge(local.common_tags, {
    Name = "${var.lab_name}-spoke2-${split(".", each.value)[2]}"
  })
}

resource "aws_vpc_endpoint" "ssm_ireland" {
  provider = aws.ireland
  for_each = toset(local.ssm_endpoint_names_ireland)

  vpc_id              = data.terraform_remote_state.ireland.outputs.spoke3_vpc_id
  service_name        = each.value
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = data.terraform_remote_state.ireland.outputs.spoke3_subnet_ids
  security_group_ids  = [aws_security_group.ssm_endpoints_ireland.id]

  tags = merge(local.common_tags, {
    Name = "${var.lab_name}-spoke3-${split(".", each.value)[2]}"
  })
}

resource "aws_security_group" "s3_endpoint" {
  name        = "${var.lab_name}-hub-s3-endpoint"
  description = "Allow HTTPS from spoke VPCs to the centralized S3 interface endpoint"
  vpc_id      = aws_vpc.hub.id

  ingress {
    description = "HTTPS from Spoke 1"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.spoke1_cidr]
  }

  ingress {
    description = "HTTPS from Spoke 2"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.spoke2_cidr]
  }

  ingress {
    description = "HTTPS from Spoke 3"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.spoke3_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${var.lab_name}-hub-s3-endpoint" })
}

resource "aws_vpc_endpoint" "s3" {
  provider            = aws
  vpc_id              = aws_vpc.hub.id
  service_name        = "com.amazonaws.${var.s3_region}.s3"
  service_region      = var.s3_region
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.hub[*].id
  security_group_ids  = [aws_security_group.s3_endpoint.id]
  private_dns_enabled = false

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowLabBucketOperations"
        Effect    = "Allow"
        Principal = "*"
        Action    = ["s3:ListBucket", "s3:GetObject", "s3:PutObject"]
        Resource = [
          "arn:aws:s3:::${aws_s3_bucket.lab.bucket}",
          "arn:aws:s3:::${aws_s3_bucket.lab.bucket}/*",
        ]
      },
    ]
  })

  tags = merge(local.common_tags, { Name = "${var.lab_name}-hub-s3-interface" })
}

resource "aws_route53_zone" "s3" {
  name = "s3.${var.s3_region}.amazonaws.com"

  vpc {
    vpc_id = aws_vpc.hub.id
  }

  tags = local.common_tags
}

resource "aws_route53_zone_association" "spoke1" {
  zone_id = aws_route53_zone.s3.zone_id
  vpc_id  = aws_vpc.spoke1.id
}

resource "aws_route53_record" "s3_wildcard" {
  zone_id = aws_route53_zone.s3.zone_id
  name    = "*"
  type    = "CNAME"
  ttl     = 300
  records = [aws_vpc_endpoint.s3.dns_entry[0].dns_name]
}