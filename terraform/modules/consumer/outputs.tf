output "function_id" {
  value = oci_functions_function.consume.id
}

output "test_surface" {
  value = {
    app_subnets = length(oci_functions_application.worker.subnet_ids)
    fn_image    = one(oci_functions_function.consume.source_details).image
    fn_timeout  = oci_functions_function.consume.timeout_in_seconds
    statements  = length(oci_identity_policy.functions_queue.statements)
    scoped      = alltrue([for s in oci_identity_policy.functions_queue.statements : can(regex("in compartment id", s))])
  }
}
