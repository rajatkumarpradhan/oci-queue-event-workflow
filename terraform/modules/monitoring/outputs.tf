output "topic_id" {
  value = oci_ons_notification_topic.alerts.id
}

output "test_surface" {
  value = {
    backlog_severity = oci_monitoring_alarm.queue_backlog.severity
    dlq_severity     = oci_monitoring_alarm.dlq_growing.severity
    namespace        = oci_monitoring_alarm.queue_backlog.namespace
    enabled          = oci_monitoring_alarm.queue_backlog.is_enabled && oci_monitoring_alarm.dlq_growing.is_enabled
    dest_is_topic    = oci_monitoring_alarm.queue_backlog.destinations[0] == oci_ons_notification_topic.alerts.id
  }
}
