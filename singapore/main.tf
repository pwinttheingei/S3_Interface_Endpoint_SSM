data "aws_caller_identity" "current" {}

data "terraform_remote_state" "tokyo" {
  backend = "local"
  config = {
    path = "../tokyo/terraform.tfstate"
  }
}

data "terraform_remote_state" "ireland" {
  backend = "local"
  config = {
    path = "../ireland/terraform.tfstate"
  }
}

locals {
  common_tags = {
    Project = var.lab_name
    Lab     = "hub-spoke-s3-interface"
  }

  all_spoke_cidrs = [
    var.spoke1_cidr,
    var.spoke2_cidr,
    var.spoke3_cidr,
  ]

  sg_peer_cidrs = [
    var.hub_cidr,
    var.spoke1_cidr,
    var.spoke2_cidr,
    var.spoke3_cidr,
  ]

  sg_vpc_ids = {
    hub    = aws_vpc.hub.id
    spoke1 = aws_vpc.spoke1.id
    spoke2 = data.terraform_remote_state.tokyo.outputs.spoke2_vpc_id
    spoke3 = data.terraform_remote_state.ireland.outputs.spoke3_vpc_id
  }
}