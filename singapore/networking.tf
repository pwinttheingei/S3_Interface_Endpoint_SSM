resource "aws_vpc" "hub" {
  cidr_block           = var.hub_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(local.common_tags, { Name = "${var.lab_name}-hub-vpc", Region = var.primary_region })
}

resource "aws_vpc" "spoke1" {
  cidr_block           = var.spoke1_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(local.common_tags, { Name = "${var.lab_name}-spoke1-vpc", Region = var.primary_region })
}

resource "aws_subnet" "hub" {
  count             = 2
  vpc_id            = aws_vpc.hub.id
  cidr_block        = cidrsubnet(var.hub_cidr, 8, count.index)
  availability_zone = var.availability_zones[count.index]
  tags              = merge(local.common_tags, { Name = "${var.lab_name}-hub-private-${count.index + 1}" })
}

resource "aws_subnet" "spoke1" {
  count             = 2
  vpc_id            = aws_vpc.spoke1.id
  cidr_block        = cidrsubnet(var.spoke1_cidr, 8, count.index)
  availability_zone = var.availability_zones[count.index]
  tags              = merge(local.common_tags, { Name = "${var.lab_name}-spoke1-private-${count.index + 1}" })
}

resource "aws_route_table" "hub" {
  vpc_id = aws_vpc.hub.id
  tags   = merge(local.common_tags, { Name = "${var.lab_name}-hub-private-rt" })
}

resource "aws_route_table" "spoke1" {
  vpc_id = aws_vpc.spoke1.id
  tags   = merge(local.common_tags, { Name = "${var.lab_name}-spoke1-private-rt" })
}

resource "aws_route_table_association" "hub" {
  count          = 2
  subnet_id      = aws_subnet.hub[count.index].id
  route_table_id = aws_route_table.hub.id
}

resource "aws_route_table_association" "spoke1" {
  count          = 2
  subnet_id      = aws_subnet.spoke1[count.index].id
  route_table_id = aws_route_table.spoke1.id
}