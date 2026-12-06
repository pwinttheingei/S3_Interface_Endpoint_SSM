locals {
  common_tags = {
    Project = var.lab_name
    Lab     = "hub-spoke-s3-interface"
    Region  = var.region
  }
}

resource "aws_vpc" "spoke3" {
  cidr_block           = var.spoke3_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(local.common_tags, { Name = "${var.lab_name}-spoke3-vpc" })
}

resource "aws_subnet" "spoke3" {
  count             = 2
  vpc_id            = aws_vpc.spoke3.id
  cidr_block        = cidrsubnet(var.spoke3_cidr, 8, count.index)
  availability_zone = var.availability_zones[count.index]
  tags              = merge(local.common_tags, { Name = "${var.lab_name}-spoke3-private-${count.index + 1}" })
}

resource "aws_route_table" "spoke3" {
  vpc_id = aws_vpc.spoke3.id
  tags   = merge(local.common_tags, { Name = "${var.lab_name}-spoke3-private-rt" })
}

resource "aws_route_table_association" "spoke3" {
  count          = 2
  subnet_id      = aws_subnet.spoke3[count.index].id
  route_table_id = aws_route_table.spoke3.id
}

output "spoke3_vpc_id" {
  value = aws_vpc.spoke3.id
}

output "spoke3_subnet_ids" {
  value = aws_subnet.spoke3[*].id
}

output "spoke3_route_table_id" {
  value = aws_route_table.spoke3.id
}