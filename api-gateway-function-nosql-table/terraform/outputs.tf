output "repository_path" {
  description = "The full URL for pushing images to the OCIR repository."
  value       = "${lower(data.oci_identity_regions.current.regions[0].key)}.ocir.io/${data.oci_objectstorage_namespace.this.namespace}/${var.container_repository_name}"
}

output "api_gateway_endpoint" {
  description = "The API Gateway endpoint URL for each deployed function."
  value       = { for name, m in module.functions : name => m.deployment_endpoint }
}
