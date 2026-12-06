resource "aws_vpc_peering_connection" "hub_spoke1" {
  vpc_id      = aws_vpc.hub.id
  peer_vpc_id = aws_vpc.spoke1.id
  auto_accept = true
  tags        = merge(local.common_tags, { Name = "${var.lab_name}-hub-spoke1" })
}

resource "aws_vpc_peering_connection" "hub_spoke2" {
  provider    = aws
  vpc_id      = aws_vpc.hub.id
  peer_vpc_id = data.terraform_remote_state.tokyo.outputs.spoke2_vpc_id
  peer_region = var.tokyo_region
  auto_accept = false
  tags        = merge(local.common_tags, { Name = "${var.lab_name}-hub-spoke2" })
}

resource "aws_vpc_peering_connection_accepter" "hub_spoke2" {
  provider                  = aws.tokyo
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke2.id
  auto_accept               = true
  tags                      = merge(local.common_tags, { Name = "${var.lab_name}-hub-spoke2-accepter" })
}

resource "aws_vpc_peering_connection" "hub_spoke3" {
  provider    = aws
  vpc_id      = aws_vpc.hub.id
  peer_vpc_id = data.terraform_remote_state.ireland.outputs.spoke3_vpc_id
  peer_region = var.ireland_region
  auto_accept = false
  tags        = merge(local.common_tags, { Name = "${var.lab_name}-hub-spoke3" })
}

resource "aws_vpc_peering_connection_accepter" "hub_spoke3" {
  provider                  = aws.ireland
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke3.id
  auto_accept               = true
  tags                      = merge(local.common_tags, { Name = "${var.lab_name}-hub-spoke3-accepter" })
}

resource "aws_vpc_peering_connection_options" "hub_spoke1" {
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke1.id
  requester {
    allow_remote_vpc_dns_resolution = true
  }
  accepter {
    allow_remote_vpc_dns_resolution = true
  }
}

resource "aws_vpc_peering_connection_options" "hub_spoke2_requester" {
  provider                  = aws
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke2.id
  requester {
    allow_remote_vpc_dns_resolution = true
  }
  depends_on = [aws_vpc_peering_connection_accepter.hub_spoke2]
}

resource "aws_vpc_peering_connection_options" "hub_spoke2_accepter" {
  provider                  = aws.tokyo
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke2.id
  accepter {
    allow_remote_vpc_dns_resolution = true
  }
  depends_on = [aws_vpc_peering_connection_accepter.hub_spoke2]
}

resource "aws_vpc_peering_connection_options" "hub_spoke3_requester" {
  provider                  = aws
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke3.id
  requester {
    allow_remote_vpc_dns_resolution = true
  }
  depends_on = [aws_vpc_peering_connection_accepter.hub_spoke3]
}

resource "aws_vpc_peering_connection_options" "hub_spoke3_accepter" {
  provider                  = aws.ireland
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke3.id
  accepter {
    allow_remote_vpc_dns_resolution = true
  }
  depends_on = [aws_vpc_peering_connection_accepter.hub_spoke3]
}

# Hub routes to every spoke
resource "aws_route" "hub_to_spoke1" {
  route_table_id            = aws_route_table.hub.id
  destination_cidr_block    = var.spoke1_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke1.id
}

resource "aws_route" "hub_to_spoke2" {
  route_table_id            = aws_route_table.hub.id
  destination_cidr_block    = var.spoke2_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke2.id
  depends_on                = [aws_vpc_peering_connection_accepter.hub_spoke2]
}

resource "aws_route" "hub_to_spoke3" {
  route_table_id            = aws_route_table.hub.id
  destination_cidr_block    = var.spoke3_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke3.id
  depends_on                = [aws_vpc_peering_connection_accepter.hub_spoke3]
}

# Spoke 1 routes to Hub
resource "aws_route" "spoke1_to_hub" {
  route_table_id            = aws_route_table.spoke1.id
  destination_cidr_block    = var.hub_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke1.id
}

# Spoke 2 (Tokyo) routes to Hub
resource "aws_route" "spoke2_to_hub" {
  provider                  = aws.tokyo
  route_table_id            = data.terraform_remote_state.tokyo.outputs.spoke2_route_table_id
  destination_cidr_block    = var.hub_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke2.id
  depends_on                = [aws_vpc_peering_connection_accepter.hub_spoke2]
}

# Spoke 3 (Ireland) routes to Hub
resource "aws_route" "spoke3_to_hub" {
  provider                  = aws.ireland
  route_table_id            = data.terraform_remote_state.ireland.outputs.spoke3_route_table_id
  destination_cidr_block    = var.hub_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.hub_spoke3.id
  depends_on                = [aws_vpc_peering_connection_accepter.hub_spoke3]
}