provider "aws" {
  region  = var.primary_region
  profile = var.aws_profile
}

provider "aws" {
  alias   = "tokyo"
  region  = var.tokyo_region
  profile = var.aws_profile
}

provider "aws" {
  alias   = "ireland"
  region  = var.ireland_region
  profile = var.aws_profile
}

provider "aws" {
  alias   = "s3"
  region  = var.s3_region
  profile = var.aws_profile
}