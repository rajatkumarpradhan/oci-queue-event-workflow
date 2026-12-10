variable "tenancy_ocid" {
  type = string
}

variable "region" {
  type    = string
  default = "ap-mumbai-1"
}

variable "compartment_ocid" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "function_image" {
  type    = string
  default = "ap-mumbai-1.ocir.io/example/queue-worker:latest"
}

variable "alarm_email" {
  type = string
}
