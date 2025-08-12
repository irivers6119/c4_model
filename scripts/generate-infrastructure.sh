#!/bin/bash

# Infrastructure Diagram Generator Script
# Generates infrastructure diagrams based on IaC analysis

set -e

INPUT_PATH=${INPUT_INPUT_PATH:-"/workspace"}
OUTPUT_PATH=${INPUT_OUTPUT_DIR:-"/workspace/docs/diagrams/infrastructure"}
CLOUD_PROVIDERS=${INPUT_CLOUD_PROVIDERS:-"aws,azure,gcp"}
INCLUDE_NETWORKING=${INPUT_INCLUDE_NETWORKING:-"true"}
INCLUDE_SECURITY_GROUPS=${INPUT_INCLUDE_SECURITY_GROUPS:-"true"}

echo "🏗️ Generating infrastructure diagrams..."
echo "Input path: $INPUT_PATH"
echo "Output path: $OUTPUT_PATH"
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

# Function to generate Kubernetes diagram
generate_kubernetes_diagram() {
    local resources="$1"
    
    echo "📊 Generating Kubernetes infrastructure diagram..."
    
    cat > "$OUTPUT_PATH/kubernetes-infrastructure.puml" << EOF
@startuml Kubernetes_Infrastructure
!theme plain

skinparam package {
    BackgroundColor #E6F7FF
    BorderColor #1890FF
}

title Kubernetes Infrastructure

EOF

    # Group by namespace
    local namespaces=$(echo "$resources" | grep "kubernetes" | cut -d'|' -f4 | sort -u)
    
    while IFS= read -r namespace; do
        if [ -n "$namespace" ]; then
            echo "package \"Namespace: $namespace\" {" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
            
            echo "$resources" | grep "kubernetes" | grep "|$namespace|" | while IFS='|' read -r source kind name ns extra1 extra2; do
                case "$kind" in
                    "Deployment"|"StatefulSet"|"DaemonSet")
                        echo "  component [$name] <<$kind>>" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                        ;;
                    "Service")
                        echo "  interface \"$name\" as ${name}_svc <<Service>>" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                        ;;
                    "Ingress")
                        echo "  boundary \"$name\" as ${name}_ingress <<Ingress>>" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                        ;;
                    "ConfigMap"|"Secret")
                        echo "  storage \"$name\" as ${name}_config <<$kind>>" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                        ;;
                    "PersistentVolumeClaim")
                        echo "  database \"$name\" as ${name}_pvc <<PVC>>" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                        ;;
                    *)
                        echo "  component \"$name\" as $name <<$kind>>" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
                        ;;
                esac
            done
            
            echo "}" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
            echo "" >> "$OUTPUT_PATH/kubernetes-infrastructure.puml"
        fi
    done
    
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
        generate_aws_diagram "$all_resources"
    fi
    
    # Azure diagram
    if echo "$CLOUD_PROVIDERS" | grep -q "azure" && echo -e "$all_resources" | grep -q "Microsoft\.\|bicep\|arm"; then
        generate_azure_diagram "$all_resources"
    fi
    
    # Kubernetes diagram
    if echo -e "$all_resources" | grep -q "kubernetes"; then
        generate_kubernetes_diagram "$all_resources"
    fi
    
    # Docker diagram
    if echo -e "$all_resources" | grep -q "docker"; then
        generate_docker_diagram "$all_resources"
    fi
    
    # Generate overview diagram
    echo "📊 Generating infrastructure overview..."
    cat > "$OUTPUT_PATH/infrastructure-overview.puml" << EOF
@startuml Infrastructure_Overview
!theme plain

title Infrastructure Overview

note top : Complete infrastructure stack across all platforms

EOF

    # Count resources by type
    local resource_counts=$(echo -e "$all_resources" | cut -d'|' -f1 | sort | uniq -c | sort -nr)
    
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

# Create index file
cat > "$OUTPUT_PATH/index.md" << EOF
# Infrastructure Diagrams

Generated on: $(date -u)

## Available Infrastructure Diagrams

EOF

for puml_file in "$OUTPUT_PATH"/*.puml; do
    if [ -f "$puml_file" ]; then
        filename=$(basename "$puml_file" .puml)
        title=$(echo "$filename" | sed 's/-/ /g' | sed 's/\b\w/\U&/g')
        echo "- **[$title]($filename.puml)** - $(get_infra_description "$filename")" >> "$OUTPUT_PATH/index.md"
    fi
done

# Function to get infrastructure description
get_infra_description() {
    case "$1" in
        *"aws"*) echo "Amazon Web Services infrastructure resources" ;;
        *"azure"*) echo "Microsoft Azure infrastructure resources" ;;
        *"kubernetes"*) echo "Kubernetes cluster resources and deployments" ;;
        *"docker"*) echo "Docker containers and compose services" ;;
        *"overview"*) echo "Complete infrastructure overview across all platforms" ;;
        *) echo "Infrastructure resources" ;;
    esac
}

echo "" >> "$OUTPUT_PATH/index.md"
echo "## Configuration" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"
echo "- **Cloud Providers**: $CLOUD_PROVIDERS" >> "$OUTPUT_PATH/index.md"
echo "- **Include Networking**: $INCLUDE_NETWORKING" >> "$OUTPUT_PATH/index.md"
echo "- **Include Security Groups**: $INCLUDE_SECURITY_GROUPS" >> "$OUTPUT_PATH/index.md"
echo "- **Files Generated**: $(ls -1 "$OUTPUT_PATH"/*.puml 2>/dev/null | wc -l)" >> "$OUTPUT_PATH/index.md"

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
