# Update these values with your actual OCI configuration
region                               = "us-ashburn-1"
compartment_ocid                     = "ocid1.compartment.oc1..exampleuniqueID"
subnet_ocid                          = "ocid1.subnet.oc1..exampleuniqueID"
tenancy_ocid                         = "ocid1.tenancy.oc1..exampleuniqueID"
queue_name                           = "OrderQueue"
post_order_container_repository_name = "queue_async_repo"
application_display_name             = "queue_async_app" 
nosql_table_name            = "order_info" 
functions = {
  place-order = {
    source_image = null
    path = "/order"
    config = {}
  }
}
queue_poller_image = null
