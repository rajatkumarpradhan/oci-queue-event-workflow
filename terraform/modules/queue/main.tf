resource "oci_queue_queue" "dead_letter" {
  compartment_id       = var.compartment_ocid
  display_name         = "jobs-dlq"
  retention_in_seconds = 3600

  freeform_tags = {
    project = "oci-queue-event-workflow"
  }
}

resource "oci_queue_queue" "jobs" {
  compartment_id                   = var.compartment_ocid
  display_name                     = "jobs"
  retention_in_seconds             = 3600
  visibility_in_seconds            = 30
  timeout_in_seconds               = 30
  dead_letter_queue_delivery_count = 5

  freeform_tags = {
    project = "oci-queue-event-workflow"
  }
}
