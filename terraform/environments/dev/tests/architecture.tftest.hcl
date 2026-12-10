mock_provider "oci" {}

variables {
  tenancy_ocid     = "ocid1.tenancy.oc1..tftestplaceholder"
  compartment_ocid = "ocid1.compartment.oc1..tftestplaceholder"
  subnet_id        = "ocid1.subnet.oc1.ap-mumbai-1.tftestplaceholder"
  alarm_email      = "ops@example.com"
}

run "plan_the_workflow" {
  command = apply

  assert {
    condition     = output.queue_surface.visibility == 30
    error_message = "Queue visibility timeout should be 30 seconds."
  }

  assert {
    condition     = output.queue_surface.retention >= 60
    error_message = "Retention must be at least a minute so a slow consumer cannot lose work."
  }

  assert {
    condition     = output.queue_surface.dlq_count == 5
    error_message = "Messages should move to the dead-letter queue after 5 failed deliveries."
  }

  assert {
    condition     = output.queue_surface.dlq_separate
    error_message = "The dead-letter queue must be a separate queue from the work queue."
  }

  assert {
    condition     = output.consumer_surface.fn_timeout < output.queue_surface.visibility
    error_message = "The function timeout must be shorter than the visibility timeout or messages are redelivered while still running."
  }

  assert {
    condition     = output.consumer_surface.app_subnets == 1
    error_message = "The functions application should sit on exactly one private subnet."
  }

  assert {
    condition     = output.consumer_surface.scoped
    error_message = "Every policy statement must be scoped to a compartment."
  }

  assert {
    condition     = output.monitoring_surface.namespace == "oci_queue"
    error_message = "Alarms must read the oci_queue namespace."
  }

  assert {
    condition     = output.monitoring_surface.backlog_severity == "CRITICAL"
    error_message = "A queue backlog should page as CRITICAL."
  }

  assert {
    condition     = output.monitoring_surface.enabled
    error_message = "Both alarms must be enabled."
  }

  assert {
    condition     = output.monitoring_surface.dest_is_topic
    error_message = "Alarms must notify the ONS topic."
  }
}
