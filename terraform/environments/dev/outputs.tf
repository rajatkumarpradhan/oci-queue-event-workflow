output "queue_id" {
  value = module.queue.queue_id
}

output "dlq_id" {
  value = module.queue.dlq_id
}

output "function_id" {
  value = module.consumer.function_id
}

output "alert_topic_id" {
  value = module.monitoring.topic_id
}

output "queue_surface" {
  value = module.queue.test_surface
}

output "consumer_surface" {
  value = module.consumer.test_surface
}

output "monitoring_surface" {
  value = module.monitoring.test_surface
}
