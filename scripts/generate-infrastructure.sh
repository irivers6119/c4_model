#!/bin/bash

# Infrastructure Diagram Generator Script
# Generates infrastructure diagrams based on IaC analysis

set -e

INPUT_PATH=${INPUT_INPUT_PATH:-"/workspace"}
OUTPUT_PATH=${INPUT_OUTPUT_DIR:-"/workspace/docs/diagrams/infrastructure"}
CHART_FORMAT=${INPUT_CHART_FORMAT:-"both"}
CLOUD_PROVIDERS=${INPUT_CLOUD_PROVIDERS:-"aws,azure,gcp"}
INCLUDE_NETWORKING=${INPUT_INCLUDE_NETWORKING:-"true"}
INCLUDE_SECURITY_GROUPS=${INPUT_INCLUDE_SECURITY_GROUPS:-"true"}

echo "🏗️ Generating infrastructure diagrams..."
echo "Input path: $INPUT_PATH"
echo "Output path: $OUTPUT_PATH"
echo "Chart format: $CHART_FORMAT"
echo "Cloud providers: $CLOUD_PROVIDERS"
echo "Include networking: $INCLUDE_NETWORKING"
echo "Include security groups: $INCLUDE_SECURITY_GROUPS"

# Create output directory
mkdir -p "$OUTPUT_PATH"

# Function to analyze Terraform files
analyze_terraform() {
    local tf_files=()
    local resources=()
    
    echo "🔍 Analyzing Terraform files..."
    
    while IFS= read -r -d '' file; do
        tf_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.tf" -type f -print0)
    
    for file in "${tf_files[@]}"; do
        if [ -f "$file" ]; then
            # Extract resource declarations
            local tf_resources=$(grep -E "^resource\s+" "$file" | sed -E 's/resource\s+"([^"]+)"\s+"([^"]+)".*/\1|\2/')
            
            while IFS='|' read -r resource_type resource_name; do
                if [ -n "$resource_type" ] && [ -n "$resource_name" ]; then
                    # Extract resource configuration
                    local resource_config=$(sed -n "/^resource \"$resource_type\" \"$resource_name\"/,/^}/p" "$file")
                    
                    # Extract common attributes
                    local availability_zone=$(echo "$resource_config" | grep -E "availability_zone\s*=" | sed -E 's/.*=\s*"([^"]+)".*/\1/' | head -1)
                    local vpc_id=$(echo "$resource_config" | grep -E "vpc_id\s*=" | sed -E 's/.*=\s*"?([^"]+)"?.*/\1/' | head -1)
                    local subnet_id=$(echo "$resource_config" | grep -E "subnet_id\s*=" | sed -E 's/.*=\s*"?([^"]+)"?.*/\1/' | head -1)
                    local security_groups=$(echo "$resource_config" | grep -E "security_groups\s*=" | sed -E 's/.*=\s*\[(.*)\].*/\1/' | head -1)
                    
                    resources+=("terraform|$resource_type|$resource_name|$availability_zone|$vpc_id|$subnet_id|$security_groups")
                fi
            done <<< "$tf_resources"
        fi
    done
    
    printf '%s\n' "${resources[@]}"
}

# Function to analyze CloudFormation templates
analyze_cloudformation() {
    local cf_files=()
    local resources=()
    
    echo "🔍 Analyzing CloudFormation templates..."
    
    while IFS= read -r -d '' file; do
        cf_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.yaml" -o -name "*.yml" -o -name "*.json" -type f -exec grep -l "AWSTemplateFormatVersion\|Resources:" {} \; -print0)
    
    for file in "${cf_files[@]}"; do
        if [ -f "$file" ]; then
            # Parse YAML/JSON for resources
            if command -v yq >/dev/null 2>&1; then
                # Using yq for YAML parsing
                local cf_resources=$(yq eval '.Resources | keys[]' "$file" 2>/dev/null || echo "")
                
                while IFS= read -r resource_name; do
                    if [ -n "$resource_name" ]; then
                        local resource_type=$(yq eval ".Resources.\"$resource_name\".Type" "$file" 2>/dev/null || echo "")
                        local properties=$(yq eval ".Resources.\"$resource_name\".Properties" "$file" 2>/dev/null || echo "")
                        
                        resources+=("cloudformation|$resource_type|$resource_name|||")
                    fi
                done <<< "$cf_resources"
            else
                # Fallback to grep-based parsing
                local cf_resources=$(grep -A 1 -E "^\s+\w+:" "$file" | grep -B 1 "Type:" | grep -E "^\s+\w+:" | sed 's/^\s*//' | sed 's/://')
                
                while IFS= read -r resource_name; do
                    if [ -n "$resource_name" ]; then
                        local resource_type=$(grep -A 5 "$resource_name:" "$file" | grep "Type:" | sed -E 's/.*Type:\s*([^\s]+).*/\1/' | head -1)
                        resources+=("cloudformation|$resource_type|$resource_name|||")
                    fi
                done <<< "$cf_resources"
            fi
        fi
    done
    
    printf '%s\n' "${resources[@]}"
}

# Function to analyze ARM/Bicep templates
analyze_arm_bicep() {
    local arm_files=()
    local resources=()
    
    echo "🔍 Analyzing ARM/Bicep templates..."
    
    # ARM templates (JSON)
    while IFS= read -r -d '' file; do
        arm_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.json" -exec grep -l "\$schema.*deploymentTemplate" {} \; -print0)
    
    # Bicep files
    while IFS= read -r -d '' file; do
        arm_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.bicep" -type f -print0)
    
    for file in "${arm_files[@]}"; do
        if [ -f "$file" ]; then
            if [[ "$file" == *.bicep ]]; then
                # Parse Bicep files
                local bicep_resources=$(grep -E "^resource\s+" "$file" | sed -E "s/resource\s+(\w+)\s+'([^']+)'\s*=.*/\1|\2/")
                
                while IFS='|' read -r resource_name resource_type; do
                    if [ -n "$resource_name" ] && [ -n "$resource_type" ]; then
                        resources+=("bicep|$resource_type|$resource_name|||")
                    fi
                done <<< "$bicep_resources"
            else
                # Parse ARM JSON templates
                if command -v jq >/dev/null 2>&1; then
                    local arm_resources=$(jq -r '.resources[]? | .name + "|" + .type' "$file" 2>/dev/null || echo "")
                    
                    while IFS='|' read -r resource_name resource_type; do
                        if [ -n "$resource_name" ] && [ -n "$resource_type" ]; then
                            resources+=("arm|$resource_type|$resource_name|||")
                        fi
                    done <<< "$arm_resources"
                fi
            fi
        fi
    done
    
    printf '%s\n' "${resources[@]}"
}

# Function to analyze Kubernetes manifests
analyze_kubernetes() {
    local k8s_files=()
    local resources=()
    
    echo "🔍 Analyzing Kubernetes manifests..."
    
    while IFS= read -r -d '' file; do
        k8s_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.yaml" -o -name "*.yml" -type f -exec grep -l "apiVersion:\|kind:" {} \; -print0)
    
    for file in "${k8s_files[@]}"; do
        if [ -f "$file" ]; then
            # Parse Kubernetes YAML
            if command -v yq >/dev/null 2>&1; then
                local k8s_resources=$(yq eval '.kind + "|" + (.metadata.name // "unnamed")' "$file" 2>/dev/null || echo "")
                
                while IFS='|' read -r kind name; do
                    if [ -n "$kind" ] && [ -n "$name" ] && [ "$kind" != "null" ]; then
                        local namespace=$(yq eval '.metadata.namespace // "default"' "$file" 2>/dev/null || echo "default")
                        resources+=("kubernetes|$kind|$name|$namespace||")
                    fi
                done <<< "$k8s_resources"
            else
                # Fallback to grep-based parsing
                local kinds=$(grep "^kind:" "$file" | sed 's/kind:\s*//')
                local names=$(grep "^\s*name:" "$file" | sed 's/.*name:\s*//' | head -1)
                
                if [ -n "$kinds" ] && [ -n "$names" ]; then
                    resources+=("kubernetes|$kinds|$names|default||")
                fi
            fi
        fi
    done
    
    printf '%s\n' "${resources[@]}"
}

# Function to analyze Docker configurations
analyze_docker() {
    local docker_files=()
    local resources=()
    
    echo "🔍 Analyzing Docker configurations..."
    
    # Dockerfiles
    while IFS= read -r -d '' file; do
        docker_files+=("$file")
    done < <(find "$INPUT_PATH" -name "Dockerfile*" -type f -print0)
    
    # Docker Compose files
    while IFS= read -r -d '' file; do
        docker_files+=("$file")
    done < <(find "$INPUT_PATH" -name "docker-compose*.yml" -o -name "docker-compose*.yaml" -type f -print0)
    
    for file in "${docker_files[@]}"; do
        if [ -f "$file" ]; then
            local filename=$(basename "$file")
            
            if [[ "$filename" == "Dockerfile"* ]]; then
                # Parse Dockerfile
                local base_image=$(grep -E "^FROM\s+" "$file" | head -1 | sed -E 's/FROM\s+([^\s]+).*/\1/')
                local expose_ports=$(grep -E "^EXPOSE\s+" "$file" | sed -E 's/EXPOSE\s+(.+)/\1/')
                
                resources+=("docker|Dockerfile|$filename|$base_image|$expose_ports|")
                
            elif [[ "$filename" == docker-compose* ]]; then
                # Parse Docker Compose
                if command -v yq >/dev/null 2>&1; then
                    local services=$(yq eval '.services | keys[]' "$file" 2>/dev/null || echo "")
                    
                    while IFS= read -r service; do
                        if [ -n "$service" ]; then
                            local image=$(yq eval ".services.\"$service\".image" "$file" 2>/dev/null || echo "")
                            local ports=$(yq eval ".services.\"$service\".ports[]?" "$file" 2>/dev/null || echo "")
                            
                            resources+=("docker-compose|Service|$service|$image|$ports|")
                        fi
                    done <<< "$services"
                fi
            fi
        fi
    done
    
    printf '%s\n' "${resources[@]}"
}

# Function to generate AWS infrastructure diagram
generate_aws_diagram() {
    local resources="$1"
    
    echo "📊 Generating AWS infrastructure diagram..."
    
    cat > "$OUTPUT_PATH/aws-infrastructure.puml" << EOF
@startuml AWS_Infrastructure
!include <awslib/AWSCommon>
!include <awslib/Compute/all>
!include <awslib/Storage/all>
!include <awslib/Database/all>
!include <awslib/NetworkingContentDelivery/all>
!include <awslib/SecurityIdentityCompliance/all>
!include <awslib/ApplicationIntegration/all>
!include <awslib/Analytics/all>

title AWS Infrastructure Architecture

EOF

    # Process AWS resources
    echo "$resources" | grep -E "(terraform|cloudformation)" | while IFS='|' read -r source resource_type resource_name az vpc subnet sg; do
        if [ -n "$resource_type" ] && [ -n "$resource_name" ]; then
            case "$resource_type" in
                "aws_instance"|"AWS::EC2::Instance")
                    echo "EC2Instance($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
                "aws_s3_bucket"|"AWS::S3::Bucket")
                    echo "S3Bucket($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
                "aws_db_instance"|"AWS::RDS::DBInstance")
                    echo "RDSInstance($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
                "aws_vpc"|"AWS::EC2::VPC")
                    echo "VPC($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
                "aws_subnet"|"AWS::EC2::Subnet")
                    echo "PublicSubnet($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
                "aws_security_group"|"AWS::EC2::SecurityGroup")
                    echo "SecurityGroup($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
                "aws_load_balancer"|"AWS::ElasticLoadBalancing::LoadBalancer")
                    echo "ApplicationLoadBalancer($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
                "aws_lambda_function"|"AWS::Lambda::Function")
                    echo "Lambda($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
                *)
                    echo "component \"$resource_name\" as $resource_name" >> "$OUTPUT_PATH/aws-infrastructure.puml"
                    ;;
            esac
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/aws-infrastructure.puml"
    echo "@enduml" >> "$OUTPUT_PATH/aws-infrastructure.puml"
}

# Function to generate Azure infrastructure diagram
generate_azure_diagram() {
    local resources="$1"
    
    echo "📊 Generating Azure infrastructure diagram..."
    
    cat > "$OUTPUT_PATH/azure-infrastructure.puml" << EOF
@startuml Azure_Infrastructure
!include <azure/AzureCommon>
!include <azure/Compute/all>
!include <azure/Storage/all>
!include <azure/Databases/all>
!include <azure/Networking/all>
!include <azure/Security/all>
!include <azure/Web/all>
!include <azure/Analytics/all>

' Include GCP support
!include <gcp/GCPCommon>
!include <gcp/Compute/all>
!include <gcp/Storage/all>
!include <gcp/Database/all>
!include <gcp/Networking/all>
!include <gcp/Security/all>

title Azure Infrastructure Architecture

EOF

    # Process Azure resources
    echo "$resources" | grep -E "(arm|bicep)" | while IFS='|' read -r source resource_type resource_name az vpc subnet sg; do
        if [ -n "$resource_type" ] && [ -n "$resource_name" ]; then
            case "$resource_type" in
                "Microsoft.Compute/virtualMachines")
                    echo "AzureVm($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/azure-infrastructure.puml"
                    ;;
                "Microsoft.Storage/storageAccounts")
                    echo "AzureStorageAccount($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/azure-infrastructure.puml"
                    ;;
                "Microsoft.Sql/servers")
                    echo "AzureSqlDatabase($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/azure-infrastructure.puml"
                    ;;
                "Microsoft.Network/virtualNetworks")
                    echo "AzureVirtualNetwork($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/azure-infrastructure.puml"
                    ;;
                "Microsoft.Web/sites")
                    echo "AzureWebApp($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/azure-infrastructure.puml"
                    ;;
                "Microsoft.ContainerInstance/containerGroups")
                    echo "AzureContainerInstances($resource_name, \"$resource_name\", \"\")" >> "$OUTPUT_PATH/azure-infrastructure.puml"
                    ;;
                *)
                    echo "component \"$resource_name\" as $resource_name" >> "$OUTPUT_PATH/azure-infrastructure.puml"
                    ;;
            esac
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/azure-infrastructure.puml"
    echo "@enduml" >> "$OUTPUT_PATH/azure-infrastructure.puml"
}

# Function to generate GCP infrastructure diagram
generate_gcp_diagram() {
    local resources="$1"
    
    echo "📊 Generating GCP infrastructure diagram..."
    
    # Create PlantUML diagram for GCP
    cat > "$OUTPUT_PATH/gcp-infrastructure.puml" << 'PLANTUML_EOF'
@startuml gcp-infrastructure
!include <gcp/GCPCommon>
!include <gcp/Compute/all>
!include <gcp/Storage/all>
!include <gcp/Database/all>
!include <gcp/Networking/all>
!include <gcp/Security/all>
!include <gcp/Analytics/all>
!include <gcp/AI/all>

title GCP Infrastructure Architecture

skinparam backgroundColor #FFFFFF
skinparam componentStyle rectangle

' GCP Resources
PLANTUML_EOF

    echo -e "$resources" | grep "google_\|gcp_\|GCP::\|google-cloud" | while IFS='|' read -r platform type name description; do
        if [ -n "$name" ]; then
            case "$type" in
                *"Cloud Function"*|*"function"*)
                    echo "CloudFunction($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *"Cloud SQL"*|*"database"*)
                    echo "CloudSQL($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *"Cloud Storage"*|*"bucket"*)
                    echo "CloudStorage($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *"Compute Engine"*|*"instance"*)
                    echo "ComputeEngine($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *"Kubernetes"*|*"cluster"*)
                    echo "GKE($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *"Pub/Sub"*|*"pubsub"*)
                    echo "PubSub($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *"BigQuery"*|*"bigquery"*)
                    echo "BigQuery($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *"Cloud Run"*|*"cloudrun"*)
                    echo "CloudRun($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *"App Engine"*|*"appengine"*)
                    echo "AppEngine($name, \"$name\", \"$description\")" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
                *)
                    echo "component \"$name\" as $name" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
                    ;;
            esac
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
    echo "@enduml" >> "$OUTPUT_PATH/gcp-infrastructure.puml"
}

# Function to generate Mermaid architecture diagram for AWS
generate_aws_mermaid_architecture() {
    local resources="$1"
    
    echo "📊 Generating AWS Mermaid architecture diagram..."
    
    # Create the AWS architecture markdown file
    cat > "$OUTPUT_PATH/aws-architecture.md" << EOF
# AWS Infrastructure Architecture

Generated on: $(date -u)
EOF
    
    # Add the Mermaid diagram without variable substitution issues
    cat >> "$OUTPUT_PATH/aws-architecture.md" << 'MERMAID_EOF'

```mermaid
architecture-beta
    group aws_cloud(logos:aws)[AWS Cloud Infrastructure]

MERMAID_EOF

    # Parse AWS resources and create appropriate services with logos
    echo -e "$resources" | grep "aws_\|AWS::" | while IFS='|' read -r platform type name description; do
        # Map AWS resource types to appropriate logos
        case "$type" in
            *"Lambda"*|*"function"*)
                echo "    service $name(logos:aws-lambda)[$name - Lambda Function] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"RDS"*|*"Aurora"*|*"database"*)
                echo "    service $name(logos:aws-aurora)[$name - RDS Database] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"S3"*|*"bucket"*)
                echo "    service $name(logos:aws-s3)[$name - S3 Storage] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"EC2"*|*"instance"*)
                echo "    service $name(logos:aws-ec2)[$name - EC2 Instance] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"DynamoDB"*|*"dynamodb"*)
                echo "    service $name(logos:aws-dynamodb)[$name - DynamoDB] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"API"*|*"Gateway"*)
                echo "    service $name(logos:aws-api-gateway)[$name - API Gateway] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"CloudFront"*|*"CDN"*)
                echo "    service $name(logos:aws-cloudfront)[$name - CloudFront] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"Cognito"*)
                echo "    service $name(logos:aws-cognito)[$name - Cognito Auth] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"SNS"*)
                echo "    service $name(logos:aws-sns)[$name - SNS] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"SQS"*)
                echo "    service $name(logos:aws-sqs)[$name - SQS] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"CloudWatch"*)
                echo "    service $name(logos:aws-cloudwatch)[$name - CloudWatch] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"VPC"*|*"Network"*)
                echo "    service $name(logos:aws-vpc)[$name - VPC] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *"IAM"*)
                echo "    service $name(logos:aws-iam)[$name - IAM] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;; 
            *)
                echo "    service $name(logos:aws)[$name - AWS Service] in aws_cloud" >> "$OUTPUT_PATH/aws-architecture.md"
                ;;
        esac
    done

    # Add some logical connections (simplified)
    cat >> "$OUTPUT_PATH/aws-architecture.md" << 'MERMAID_CLOSE_EOF'

    %% Example connections - customize based on your architecture
    %% api_gateway:R --> L:lambda
    %% lambda:R --> L:rds
    %% lambda:B --> T:dynamodb
```

## AWS Services Detected

MERMAID_CLOSE_EOF

    echo -e "$resources" | grep "aws_\|AWS::" | while IFS='|' read -r platform type name description; do
        echo "- **$name** ($type): $description" >> "$OUTPUT_PATH/aws-architecture.md"
    done
    
    echo "" >> "$OUTPUT_PATH/aws-architecture.md"
}

# Function to generate Mermaid architecture diagram for Azure
generate_azure_mermaid_architecture() {
    local resources="$1"
    
    echo "📊 Generating Azure Mermaid architecture diagram..."
    
    # Create the Azure architecture markdown file
    cat > "$OUTPUT_PATH/azure-architecture.md" << EOF
# Azure Infrastructure Architecture

Generated on: $(date -u)
EOF
    
    # Add the Mermaid diagram without variable substitution issues
    cat >> "$OUTPUT_PATH/azure-architecture.md" << 'MERMAID_EOF'

```mermaid
architecture-beta
    group azure_cloud(logos:azure)[Azure Cloud Infrastructure]

MERMAID_EOF

    # Parse Azure resources and create appropriate services with specific Azure service logos
    echo -e "$resources" | grep "Microsoft\.\|bicep\|arm\|azure" | while IFS='|' read -r platform type name description; do
        # Azure services with specific service logos where available
        case "$type" in
            *"Web"*|*"App"*|*"sites"*)
                echo "    service $name(logos:azure)[$name - App Service] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"Function"*|*"functions"*)
                echo "    service $name(logos:azure-functions)[$name - Azure Functions] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"Sql"*|*"Database"*|*"servers"*)
                echo "    service $name(logos:azure-sql-database)[$name - SQL Database] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"Storage"*|*"storageAccounts"*)
                echo "    service $name(logos:azure-storage)[$name - Storage Account] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"Cosmos"*|*"DocumentDB"*)
                echo "    service $name(logos:azure-cosmos-db)[$name - Cosmos DB] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"KeyVault"*|*"vaults"*)
                echo "    service $name(logos:azure-key-vault)[$name - Key Vault] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"Network"*|*"virtualNetworks"*)
                echo "    service $name(logos:azure-virtual-network)[$name - Virtual Network] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"Container"*|*"containerGroups"*)
                echo "    service $name(logos:azure-container-instances)[$name - Container Instance] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"Compute"*|*"virtualMachines"*)
                echo "    service $name(logos:azure-virtual-machines)[$name - Virtual Machine] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"ServiceBus"*|*"servicebus"*)
                echo "    service $name(logos:azure-service-bus)[$name - Service Bus] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *"Monitor"*|*"insights"*)
                echo "    service $name(logos:azure-monitor)[$name - Monitor/Insights] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
            *)
                echo "    service $name(logos:azure)[$name - Azure Service] in azure_cloud" >> "$OUTPUT_PATH/azure-architecture.md"
                ;;
        esac
    done

    # Add some logical connections (simplified)
    cat >> "$OUTPUT_PATH/azure-architecture.md" << 'MERMAID_CLOSE_EOF'

    %% Example connections - customize based on your architecture
    %% app_service:R --> L:sql_database
    %% functions:B --> T:cosmos_db
    %% api_management:R --> L:app_service
```

## Azure Services Detected

MERMAID_CLOSE_EOF

    echo -e "$resources" | grep "Microsoft\.\|bicep\|arm\|azure" | while IFS='|' read -r platform type name description; do
        echo "- **$name** ($type): $description" >> "$OUTPUT_PATH/azure-architecture.md"
    done
    
    echo "" >> "$OUTPUT_PATH/azure-architecture.md"
}

# Function to generate Mermaid architecture diagram for GCP
generate_gcp_mermaid_architecture() {
    local resources="$1"
    
    echo "📊 Generating GCP Mermaid architecture diagram..."
    
    # Create the GCP architecture markdown file
    cat > "$OUTPUT_PATH/gcp-architecture.md" << EOF
# GCP Infrastructure Architecture

Generated on: $(date -u)
EOF

    # Add the Mermaid diagram without variable substitution issues
    cat >> "$OUTPUT_PATH/gcp-architecture.md" << 'MERMAID_EOF'

```mermaid
architecture-beta
    group gcp_cloud(logos:google-cloud-platform)[Google Cloud Platform]
MERMAID_EOF

    # Parse GCP resources and create appropriate services with specific GCP service logos
    echo -e "$resources" | grep "google_\|gcp_\|GCP::\|google-cloud" | while IFS='|' read -r platform type name description; do
        # GCP services with specific service logos where available
        case "$type" in
            *"Cloud Function"*|*"function"*)
                echo "    service $name(logos:google-cloud-functions)[$name - Cloud Functions] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"Cloud SQL"*|*"database"*)
                echo "    service $name(logos:google-cloud-sql)[$name - Cloud SQL] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"Cloud Storage"*|*"bucket"*)
                echo "    service $name(logos:google-cloud-storage)[$name - Cloud Storage] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"Compute Engine"*|*"instance"*)
                echo "    service $name(logos:google-compute-engine)[$name - Compute Engine] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"Kubernetes"*|*"cluster"*)
                echo "    service $name(logos:google-kubernetes-engine)[$name - GKE Cluster] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"Pub/Sub"*|*"pubsub"*)
                echo "    service $name(logos:google-cloud-pub-sub)[$name - Pub/Sub] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"BigQuery"*|*"bigquery"*)
                echo "    service $name(logos:google-bigquery)[$name - BigQuery] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"Firebase"*|*"firebase"*)
                echo "    service $name(logos:firebase)[$name - Firebase] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"Cloud Run"*|*"cloudrun"*)
                echo "    service $name(logos:google-cloud-run)[$name - Cloud Run] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *"App Engine"*|*"appengine"*)
                echo "    service $name(logos:google-app-engine)[$name - App Engine] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
            *)
                echo "    service $name(logos:google-cloud-platform)[$name - GCP Service] in gcp_cloud" >> "$OUTPUT_PATH/gcp-architecture.md"
                ;;
        esac
    done

    # Add some logical connections (simplified)
    cat >> "$OUTPUT_PATH/gcp-architecture.md" << 'MERMAID_CLOSE_EOF'

    %% Example connections - customize based on your architecture
    %% cloud_function:R --> L:cloud_sql
    %% app_engine:B --> T:cloud_storage
    %% compute_engine:R --> L:cloud_storage
```

## GCP Services Detected

MERMAID_CLOSE_EOF

    echo -e "$resources" | grep "google_\|gcp_\|GCP::\|google-cloud" | while IFS='|' read -r platform type name description; do
        echo "- **$name** ($type): $description" >> "$OUTPUT_PATH/gcp-architecture.md"
    done
    
    echo "" >> "$OUTPUT_PATH/gcp-architecture.md"
}

# Function to generate multi-cloud Mermaid architecture
generate_multicloud_mermaid_architecture() {
    local resources="$1"
    
    echo "📊 Generating Multi-Cloud Mermaid architecture diagram..."
    
    # Create the multi-cloud architecture markdown file
    cat > "$OUTPUT_PATH/multicloud-architecture.md" << EOF
# Multi-Cloud Infrastructure Architecture

Generated on: $(date -u)
EOF
    
    # Add the Mermaid diagram without variable substitution issues
    cat >> "$OUTPUT_PATH/multicloud-architecture.md" << 'MERMAID_EOF'

```mermaid
architecture-beta
MERMAID_EOF

    # Check if we have AWS resources
    if echo -e "$resources" | grep -q "aws_\|AWS::"; then
        echo "    group aws_region(logos:aws)[AWS Region]" >> "$OUTPUT_PATH/multicloud-architecture.md"
    fi

    # Check if we have Azure resources
    if echo -e "$resources" | grep -q "Microsoft\.\|bicep\|arm\|azure"; then
        echo "    group azure_region(logos:azure)[Azure Region]" >> "$OUTPUT_PATH/multicloud-architecture.md"
    fi

    # Check if we have GCP resources
    if echo -e "$resources" | grep -q "google_\|gcp_\|GCP::\|google-cloud"; then
        echo "    group gcp_region(logos:google-cloud-platform)[GCP Region]" >> "$OUTPUT_PATH/multicloud-architecture.md"
    fi

    echo "" >> "$OUTPUT_PATH/multicloud-architecture.md"

    # Add AWS services
    echo -e "$resources" | grep "aws_\|AWS::" | head -5 | while IFS='|' read -r platform type name description; do
        case "$type" in
            *"Lambda"*|*"function"*)
                echo "    service aws_$name(logos:aws-lambda)[$name] in aws_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *"RDS"*|*"Aurora"*|*"database"*)
                echo "    service aws_$name(logos:aws-aurora)[$name] in aws_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *"S3"*|*"bucket"*)
                echo "    service aws_$name(logos:aws-s3)[$name] in aws_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *)
                echo "    service aws_$name(logos:aws)[$name] in aws_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
        esac
    done

    # Add Azure services
    echo -e "$resources" | grep "Microsoft\.\|bicep\|arm\|azure" | head -5 | while IFS='|' read -r platform type name description; do
        echo "    service azure_$name(logos:azure)[$name] in azure_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
    done

    # Add GCP services
    echo -e "$resources" | grep "google_\|gcp_\|GCP::\|google-cloud" | head -5 | while IFS='|' read -r platform type name description; do
        case "$type" in
            *"Cloud Function"*|*"function"*)
                echo "    service gcp_$name(logos:google-cloud-functions)[$name] in gcp_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *"Cloud SQL"*|*"database"*)
                echo "    service gcp_$name(logos:google-cloud-sql)[$name] in gcp_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *"Cloud Storage"*|*"bucket"*)
                echo "    service gcp_$name(logos:google-cloud-storage)[$name] in gcp_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *"Compute Engine"*|*"instance"*)
                echo "    service gcp_$name(logos:google-compute-engine)[$name] in gcp_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *"Kubernetes"*|*"cluster"*)
                echo "    service gcp_$name(logos:google-kubernetes-engine)[$name] in gcp_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *"Pub/Sub"*|*"pubsub"*)
                echo "    service gcp_$name(logos:google-cloud-pub-sub)[$name] in gcp_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
            *)
                echo "    service gcp_$name(logos:google-cloud-platform)[$name] in gcp_region" >> "$OUTPUT_PATH/multicloud-architecture.md"
                ;;
        esac
    done

    cat >> "$OUTPUT_PATH/multicloud-architecture.md" << 'MERMAID_CLOSE_EOF'

    %% Cross-cloud connections example
    %% aws_service{group}:R --> L:azure_service{group}
```

## Infrastructure Summary

MERMAID_CLOSE_EOF

    cat >> "$OUTPUT_PATH/multicloud-architecture.md" << 'SUMMARY_EOF'

### AWS Services
SUMMARY_EOF

    echo -e "$resources" | grep "aws_\|AWS::" | while IFS='|' read -r platform type name description; do
        echo "- **$name** ($type): $description" >> "$OUTPUT_PATH/multicloud-architecture.md"
    done

    echo "" >> "$OUTPUT_PATH/multicloud-architecture.md"
    echo "### Azure Services" >> "$OUTPUT_PATH/multicloud-architecture.md"

    echo -e "$resources" | grep "Microsoft\.\|bicep\|arm\|azure" | while IFS='|' read -r platform type name description; do
        echo "- **$name** ($type): $description" >> "$OUTPUT_PATH/multicloud-architecture.md"
    done
    
    echo "" >> "$OUTPUT_PATH/multicloud-architecture.md"
    echo "### GCP Services" >> "$OUTPUT_PATH/multicloud-architecture.md"

    echo -e "$resources" | grep "google_\|gcp_\|GCP::\|google-cloud" | while IFS='|' read -r platform type name description; do
        echo "- **$name** ($type): $description" >> "$OUTPUT_PATH/multicloud-architecture.md"
    done
    
    echo "" >> "$OUTPUT_PATH/multicloud-architecture.md"
}

# Function to generate Kubernetes diagram
generate_kubernetes_diagram() {
    local resources="$1"
    
    echo "🐛 Generating Kubernetes infrastructure diagram..."
    
    cat > "$OUTPUT_PATH/kubernetes-infrastructure.puml" << EOF
@startuml Kubernetes_Infrastructure
!theme plain

title Kubernetes Infrastructure

EOF

    echo "$resources" | grep "kubernetes" | while IFS='|' read -r source type name namespace extra; do
        if [ -n "$name" ]; then
            case "$type" in
                "Deployment"|"deployment")
                    echo "component \"$name\" as $name {" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    echo "  note : Deployment" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    if [ -n "$namespace" ] && [ "$namespace" != "default" ]; then
                        echo "  note : Namespace: $namespace" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    fi
                    echo "}" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    ;;
                "Service"|"service")
                    echo "interface \"$name\" as ${name}_svc" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    echo "$name -- ${name}_svc" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    ;;
                "ConfigMap"|"configmap")
                    echo "database \"$name\" as ${name}_cm" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    echo "$name ..> ${name}_cm : uses" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    ;;
                "Secret"|"secret")
                    echo "database \"$name\" as ${name}_secret <<secret>>" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    echo "$name ..> ${name}_secret : uses" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    ;;
                "Ingress"|"ingress")
                    echo "cloud \"$name\" as ${name}_ingress" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                    ;;
            esac
        fi
    done

    echo "" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
    echo "@enduml" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
}

# Function to generate Docker diagram
generate_docker_diagram() {
    local resources="$1"
    
    echo "📊 Generating Docker infrastructure diagram..."
    
    cat > "$OUTPUT_PATH/docker-infrastructure.puml" << EOF
@startuml Docker_Infrastructure
!theme plain

skinparam component {
    BackgroundColor #E6F3FF
    BorderColor #4A90E2
}

title Docker Infrastructure

EOF

    echo "$resources" | grep "docker" | while IFS='|' read -r source type name image ports extra; do
        if [ -n "$name" ]; then
            case "$type" in
                "Dockerfile")
                    echo "component \"$name\" as $name {" >> "$OUTPUT_PATH/docker-infrastructure.puml"
                    if [ -n "$image" ]; then
                        echo "  note : Base Image: $image" >> "$OUTPUT_PATH/docker-infrastructure.puml"
                    fi
                    if [ -n "$ports" ]; then
                        echo "  note : Exposed Ports: $ports" >> "$OUTPUT_PATH/docker-infrastructure.puml"
                    fi
                    echo "}" >> "$OUTPUT_PATH/docker-infrastructure.puml"
                    ;;
                "Service")
                    echo "component \"$name\" as ${name}_service {" >> "$OUTPUT_PATH/docker-infrastructure.puml"
                    if [ -n "$image" ]; then
                        echo "  note : Image: $image" >> "$OUTPUT_PATH/docker-infrastructure.puml"
                    fi
                    if [ -n "$ports" ]; then
                        echo "  note : Ports: $ports" >> "$OUTPUT_PATH/docker-infrastructure.puml"
                    fi
                    echo "}" >> "$OUTPUT_PATH/docker-infrastructure.puml"
                    ;;
            esac
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/docker-infrastructure.puml"
    echo "@enduml" >> "$OUTPUT_PATH/docker-infrastructure.puml"
}

# Main execution
echo "🔍 Analyzing infrastructure configurations..."

# Collect all infrastructure resources
all_resources=""

# Terraform analysis
terraform_resources=$(analyze_terraform)
if [ -n "$terraform_resources" ]; then
    all_resources="$all_resources\n$terraform_resources"
fi

# CloudFormation analysis
cf_resources=$(analyze_cloudformation)
if [ -n "$cf_resources" ]; then
    all_resources="$all_resources\n$cf_resources"
fi

# ARM/Bicep analysis
arm_resources=$(analyze_arm_bicep)
if [ -n "$arm_resources" ]; then
    all_resources="$all_resources\n$arm_resources"
fi

# Kubernetes analysis
k8s_resources=$(analyze_kubernetes)
if [ -n "$k8s_resources" ]; then
    all_resources="$all_resources\n$k8s_resources"
fi

# Docker analysis
docker_resources=$(analyze_docker)
if [ -n "$docker_resources" ]; then
    all_resources="$all_resources\n$docker_resources"
fi

# Generate diagrams based on detected resources
if [ -n "$all_resources" ]; then
    # AWS diagram
    if echo "$CLOUD_PROVIDERS" | grep -q "aws" && echo -e "$all_resources" | grep -q "aws_\|AWS::"; then
        if [ "$CHART_FORMAT" = "plantuml" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_aws_diagram "$all_resources"
        fi
        if [ "$CHART_FORMAT" = "mermaid" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_aws_mermaid_architecture "$all_resources"
        fi
    fi
    
    # Azure diagram
    if echo "$CLOUD_PROVIDERS" | grep -q "azure" && echo -e "$all_resources" | grep -q "Microsoft\.\|bicep\|arm"; then
        if [ "$CHART_FORMAT" = "plantuml" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_azure_diagram "$all_resources"
        fi
        if [ "$CHART_FORMAT" = "mermaid" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_azure_mermaid_architecture "$all_resources"
        fi
    fi
    
    # GCP diagram
    if echo "$CLOUD_PROVIDERS" | grep -q "gcp" && echo -e "$all_resources" | grep -q "google_\|gcp_\|GCP::\|google-cloud"; then
        if [ "$CHART_FORMAT" = "plantuml" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_gcp_diagram "$all_resources"
        fi
        if [ "$CHART_FORMAT" = "mermaid" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_gcp_mermaid_architecture "$all_resources"
        fi
    fi
    
    # Multi-cloud architecture if multiple cloud providers are present
    if echo "$CLOUD_PROVIDERS" | grep -q "aws" && echo "$CLOUD_PROVIDERS" | grep -q "azure"; then
        if [ "$CHART_FORMAT" = "mermaid" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_multicloud_mermaid_architecture "$all_resources"
        fi
    fi
    
    # Kubernetes diagram
    if echo -e "$all_resources" | grep -q "kubernetes"; then
        if [ "$CHART_FORMAT" = "plantuml" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_kubernetes_diagram "$all_resources"
        fi
    fi
    
    # Docker diagram
    if echo -e "$all_resources" | grep -q "docker"; then
        if [ "$CHART_FORMAT" = "plantuml" ] || [ "$CHART_FORMAT" = "both" ]; then
            generate_docker_diagram "$all_resources"
        fi
    fi
    
    # Generate overview diagram
    if [ "$CHART_FORMAT" = "plantuml" ] || [ "$CHART_FORMAT" = "both" ]; then
        echo "📊 Generating infrastructure overview..."
        cat > "$OUTPUT_PATH/infrastructure-overview.puml" << EOF
@startuml Infrastructure_Overview
!theme plain

title Infrastructure Overview

note top : Complete infrastructure stack across all platforms

EOF

        # Count resources by type
        resource_counts=$(echo -e "$all_resources" | cut -d'|' -f1 | sort | uniq -c | sort -nr)
        
        echo "$resource_counts" | while read -r count platform; do
            if [ -n "$platform" ] && [ "$count" -gt 0 ]; then
                echo "package \"$platform ($count resources)\" {" >> "$OUTPUT_PATH/infrastructure-overview.puml"
                echo "  component \"$platform Resources\" as ${platform}_resources" >> "$OUTPUT_PATH/infrastructure-overview.puml"
                echo "}" >> "$OUTPUT_PATH/infrastructure-overview.puml"
                echo "" >> "$OUTPUT_PATH/infrastructure-overview.puml"
            fi
        done
        
        echo "@enduml" >> "$OUTPUT_PATH/infrastructure-overview.puml"
    fi
fi

# Create index file
cat > "$OUTPUT_PATH/index.md" << EOF
# Infrastructure Diagrams

Generated on: $(date -u)
Chart Format: $CHART_FORMAT

## Available Infrastructure Diagrams

EOF

if [ "$CHART_FORMAT" = "plantuml" ] || [ "$CHART_FORMAT" = "both" ]; then
    echo "### PlantUML Diagrams (.puml)" >> "$OUTPUT_PATH/index.md"
    echo "" >> "$OUTPUT_PATH/index.md"

    for puml_file in "$OUTPUT_PATH"/*.puml; do
        if [ -f "$puml_file" ]; then
            filename=$(basename "$puml_file" .puml)
            title=$(echo "$filename" | sed 's/-/ /g' | sed 's/\b\w/\U&/g')
            echo "- **[$title]($filename.puml)** - $(get_infra_description "$filename")" >> "$OUTPUT_PATH/index.md"
        fi
    done

    echo "" >> "$OUTPUT_PATH/index.md"
fi

if [ "$CHART_FORMAT" = "mermaid" ] || [ "$CHART_FORMAT" = "both" ]; then
    echo "### Mermaid Architecture Diagrams (.md)" >> "$OUTPUT_PATH/index.md"
    echo "" >> "$OUTPUT_PATH/index.md"

    for md_file in "$OUTPUT_PATH"/*-architecture.md; do
        if [ -f "$md_file" ]; then
            filename=$(basename "$md_file" .md)
            title=$(echo "$filename" | sed 's/-/ /g' | sed 's/\b\w/\U&/g')
            echo "- **[$title]($filename.md)** - $(get_infra_description "$filename") with logos" >> "$OUTPUT_PATH/index.md"
        fi
    done

    echo "" >> "$OUTPUT_PATH/index.md"
fi

# Function to get infrastructure description
get_infra_description() {
    case "$1" in
        *"aws"*) echo "Amazon Web Services infrastructure resources" ;;
        *"azure"*) echo "Microsoft Azure infrastructure resources" ;;
        *"multicloud"*) echo "Multi-cloud infrastructure across AWS and Azure" ;;
        *"kubernetes"*) echo "Kubernetes cluster resources and deployments" ;;
        *"docker"*) echo "Docker containers and compose services" ;;
        *"overview"*) echo "Complete infrastructure overview across all platforms" ;;
        *) echo "Infrastructure resources" ;;
    esac
}

echo "" >> "$OUTPUT_PATH/index.md"
echo "## Configuration" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"
echo "- **Chart Format**: $CHART_FORMAT" >> "$OUTPUT_PATH/index.md"
echo "- **Cloud Providers**: $CLOUD_PROVIDERS" >> "$OUTPUT_PATH/index.md"
echo "- **Include Networking**: $INCLUDE_NETWORKING" >> "$OUTPUT_PATH/index.md"
echo "- **Include Security Groups**: $INCLUDE_SECURITY_GROUPS" >> "$OUTPUT_PATH/index.md"

if [ "$CHART_FORMAT" = "plantuml" ] || [ "$CHART_FORMAT" = "both" ]; then
    echo "- **PlantUML Files Generated**: $(ls -1 "$OUTPUT_PATH"/*.puml 2>/dev/null | wc -l)" >> "$OUTPUT_PATH/index.md"
fi
if [ "$CHART_FORMAT" = "mermaid" ] || [ "$CHART_FORMAT" = "both" ]; then
    echo "- **Mermaid Files Generated**: $(ls -1 "$OUTPUT_PATH"/*-architecture.md 2>/dev/null | wc -l)" >> "$OUTPUT_PATH/index.md"
fi

echo "" >> "$OUTPUT_PATH/index.md"
echo "## Infrastructure Statistics" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"

if [ -n "$all_resources" ]; then
    echo "### Resources by Platform" >> "$OUTPUT_PATH/index.md"
    echo "" >> "$OUTPUT_PATH/index.md"
    
    echo -e "$all_resources" | cut -d'|' -f1 | sort | uniq -c | sort -nr | while read -r count platform; do
        if [ -n "$platform" ]; then
            echo "- **$platform**: $count resources" >> "$OUTPUT_PATH/index.md"
        fi
    done
fi

echo "✅ Infrastructure diagrams generated successfully!"
echo "📁 Output directory: $OUTPUT_PATH"
echo "📄 Files created:"
ls -la "$OUTPUT_PATH/"
