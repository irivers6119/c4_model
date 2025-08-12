# Azure Event-Driven Infrastructure with Terraform

terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.45"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
    storage {
      purge_soft_deleted_containers_on_destroy = true
      purge_soft_deleted_blobs_on_destroy      = true
    }
    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }
}

provider "azuread" {}

# Data sources
data "azurerm_client_config" "current" {}
data "azuread_client_config" "current" {}

# Random suffix for unique resource names
resource "random_id" "suffix" {
  byte_length = 4
}

# Local values
locals {
  resource_suffix = random_id.suffix.hex
  location_short = {
    "East US"         = "eus"
    "East US 2"       = "eus2"
    "West US"         = "wus"
    "West US 2"       = "wus2"
    "Central US"      = "cus"
    "North Central US" = "ncus"
    "South Central US" = "scus"
    "West Central US"  = "wcus"
  }
  
  common_tags = {
    Environment   = var.environment
    Project       = var.project_name
    ManagedBy     = "Terraform"
    CreatedDate   = formatdate("YYYY-MM-DD", timestamp())
    ResourceGroup = azurerm_resource_group.main.name
  }
  
  # Resource naming convention
  naming_prefix = "${var.project_name}-${var.environment}-${local.location_short[var.location]}"
}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = "${local.naming_prefix}-rg-${local.resource_suffix}"
  location = var.location
  
  tags = local.common_tags
}

# Storage Account - Primary
resource "azurerm_storage_account" "primary" {
  name                     = "st${var.project_name}${var.environment}${local.resource_suffix}"
  resource_group_name      = azurerm_resource_group.main.name
  location                = azurerm_resource_group.main.location
  account_tier             = var.storage_account_tier
  account_replication_type = var.storage_replication_type
  account_kind             = "StorageV2"
  access_tier              = "Hot"
  
  # Security settings
  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  public_network_access_enabled   = true
  allow_nested_items_to_be_public = false
  
  # Features
  blob_properties {
    versioning_enabled       = true
    change_feed_enabled      = true
    change_feed_retention_in_days = 7
    last_access_time_enabled = true
    
    delete_retention_policy {
      days = 7
    }
    
    container_delete_retention_policy {
      days = 7
    }
  }
  
  queue_properties {
    logging {
      delete                = true
      read                  = true
      write                 = true
      version               = "1.0"
      retention_policy_days = 10
    }
    
    minute_metrics {
      enabled               = true
      version               = "1.0"
      include_apis          = true
      retention_policy_days = 10
    }
    
    hour_metrics {
      enabled               = true
      version               = "1.0"
      include_apis          = true
      retention_policy_days = 10
    }
  }
  
  tags = local.common_tags
}

# Storage Containers
resource "azurerm_storage_container" "raw_data" {
  name                  = "raw-data"
  storage_account_name  = azurerm_storage_account.primary.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "processed_data" {
  name                  = "processed-data"
  storage_account_name  = azurerm_storage_account.primary.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "archive_data" {
  name                  = "archive-data"
  storage_account_name  = azurerm_storage_account.primary.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "function_deployments" {
  name                  = "function-deployments"
  storage_account_name  = azurerm_storage_account.primary.name
  container_access_type = "private"
}

# Storage Queues
resource "azurerm_storage_queue" "processing_queue" {
  name                 = "processing-queue"
  storage_account_name = azurerm_storage_account.primary.name
}

resource "azurerm_storage_queue" "dead_letter_queue" {
  name                 = "dead-letter-queue"
  storage_account_name = azurerm_storage_account.primary.name
}

# Event Hub Namespace
resource "azurerm_eventhub_namespace" "main" {
  name                = "${local.naming_prefix}-evhns-${local.resource_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = var.eventhub_sku
  capacity            = var.eventhub_capacity
  
  auto_inflate_enabled     = var.eventhub_auto_inflate_enabled
  maximum_throughput_units = var.eventhub_max_throughput_units
  
  network_rulesets {
    default_action                 = "Allow"
    public_network_access_enabled  = true
    trusted_service_access_enabled = true
  }
  
  tags = local.common_tags
}

# Event Hub
resource "azurerm_eventhub" "data_stream" {
  name                = "data-stream"
  namespace_name      = azurerm_eventhub_namespace.main.name
  resource_group_name = azurerm_resource_group.main.name
  partition_count     = var.eventhub_partition_count
  message_retention   = var.eventhub_message_retention
  
  capture_description {
    enabled  = true
    encoding = "Avro"
    
    destination {
      name                = "EventHubArchive.AzureBlockBlob"
      archive_name_format = "{Namespace}/{EventHub}/{PartitionId}/{Year}/{Month}/{Day}/{Hour}/{Minute}/{Second}"
      blob_container_name = azurerm_storage_container.raw_data.name
      storage_account_id  = azurerm_storage_account.primary.id
    }
  }
}

# Event Hub Consumer Groups
resource "azurerm_eventhub_consumer_group" "function_processor" {
  name                = "function-processor"
  namespace_name      = azurerm_eventhub_namespace.main.name
  eventhub_name       = azurerm_eventhub.data_stream.name
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_eventhub_consumer_group" "analytics_processor" {
  name                = "analytics-processor"
  namespace_name      = azurerm_eventhub_namespace.main.name
  eventhub_name       = azurerm_eventhub.data_stream.name
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_eventhub_consumer_group" "monitoring_processor" {
  name                = "monitoring-processor"
  namespace_name      = azurerm_eventhub_namespace.main.name
  eventhub_name       = azurerm_eventhub.data_stream.name
  resource_group_name = azurerm_resource_group.main.name
}

# Storage Account for Azure Functions
resource "azurerm_storage_account" "functions" {
  name                     = "stfunc${var.project_name}${var.environment}${local.resource_suffix}"
  resource_group_name      = azurerm_resource_group.main.name
  location                = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  
  min_tls_version               = "TLS1_2"
  https_traffic_only_enabled    = true
  public_network_access_enabled = true
  
  tags = local.common_tags
}

# Application Insights
resource "azurerm_application_insights" "main" {
  name                = "${local.naming_prefix}-appi-${local.resource_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  application_type    = "web"
  retention_in_days   = var.app_insights_retention_days
  
  tags = local.common_tags
}

# App Service Plan for Azure Functions
resource "azurerm_service_plan" "functions" {
  name                = "${local.naming_prefix}-asp-${local.resource_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  os_type             = "Windows"
  sku_name            = var.function_app_service_plan_sku
  
  tags = local.common_tags
}

# Azure Function App
resource "azurerm_windows_function_app" "main" {
  name                = "${local.naming_prefix}-func-${local.resource_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  
  storage_account_name       = azurerm_storage_account.functions.name
  storage_account_access_key = azurerm_storage_account.functions.primary_access_key
  service_plan_id           = azurerm_service_plan.functions.id
  
  builtin_logging_enabled = false
  
  site_config {
    always_on                              = false
    application_insights_key               = azurerm_application_insights.main.instrumentation_key
    application_insights_connection_string = azurerm_application_insights.main.connection_string
    
    application_stack {
      dotnet_version              = "v6.0"
      use_dotnet_isolated_runtime = true
    }
    
    cors {
      allowed_origins     = var.function_cors_allowed_origins
      support_credentials = false
    }
  }
  
  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"     = "dotnet-isolated"
    "WEBSITE_RUN_FROM_PACKAGE"     = "1"
    "FUNCTIONS_EXTENSION_VERSION"  = "~4"
    
    # Storage connections
    "PrimaryStorageConnection"     = azurerm_storage_account.primary.primary_connection_string
    "FunctionsStorageConnection"   = azurerm_storage_account.functions.primary_connection_string
    
    # Event Hub connections
    "EventHubConnection"           = azurerm_eventhub_namespace.main.default_primary_connection_string
    "EventHubName"                = azurerm_eventhub.data_stream.name
    
    # Application Insights
    "APPINSIGHTS_INSTRUMENTATIONKEY"        = azurerm_application_insights.main.instrumentation_key
    "APPLICATIONINSIGHTS_CONNECTION_STRING" = azurerm_application_insights.main.connection_string
    
    # Custom configuration
    "Environment"                  = var.environment
    "ProjectName"                 = var.project_name
    "ProcessingQueueName"         = azurerm_storage_queue.processing_queue.name
    "DeadLetterQueueName"         = azurerm_storage_queue.dead_letter_queue.name
    "RawDataContainer"            = azurerm_storage_container.raw_data.name
    "ProcessedDataContainer"      = azurerm_storage_container.processed_data.name
    "ArchiveDataContainer"        = azurerm_storage_container.archive_data.name
  }
  
  identity {
    type = "SystemAssigned"
  }
  
  tags = local.common_tags
}

# Role assignments for Function App managed identity
resource "azurerm_role_assignment" "function_storage_blob_data_contributor" {
  scope                = azurerm_storage_account.primary.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_windows_function_app.main.identity[0].principal_id
}

resource "azurerm_role_assignment" "function_storage_queue_data_contributor" {
  scope                = azurerm_storage_account.primary.id
  role_definition_name = "Storage Queue Data Contributor"
  principal_id         = azurerm_windows_function_app.main.identity[0].principal_id
}

resource "azurerm_role_assignment" "function_eventhub_data_receiver" {
  scope                = azurerm_eventhub_namespace.main.id
  role_definition_name = "Azure Event Hubs Data Receiver"
  principal_id         = azurerm_windows_function_app.main.identity[0].principal_id
}

resource "azurerm_role_assignment" "function_eventhub_data_sender" {
  scope                = azurerm_eventhub_namespace.main.id
  role_definition_name = "Azure Event Hubs Data Sender"
  principal_id         = azurerm_windows_function_app.main.identity[0].principal_id
}
