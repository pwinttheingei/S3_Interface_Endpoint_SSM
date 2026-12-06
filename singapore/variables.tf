variable "aws_profile" {
  description = "AWS CLI profile used for this lab"
  type        = string
  default     = "default"
}

variable "primary_region" {
  description = "Primary region for Hub VPC, Spoke 1 VPC, and SSM endpoints"
  type        = string
  default     = "ap-southeast-1"
}

variable "tokyo_region" {
  description = "Region for Spoke 2 (Tokyo)"
  type        = string
  default     = "ap-northeast-1"
}

variable "ireland_region" {
  description = "Region for Spoke 3 (Ireland)"
  type        = string
  default     = "eu-west-1"
}

variable "s3_region" {
  description = "Region containing the lab S3 bucket and S3 interface endpoint"
  type        = string
  default     = "ap-northeast-1"
}

variable "lab_name" {
  description = "Prefix used for resource names"
  type        = string
  default     = "hub-spoke-lab"
}

variable "hub_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "spoke1_cidr" {
  type    = string
  default = "10.1.0.0/16"
}

variable "spoke2_cidr" {
  type    = string
  default = "10.2.0.0/16"
}

variable "spoke3_cidr" {
  type    = string
  default = "10.3.0.0/16"
}

variable "availability_zones" {
  description = "Two availability zones in the primary (Singapore) region"
  type        = list(string)
  default     = ["ap-southeast-1a", "ap-southeast-1b"]
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}