# Azure Event-Driven Architecture

Terraform infrastructure for a comprehensive Azure event-driven architecture featuring storage accounts, Event Hubs, Azure Functions, and blob storage integration.

## Architecture Overview

This Terraform configuration deploys a complete event-driven system on Azure:

### Core Components
- **Resource Group**: Container for all Azure resources
- **Storage Account**: Primary data storage with multiple containers
- **Event Hub Namespace**: Event streaming platform for real-time data ingestion
- **Event Hub**: Specific event hub for message processing
- **Azure Function App**: Serverless compute for event processing
- **Application Service Plan**: Hosting plan for Azure Functions
- **Application Insights**: Monitoring and telemetry

### Data Flow Architecture
```
Data Sources → Blob Storage → Event Hub → Azure Functions → Processed Data
     ↓              ↓            ↓            ↓              ↓
  External APIs → Hot Storage → Stream → Serverless → Cold Storage
```

### Azure Services Integration
- **Storage Account Features**:
  - Blob containers for raw and processed data
  - Queue storage for message buffering
  - Table storage for metadata
  - File shares for shared configuration
  
- **Event Hub Features**:
  - High-throughput event ingestion
  - Partitioned event streams
  - Consumer groups for parallel processing
  - Event retention and replay capability
  
- **Azure Functions Features**:
  - Event Hub triggered functions
  - Blob storage triggered functions
  - HTTP triggered functions for external APIs
  - Timer triggered functions for batch processing

## Infrastructure Components

### Storage Resources
- **Primary Storage Account**: General-purpose v2 with hot/cool tiers
- **Function Storage Account**: Dedicated storage for Azure Functions
- **Blob Containers**: Organized data storage (raw, processed, archive)
- **Storage Queues**: Message buffering and dead letter handling

### Event Processing
- **Event Hub Namespace**: Standard tier with auto-inflate
- **Event Hub**: Configured with multiple partitions and consumer groups
- **Consumer Groups**: Separate processing streams for different workloads

### Compute Resources
- **App Service Plan**: Consumption plan for cost-effective serverless
- **Azure Function App**: .NET 6 runtime with multiple functions
- **Function Configurations**: Environment variables and connection strings

### Monitoring & Security
- **Application Insights**: Performance monitoring and logging
- **Key Vault**: Secure storage for secrets and connection strings
- **Managed Identity**: Secure authentication between services
- **Network Security**: Storage firewalls and private endpoints

## File Structure

```
├── main.tf                 # Main Terraform configuration
├── variables.tf           # Input variables definition
├── outputs.tf            # Output values
├── terraform.tfvars     # Variable values
├── providers.tf         # Provider configuration
├── modules/
│   ├── storage/         # Storage account module
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── eventhub/        # Event Hub module
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── functions/       # Azure Functions module
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── monitoring/      # Application Insights module
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
├── functions/           # Azure Function source code
│   ├── EventProcessor/  # Event Hub triggered function
│   ├── BlobProcessor/   # Blob triggered function
│   ├── HttpApi/        # HTTP triggered functions
│   └── TimerJobs/      # Timer triggered functions
└── scripts/
    ├── deploy.sh       # Deployment automation
    ├── test.sh        # Infrastructure testing
    └── cleanup.sh     # Resource cleanup
```

## Resource Configuration

### Storage Account
- **Performance**: Standard with hot access tier
- **Replication**: Locally Redundant Storage (LRS)
- **Security**: HTTPS only, minimum TLS 1.2
- **Features**: Blob versioning, soft delete, change feed

### Event Hub
- **Throughput Units**: Auto-scaling from 1 to 20
- **Partitions**: 4 partitions for parallel processing
- **Retention**: 7 days message retention
- **Consumer Groups**: Multiple groups for different processors

### Azure Functions
- **Runtime**: .NET 6.0 isolated process
- **Plan**: Consumption plan for auto-scaling
- **Triggers**: Event Hub, Blob Storage, HTTP, Timer
- **Storage**: Dedicated storage account for function metadata

## Deployment Features

- **Resource Tagging**: Comprehensive tagging strategy
- **Environment Support**: Dev, staging, production configurations
- **Security Best Practices**: Managed identities, least privilege access
- **Monitoring**: Comprehensive logging and metrics
- **Cost Optimization**: Consumption-based pricing models
- **Scalability**: Auto-scaling based on load

## Use Cases

This infrastructure supports various event-driven scenarios:
- **Real-time Data Processing**: Stream processing with Event Hubs
- **File Processing**: Automated blob processing workflows
- **API Integration**: HTTP endpoints for external system integration
- **Batch Processing**: Scheduled data processing jobs
- **Data Analytics**: Event stream analysis and aggregation

## Testing and Validation

The infrastructure includes comprehensive testing:
- Terraform validation and planning
- Resource connectivity testing
- Function deployment validation
- Event flow testing
- Performance benchmarking

This architecture demonstrates Azure best practices for:
- Event-driven system design
- Serverless computing patterns
- Storage optimization strategies
- Security and compliance
- Monitoring and observability
