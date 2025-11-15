
variable "ami_value" {
  type =  map(string)
  default ={
    "dev" = "ami-0f5fcdfbd140e4ab7"
    "stage" = "ami-0e6a50b0059fd2cc3"
    "prod"  = "ami-00f46ccd1cbfb363e"
  }
}

variable "az_value" {
  type =  map(string)
  
  default ={
    "dev" = "us-east-2a"
    "stage" = "us-west-1a"
    "prod"  = "us-west-2a"
  }
}
variable "region_value" {
  type =  map(string)
  
  default ={
    "dev" = "us-east-2"
    "stage" = "us-west-1"
    "prod"  = "us-west-2"
  }
}
variable "instance_name_map" {
  type =  map(string)
  
  default ={
    "dev" = "ec2_for"
    "stage" = "ec2_fo"
    "prod"  = "3c2_fo"
  }
}
provider "aws" {
  region = lookup(var.region_value, terraform.workspace, "us-east-1")

}
module "ec2_instance" {
  source = "./module/ec2"
  ami_value = lookup(var.ami_value, terraform.workspace, "")
  instance_name = "${lookup(var.instance_name_map, terraform.workspace, "ec2_for")}-${terraform.workspace}"
  az_value = lookup(var.az_value, terraform.workspace, "")
  region_value    = lookup(var.region_value, terraform.workspace, "us-east-1")

 }

