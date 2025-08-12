variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
  
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "project_name" {
  description = "Name of the project (used in resource naming)"
  type        = string
  default     = "eventdriven"
  
  validation {
    condition     = can(regex("^[a-z0-9]{3,15}$", var.project_name))
    error_message = "Project name must be 3-15 characters, lowercase letters and numbers only."
  }
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US"
  
  validation {
    condition = contains([
      "East US", "East US 2", "West US", "West US 2", 
      "Central US", "North Central US", "South Central US", "West Central US"
    ], var.location)
    error_message = "Location must be a valid Azure region."
  }
}

# Storage Account Configuration
variable "storage_account_tier" {
  description = "Storage account performance tier"
  type        = string
  default     = "Standard"
  
  validation {
    condition     = contains(["Standard", "Premium"], var.storage_account_tier)
    error_message = "Storage account tier must be Standard or Premium."
  }
}

variable "storage_replication_type" {
  description = "Storage account replication type"
  type        = string
  default     = "LRS"
  
  validation {
    condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RAGZRS"], var.storage_replication_type)
    error_message = "Invalid storage replication type."
  }
}

# Event Hub Configuration
variable "eventhub_sku" {
  description = "Event Hub namespace SKU"
  type        = string
  default     = "Standard"
  
  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.eventhub_sku)
    error_message = "Event Hub SKU must be Basic, Standard, or Premium."
  }
}

variable "eventhub_capacity" {
  description = "Event Hub namespace throughput units"
  type        = number
  default     = 1
  
  validation {
    condition     = var.eventhub_capacity >= 1 && var.eventhub_capacity <= 20
    error_message = "Event Hub capacity must be between 1 and 20."
  }
}

variable "eventhub_auto_inflate_enabled" {
  description = "Enable auto-inflate for Event Hub namespace"
  type        = bool
  default     = true
}

variable "eventhub_max_throughput_units" {
  description = "Maximum throughput units for auto-inflate"
  type        = number
  default     = 20
  
  validation {
    condition     = var.eventhub_max_throughput_units >= 1 && var.eventhub_max_throughput_units <= 40
    error_message = "Maximum throughput units must be between 1 and 40."
  }
}

variable "eventhub_partition_count" {
  description = "Number of partitions for Event Hub"
  type        = number
  default     = 4
  
  validation {
    condition     = var.eventhub_partition_count >= 1 && var.eventhub_partition_count <= 32
    error_message = "Partition count must be between 1 and 32."
  }
}

variable "eventhub_message_retention" {
  description = "Message retention in days for Event Hub"
  type        = number
  default     = 7
  
  validation {
    condition     = var.eventhub_message_retention >= 1 && var.eventhub_message_retention <= 90
    error_message = "Message retention must be between 1 and 90 days."
  }
}

# Azure Functions Configuration
variable "function_app_service_plan_sku" {
  description = "Azure Functions App Service Plan SKU"
  type        = string
  default     = "Y1"
  
  validation {
    condition = contains([
      "Y1",           # Consumption
      "EP1", "EP2", "EP3",  # Premium
      "P1V2", "P2V2", "P3V2"  # App Service Plan
    ], var.function_app_service_plan_sku)
    error_message = "Invalid App Service Plan SKU."
  }
}

variable "function_cors_allowed_origins" {
  description = "CORS allowed origins for Azure Functions"
  type        = list(string)
  default     = ["*"]
}

# Application Insights Configuration
variable "app_insights_retention_days" {
  description = "Application Insights data retention in days"
  type        = number
  default     = 90
  
  validation {
    condition = contains([
      30, 60, 90, 120, 180, 270, 365, 550, 730
    ], var.app_insights_retention_days)
    error_message = "Application Insights retention must be a valid value."
  }
}

# Networking Configuration
variable "enable_private_endpoints" {
  description = "Enable private endpoints for storage and Event Hub"
  type        = bool
  default     = false
}

variable "allowed_subnet_ids" {
  description = "Subnet IDs allowed to access storage account"
  type        = list(string)
  default     = []
}

variable "allowed_ip_ranges" {
  description = "IP ranges allowed to access storage account"
  type        = list(string)
  default     = []
}

# Security Configuration
variable "enable_advanced_threat_protection" {
  description = "Enable advanced threat protection for storage"
  type        = bool
  default     = true
}

variable "enable_storage_logging" {
  description = "Enable storage analytics logging"
  type        = bool
  default     = true
}

# Tags Configuration
variable "additional_tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}

# Backup and Recovery
variable "enable_storage_backup" {
  description = "Enable backup for storage accounts"
  type        = bool
  default     = true
}

variable "backup_retention_days" {
  description = "Backup retention period in days"
  type        = number
  default     = 30
  
  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 365
    error_message = "Backup retention must be between 1 and 365 days."
  }
}

# Monitoring Configuration
variable "enable_diagnostic_settings" {
  description = "Enable diagnostic settings for resources"
  type        = bool
  default     = true
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for diagnostic settings"
  type        = string
  default     = null
}
