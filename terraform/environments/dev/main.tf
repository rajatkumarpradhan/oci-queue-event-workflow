module "queue" {
  source = "../../modules/queue"

  compartment_ocid = var.compartment_ocid
}

module "consumer" {
  source = "../../modules/consumer"

  compartment_ocid = var.compartment_ocid
  tenancy_ocid     = var.tenancy_ocid
  subnet_id        = var.subnet_id
  image            = var.function_image
  queue_id         = module.queue.queue_id
}

module "monitoring" {
  source = "../../modules/monitoring"

  compartment_ocid = var.compartment_ocid
  alarm_email      = var.alarm_email
  queue_id         = module.queue.queue_id
  dlq_id           = module.queue.dlq_id
}
