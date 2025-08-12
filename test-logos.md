# Infrastructure Logo Enhancement Test

This demonstrates the enhanced cloud provider logo support.

## AWS Enhanced Logos

```mermaid
architecture-beta
    group aws_cloud(logos:aws)[AWS Region]
    
    service lambda_function(logos:aws-lambda)[Product API - Lambda] in aws_cloud
    service s3_bucket(logos:aws-s3)[Product Images - S3] in aws_cloud
    service dynamodb_table(logos:aws-dynamodb)[Products DB - DynamoDB] in aws_cloud
    service api_gateway(logos:aws-api-gateway)[API Gateway] in aws_cloud
    service cloudfront(logos:aws-cloudfront)[CDN - CloudFront] in aws_cloud
    service rds_instance(logos:aws-aurora)[Orders DB - Aurora] in aws_cloud
    
    %% Connections
    api_gateway:R --> L:lambda_function
    lambda_function:B --> T:dynamodb_table
    lambda_function:R --> L:s3_bucket
    lambda_function:B --> T:rds_instance
    cloudfront:R --> L:s3_bucket
```

## Azure Enhanced Logos

```mermaid
architecture-beta
    group azure_cloud(logos:azure)[Azure Region]
    
    service azure_functions(logos:azure-functions)[Order Processing - Functions] in azure_cloud
    service azure_sql(logos:azure-sql-database)[Customer DB - SQL Database] in azure_cloud
    service azure_storage(logos:azure-storage)[File Storage - Storage Account] in azure_cloud
    service azure_cosmos(logos:azure-cosmos-db)[Product Catalog - Cosmos DB] in azure_cloud
    service azure_keyvault(logos:azure-key-vault)[Secrets - Key Vault] in azure_cloud
    service azure_vm(logos:azure-virtual-machines)[Web Server - Virtual Machine] in azure_cloud
    
    %% Connections
    azure_functions:R --> L:azure_sql
    azure_functions:B --> T:azure_cosmos
    azure_vm:R --> L:azure_storage
    azure_vm:B --> T:azure_keyvault
```

## GCP Enhanced Logos

```mermaid
architecture-beta
    group gcp_cloud(logos:google-cloud-platform)[Google Cloud Platform]
    
    service cloud_functions(logos:google-cloud-functions)[API Functions - Cloud Functions] in gcp_cloud
    service cloud_sql(logos:google-cloud-sql)[User DB - Cloud SQL] in gcp_cloud
    service cloud_storage(logos:google-cloud-storage)[Media Storage - Cloud Storage] in gcp_cloud
    service compute_engine(logos:google-compute-engine)[App Server - Compute Engine] in gcp_cloud
    service gke_cluster(logos:google-kubernetes-engine)[Microservices - GKE] in gcp_cloud
    service bigquery(logos:google-bigquery)[Analytics - BigQuery] in gcp_cloud
    service pub_sub(logos:google-cloud-pub-sub)[Event Queue - Pub/Sub] in gcp_cloud
    service cloud_run(logos:google-cloud-run)[Containers - Cloud Run] in gcp_cloud
    
    %% Connections  
    cloud_functions:R --> L:cloud_sql
    cloud_functions:B --> T:cloud_storage
    gke_cluster:R --> L:pub_sub
    cloud_run:B --> T:bigquery
    compute_engine:R --> L:cloud_storage
```

## Multi-Cloud with Enhanced Logos

```mermaid
architecture-beta
    group aws_region(logos:aws)[AWS Region]
    group azure_region(logos:azure)[Azure Region]
    group gcp_region(logos:google-cloud-platform)[GCP Region]
    
    service aws_lambda(logos:aws-lambda)[API Gateway] in aws_region
    service aws_s3(logos:aws-s3)[Data Lake] in aws_region
    
    service azure_functions(logos:azure-functions)[Data Processing] in azure_region
    service azure_sql(logos:azure-sql-database)[Analytics DB] in azure_region
    
    service gcp_bigquery(logos:google-bigquery)[Data Warehouse] in gcp_region
    service gcp_storage(logos:google-cloud-storage)[Backup Storage] in gcp_region
    
    %% Cross-cloud data flow
    aws_s3:R --> L:azure_functions
    azure_sql:R --> L:gcp_bigquery
    gcp_storage:L --> R:aws_s3
```
