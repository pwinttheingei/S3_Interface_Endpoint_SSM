locals {
  common_tags = {
    Project = var.lab_name
    Lab     = "hub-spoke-s3-interface"
    Region  = var.region
  }
}

resource "aws_vpc" "spoke2" {
  cidr_block           = var.spoke2_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(local.common_tags, { Name = "${var.lab_name}-spoke2-vpc" })
}

resource "aws_subnet" "spoke2" {
  count             = 2
  vpc_id            = aws_vpc.spoke2.id
  cidr_block        = cidrsubnet(var.spoke2_cidr, 8, count.index)
  availability_zone = var.availability_zones[count.index]
  tags              = merge(local.common_tags, { Name = "${var.lab_name}-spoke2-private-${count.index + 1}" })
}

resource "aws_route_table" "spoke2" {
  vpc_id = aws_vpc.spoke2.id
  tags   = merge(local.common_tags, { Name = "${var.lab_name}-spoke2-private-rt" })
}

resource "aws_route_table_association" "spoke2" {
  count          = 2
  subnet_id      = aws_subnet.spoke2[count.index].id
  route_table_id = aws_route_table.spoke2.id
}

output "spoke2_vpc_id" {
  value = aws_vpc.spoke2.id
}

output "spoke2_subnet_ids" {
  value = aws_subnet.spoke2[*].id
}

output "spoke2_route_table_id" {
  value = aws_route_table.spoke2.id
}