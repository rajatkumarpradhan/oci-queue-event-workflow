output "queue_id" {
  value = oci_queue_queue.jobs.id
}

output "dlq_id" {
  value = oci_queue_queue.dead_letter.id
}

output "test_surface" {
  value = {
    retention    = oci_queue_queue.jobs.retention_in_seconds
    visibility   = oci_queue_queue.jobs.visibility_in_seconds
    dlq_count    = oci_queue_queue.jobs.dead_letter_queue_delivery_count
    dlq_separate = oci_queue_queue.jobs.id != oci_queue_queue.dead_letter.id
  }
}
