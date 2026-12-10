resource "oci_ons_notification_topic" "alerts" {
  compartment_id = var.compartment_ocid
  name           = "queue-workflow-alerts"
}

resource "oci_ons_subscription" "email" {
  compartment_id = var.compartment_ocid
  topic_id       = oci_ons_notification_topic.alerts.id
  protocol       = "EMAIL"
  endpoint       = var.alarm_email
}

resource "oci_monitoring_alarm" "queue_backlog" {
  compartment_id        = var.compartment_ocid
  display_name          = "queue-backlog-high"
  destinations          = [oci_ons_notification_topic.alerts.id]
  is_enabled            = true
  metric_compartment_id = var.compartment_ocid
  namespace             = "oci_queue"
  query                 = "QueueDepth[5m]{resourceId = \"${var.queue_id}\"}.groupingFunction().max() > 1000"
  severity              = "CRITICAL"
  message_format        = "ONS_OPTIMIZED"

  freeform_tags = {
    project = "oci-queue-event-workflow"
  }
}

resource "oci_monitoring_alarm" "dlq_growing" {
  compartment_id        = var.compartment_ocid
  display_name          = "dlq-messages-present"
  destinations          = [oci_ons_notification_topic.alerts.id]
  is_enabled            = true
  metric_compartment_id = var.compartment_ocid
  namespace             = "oci_queue"
  query                 = "QueueDepth[5m]{resourceId = \"${var.dlq_id}\"}.groupingFunction().max() > 0"
  severity              = "WARNING"
  message_format        = "ONS_OPTIMIZED"

  freeform_tags = {
    project = "oci-queue-event-workflow"
  }
}
