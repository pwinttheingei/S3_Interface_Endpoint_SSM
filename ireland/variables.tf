variable "aws_profile" {
  type    = string
  default = "default"
}

variable "region" {
  type    = string
  default = "eu-west-1"
}

variable "lab_name" {
  type    = string
  default = "hub-spoke-lab"
}

variable "spoke3_cidr" {
  type    = string
  default = "10.3.0.0/16"
}

variable "availability_zones" {
  type    = list(string)
  default = ["eu-west-1a", "eu-west-1b"]
}