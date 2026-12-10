resource "oci_functions_application" "worker" {
  compartment_id = var.compartment_ocid
  display_name   = "queue-worker"
  subnet_ids     = [var.subnet_id]

  freeform_tags = {
    project = "oci-queue-event-workflow"
  }
}

resource "oci_functions_function" "consume" {
  application_id     = oci_functions_application.worker.id
  display_name       = "consume-jobs"
  memory_in_mbs      = 256
  timeout_in_seconds = 25

  source_details {
    source_type = "CONTAINER_IMAGE"
    image       = var.image
  }

  freeform_tags = {
    project = "oci-queue-event-workflow"
  }
}

resource "oci_identity_dynamic_group" "functions" {
  compartment_id = var.tenancy_ocid
  name           = "queue-workers"
  description    = "Functions in the queue worker application"
  matching_rule  = "ALL {resource.type = 'fnfunc', resource.compartment.id = '${var.compartment_ocid}'}"
}

resource "oci_identity_policy" "functions_queue" {
  compartment_id = var.tenancy_ocid
  name           = "queue-workers-policy"
  description    = "Let the queue worker consume and delete messages"
  statements = [
    "allow dynamic-group queue-workers to use queues in compartment id ${var.compartment_ocid}",
    "allow dynamic-group queue-workers to use fn-invocation in compartment id ${var.compartment_ocid}",
  ]
}
