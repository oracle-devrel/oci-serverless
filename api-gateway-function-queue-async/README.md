# API Gateway Function Queue Async

This project demonstrates an asynchronous messaging pattern using Oracle Cloud Infrastructure (OCI) services:

- **API Gateway**: Receives HTTP requests and routes them to functions
- **OCI Functions**: Serverless functions for processing requests
- **OCI Queue**: Asynchronous message queue for decoupling services

## Architecture

The application follows an asynchronous messaging pattern:

1. HTTP request arrives at API Gateway → `/order` endpoint
2. API Gateway routes to **place-order OCI Function**
3. Function validates and enqueues order to **OCI Queue**
4. Function returns immediately (async response)
5. **process-order Container Instance** continuously polls the queue
6. Container Instance processes messages and inserts into **NoSQL Database**

```
HTTP Request → API Gateway → place-order Function → Queue → process-order Container Instance → NoSQL Table
                                                    ↓
                                            (Async Processing)
```

## Components

### API Gateway
- Receives HTTP requests at `/order` endpoint
- Routes requests to the `place-order` function

### Functions
- **place-order**: OCI Function that receives order requests via API Gateway and enqueues them to the queue
- **process-order**: Container Instance (not an OCI Function) that continuously polls the OCI Queue and processes orders by inserting them into the NoSQL table

### Queue
- **OrderQueue**: Asynchronous message queue for order processing
- Provides reliable message delivery and processing

## Directory Structure

```
api-gateway-function-queue-async/
├── README.md                          # Project documentation
├── functions/                         # Application components
│   ├── place-order/                   # OCI Function for receiving orders
│   └── process-order/                 # Container Instance for queue polling
└── terraform/                         # Infrastructure as Code
    └── modules/                       # Reusable Terraform modules
        ├── apigateway/                # API Gateway module
        ├── container_repository/      # OCI Container Registry module
        ├── functions/                 # OCI Functions module
        ├── queue/                     # OCI Queue module
        └── vcn/                       # Virtual Cloud Network module
```

## Prerequisites

Before you begin, ensure you have the following:

- **OCI Account**: Active Oracle Cloud Infrastructure account with appropriate compartment access
- **Terraform**: Version 1.10.0 or higher installed on your local machine
- **Docker**: Docker Desktop or equivalent for building and pushing container images
- **OCI CLI**: Configured with your OCI credentials for authentication
- **Network**: A public subnet in your VPC for the API Gateway and Container Instance
- **IAM Permissions**: Your OCI user must have permissions to:
  - Create API Gateways
  - Create and manage OCI Functions
  - Create and manage OCI Queues
  - Create NoSQL tables
  - Create Container Instances
  - Create Container Registries
  - Manage IAM policies and dynamic groups
- **Authentication**: OCI auth token for Docker Container Registry access

## Getting Started

1. **Configure OCI Variables**:
   
   Update `terraform/terraform.tfvars` with your OCI configuration:
   ```hcl
   region               = "us-ashburn-1"              # Your OCI region
   compartment_ocid     = "ocid1.compartment.oc1..."  # Your compartment OCID
   subnet_ocid          = "ocid1.subnet.oc1..."       # Your public subnet OCID
   tenancy_ocid         = "ocid1.tenancy.oc1..."      # Your tenancy OCID
   queue_name           = "OrderQueue"
   post_order_container_repository_name = "queue_async_repo"
   process_order_container_repository_name = "queue_async_process_repo"
   application_display_name = "queue_async_app"
   nosql_table_name     = "orders"
   ```

2. **Deploy Infrastructure**:
   ```bash
   cd terraform
   terraform init
   terraform apply -var-file=terraform.tfvars
   ```
   
   **Note**: After successful deployment, note the OCIR repository addresses from the Terraform outputs:
   - `post_order_repository_path`: Container registry path for place-order function
   - `process_order_repository_path`: Container registry path for process-order function
   
   These will be used in the next step for building and pushing Docker images.

3. **Build and Deploy Place-Order Image**:
   ```bash
   cd functions/place-order
   docker build -t place-order:1 .
   docker tag place-order:1 <post_order_repository_path>:1
   docker push <post_order_repository_path>:1
   ```

4. **Build and Deploy Process-Order Image**:
   ```bash
   cd ../process-order
   docker build -t process-order:1 .
   docker tag process-order:1 <process_order_repository_path>:1
   docker push <process_order_repository_path>:1
   ```

5. **Update Terraform Variables with Image Tags**:
   
   Update `terraform/terraform.tfvars` to add the function image URIs you just pushed:
   ```hcl
   # Add these to your existing terraform.tfvars
   functions = {
     "place-order" = {
       source_image = "<post_order_repository_path>:1"
       path         = "/order"
       config       = {}
     }
   }
   queue_poller_image = "<process_order_repository_path>:1"
   ```

6. **Re-apply Terraform Configuration**:
   
   Apply the updated configuration with the new image tags:
   ```bash
   cd terraform
   terraform apply -var-file=terraform.tfvars
   ```
   
   This will deploy the OCI Function and Container Instance with the container images you just built and pushed.

7. **Get API Gateway Endpoint**:
   
   After the Terraform apply completes, retrieve the API Gateway endpoint URL:
   ```bash
   terraform output api_gateway_endpoint
   ```
   
   Save this URL for testing the API in the next step.

8. **Test the API**:
   ```bash
   curl -X POST https://<api_gateway_endpoint>/api/order \
     -H "Content-Type: application/json" \
     -d '{
       "data": {
         "order_id": "ORD-001",
         "customer_id": "CUST123",
         "amount": 99.99
       }
     }'
   ```

9. **Verify Records in NoSQL Table**:
   
   After submitting a few orders, verify that the records have been processed and inserted into the NoSQL table:
   ```bash
   # Query the NoSQL table for all orders
   oci nosql query execute --statement "SELECT * FROM order_info" --compartment-id <compartment_ocid> --region <region>
   ```
   
   You should see the orders you submitted through the API in the results.

## Benefits

- **Scalability**: Queue decouples request handling from processing
- **Reliability**: Messages are persisted and can be retried
- **Performance**: API responds immediately while processing happens asynchronously
- **Monitoring**: Queue provides visibility into message processing 
