#!/bin/bash

# Repository Analysis Script
# Analyzes repository structure and determines what types of diagrams to generate

set -e

INPUT_PATH=${INPUT_INPUT_PATH:-"/workspace"}
OUTPUT_PATH=${INPUT_OUTPUT_DIR:-"/workspace/analysis"}
ANALYSIS_DEPTH=${INPUT_ANALYSIS_DEPTH:-"deep"}

echo "🔍 Starting repository analysis..."
echo "Input path: $INPUT_PATH"
echo "Output path: $OUTPUT_PATH"
echo "Analysis depth: $ANALYSIS_DEPTH"

# Create output directory
mkdir -p "$OUTPUT_PATH"

# Initialize analysis results
cat > "$OUTPUT_PATH/analysis.json" << EOF
{
  "repository": {
    "path": "$INPUT_PATH",
    "type": "unknown",
    "languages": [],
    "frameworks": [],
    "hasInfrastructure": false,
    "hasApplicationCode": false,
    "hasDatabaseSchema": false,
    "isMonorepo": false
  },
  "recommendations": {
    "diagrams": [],
    "priority": "medium"
  },
  "analysis": {
    "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
    "depth": "$ANALYSIS_DEPTH",
    "files_analyzed": 0,
    "directories_scanned": 0
  }
}
EOF

# Function to detect languages
detect_languages() {
    local languages=()
    
    # Java
    if find "$INPUT_PATH" -name "*.java" -type f | head -1 | grep -q .; then
        languages+=("java")
    fi
    
    # C#
    if find "$INPUT_PATH" -name "*.cs" -type f | head -1 | grep -q .; then
        languages+=("csharp")
    fi
    
    # Python
    if find "$INPUT_PATH" -name "*.py" -type f | head -1 | grep -q .; then
        languages+=("python")
    fi
    
    # JavaScript/TypeScript
    if find "$INPUT_PATH" -name "*.js" -o -name "*.ts" -o -name "*.jsx" -o -name "*.tsx" -type f | head -1 | grep -q .; then
        languages+=("javascript")
    fi
    
    # Go
    if find "$INPUT_PATH" -name "*.go" -type f | head -1 | grep -q .; then
        languages+=("go")
    fi
    
    # Rust
    if find "$INPUT_PATH" -name "*.rs" -type f | head -1 | grep -q .; then
        languages+=("rust")
    fi
    
    printf '%s\n' "${languages[@]}" | jq -R . | jq -s .
}

# Function to detect frameworks
detect_frameworks() {
    local frameworks=()
    
    # Spring Boot
    if find "$INPUT_PATH" -name "pom.xml" -exec grep -l "spring-boot" {} \; | head -1 | grep -q .; then
        frameworks+=("spring-boot")
    fi
    
    # .NET Core
    if find "$INPUT_PATH" -name "*.csproj" -exec grep -l "Microsoft.AspNetCore" {} \; | head -1 | grep -q .; then
        frameworks+=("aspnet-core")
    fi
    
    # Django
    if find "$INPUT_PATH" -name "manage.py" -type f | head -1 | grep -q .; then
        frameworks+=("django")
    fi
    
    # Flask
    if find "$INPUT_PATH" -name "*.py" -exec grep -l "from flask import" {} \; | head -1 | grep -q .; then
        frameworks+=("flask")
    fi
    
    # React
    if find "$INPUT_PATH" -name "package.json" -exec grep -l "react" {} \; | head -1 | grep -q .; then
        frameworks+=("react")
    fi
    
    # Express
    if find "$INPUT_PATH" -name "package.json" -exec grep -l "express" {} \; | head -1 | grep -q .; then
        frameworks+=("express")
    fi
    
    # Angular
    if find "$INPUT_PATH" -name "angular.json" -type f | head -1 | grep -q .; then
        frameworks+=("angular")
    fi
    
    printf '%s\n' "${frameworks[@]}" | jq -R . | jq -s .
}

# Function to detect infrastructure
detect_infrastructure() {
    local has_infra=false
    
    # Terraform
    if find "$INPUT_PATH" -name "*.tf" -type f | head -1 | grep -q .; then
        has_infra=true
    fi
    
    # CloudFormation
    if find "$INPUT_PATH" -name "*.yaml" -o -name "*.yml" -exec grep -l "AWSTemplateFormatVersion\|Resources:" {} \; | head -1 | grep -q .; then
        has_infra=true
    fi
    
    # ARM Templates
    if find "$INPUT_PATH" -name "*.json" -exec grep -l "\$schema.*deploymentTemplate" {} \; | head -1 | grep -q .; then
        has_infra=true
    fi
    
    # Bicep
    if find "$INPUT_PATH" -name "*.bicep" -type f | head -1 | grep -q .; then
        has_infra=true
    fi
    
    # Kubernetes
    if find "$INPUT_PATH" -name "*.yaml" -o -name "*.yml" -exec grep -l "apiVersion:\|kind:" {} \; | head -1 | grep -q .; then
        has_infra=true
    fi
    
    # Docker
    if find "$INPUT_PATH" -name "Dockerfile" -o -name "docker-compose.yml" -o -name "docker-compose.yaml" -type f | head -1 | grep -q .; then
        has_infra=true
    fi
    
    echo "$has_infra"
}

# Function to detect database schemas
detect_database_schema() {
    local has_db=false
    
    # SQL files
    if find "$INPUT_PATH" -name "*.sql" -type f | head -1 | grep -q .; then
        has_db=true
    fi
    
    # Migration files
    if find "$INPUT_PATH" -path "*/migrations/*" -name "*.py" -o -path "*/migrations/*" -name "*.sql" -type f | head -1 | grep -q .; then
        has_db=true
    fi
    
    # Entity Framework migrations
    if find "$INPUT_PATH" -path "*/Migrations/*" -name "*.cs" -type f | head -1 | grep -q .; then
        has_db=true
    fi
    
    # Prisma schema
    if find "$INPUT_PATH" -name "schema.prisma" -type f | head -1 | grep -q .; then
        has_db=true
    fi
    
    # Mongoose models
    if find "$INPUT_PATH" -name "*.js" -o -name "*.ts" -exec grep -l "mongoose\|Schema" {} \; | head -1 | grep -q .; then
        has_db=true
    fi
    
    echo "$has_db"
}

# Function to detect monorepo
detect_monorepo() {
    local is_monorepo=false
    
    # Multiple package.json files
    local package_count=$(find "$INPUT_PATH" -name "package.json" -type f | wc -l)
    if [ "$package_count" -gt 1 ]; then
        is_monorepo=true
    fi
    
    # Workspace configuration
    if find "$INPUT_PATH" -name "lerna.json" -o -name "nx.json" -o -name "rush.json" -type f | head -1 | grep -q .; then
        is_monorepo=true
    fi
    
    # Multiple service directories
    if [ -d "$INPUT_PATH/services" ] || [ -d "$INPUT_PATH/apps" ] || [ -d "$INPUT_PATH/packages" ]; then
        local service_dirs=$(find "$INPUT_PATH" -maxdepth 2 -type d \( -name "services" -o -name "apps" -o -name "packages" \) | wc -l)
        if [ "$service_dirs" -gt 0 ]; then
            is_monorepo=true
        fi
    fi
    
    echo "$is_monorepo"
}

# Function to determine repository type
determine_repo_type() {
    local languages="$1"
    local has_infra="$2"
    local has_app="$3"
    local is_monorepo="$4"
    
    if [ "$is_monorepo" = "true" ]; then
        echo "monorepo"
    elif [ "$has_infra" = "true" ] && [ "$has_app" = "true" ]; then
        echo "full-stack"
    elif [ "$has_infra" = "true" ]; then
        echo "infrastructure"
    elif [ "$has_app" = "true" ]; then
        echo "application"
    else
        echo "documentation"
    fi
}

# Function to recommend diagrams
recommend_diagrams() {
    local repo_type="$1"
    local has_infra="$2"
    local has_app="$3"
    local has_db="$4"
    local diagrams=()
    
    # Always recommend C4 context diagram
    diagrams+=("c4-context")
    
    if [ "$has_app" = "true" ]; then
        diagrams+=("uml-class")
        diagrams+=("dependency-map")
    fi
    
    if [ "$has_db" = "true" ]; then
        diagrams+=("erd")
    fi
    
    if [ "$has_infra" = "true" ]; then
        diagrams+=("infrastructure")
    fi
    
    if [ "$repo_type" = "monorepo" ]; then
        diagrams+=("component-overview")
        diagrams+=("service-map")
    fi
    
    printf '%s\n' "${diagrams[@]}" | jq -R . | jq -s .
}

# Perform analysis
echo "🔍 Detecting languages..."
languages=$(detect_languages)
echo "Languages found: $languages"

echo "🔍 Detecting frameworks..."
frameworks=$(detect_frameworks)
echo "Frameworks found: $frameworks"

echo "🔍 Detecting infrastructure..."
has_infrastructure=$(detect_infrastructure)
echo "Has infrastructure: $has_infrastructure"

echo "🔍 Detecting database schema..."
has_database_schema=$(detect_database_schema)
echo "Has database schema: $has_database_schema"

echo "🔍 Detecting monorepo structure..."
is_monorepo=$(detect_monorepo)
echo "Is monorepo: $is_monorepo"

# Determine if has application code
has_application_code="false"
if echo "$languages" | jq -r '.[]' | grep -q .; then
    has_application_code="true"
fi

# Determine repository type
repo_type=$(determine_repo_type "$languages" "$has_infrastructure" "$has_application_code" "$is_monorepo")
echo "Repository type: $repo_type"

# Get diagram recommendations
recommended_diagrams=$(recommend_diagrams "$repo_type" "$has_infrastructure" "$has_application_code" "$has_database_schema")
echo "Recommended diagrams: $recommended_diagrams"

# Count analyzed files and directories
files_analyzed=$(find "$INPUT_PATH" -type f | wc -l | tr -d ' ')
directories_scanned=$(find "$INPUT_PATH" -type d | wc -l | tr -d ' ')

# Update analysis results
jq --arg type "$repo_type" \
   --argjson languages "$languages" \
   --argjson frameworks "$frameworks" \
   --arg has_infra "$has_infrastructure" \
   --arg has_app "$has_application_code" \
   --arg has_db "$has_database_schema" \
   --arg is_mono "$is_monorepo" \
   --argjson diagrams "$recommended_diagrams" \
   --arg files "$files_analyzed" \
   --arg dirs "$directories_scanned" \
   '.repository.type = $type |
    .repository.languages = $languages |
    .repository.frameworks = $frameworks |
    .repository.hasInfrastructure = ($has_infra == "true") |
    .repository.hasApplicationCode = ($has_app == "true") |
    .repository.hasDatabaseSchema = ($has_db == "true") |
    .repository.isMonorepo = ($is_mono == "true") |
    .recommendations.diagrams = $diagrams |
    .analysis.files_analyzed = ($files | tonumber) |
    .analysis.directories_scanned = ($dirs | tonumber)' \
   "$OUTPUT_PATH/analysis.json" > "$OUTPUT_PATH/analysis.tmp.json"

mv "$OUTPUT_PATH/analysis.tmp.json" "$OUTPUT_PATH/analysis.json"

# Set GitHub Action outputs
if [ -n "$GITHUB_OUTPUT" ]; then
    echo "repo-type=$repo_type" >> "$GITHUB_OUTPUT"
    echo "has-infrastructure=$has_infrastructure" >> "$GITHUB_OUTPUT"
    echo "has-application-code=$has_application_code" >> "$GITHUB_OUTPUT"
    echo "has-database-schema=$has_database_schema" >> "$GITHUB_OUTPUT"
    echo "languages=$(echo "$languages" | jq -r 'join(",")')" >> "$GITHUB_OUTPUT"
    echo "frameworks=$(echo "$frameworks" | jq -r 'join(",")')" >> "$GITHUB_OUTPUT"
fi

# Create shell-style results file for compatibility with other scripts
cat > "$OUTPUT_PATH/.analysis-results" << EOF
REPO_TYPE=$repo_type
LANGUAGES=$(echo "$languages" | jq -r 'join(",")')
FRAMEWORKS=$(echo "$frameworks" | jq -r 'join(",")')
HAS_INFRASTRUCTURE=$has_infrastructure
HAS_APPLICATION_CODE=$has_application_code
HAS_DATABASE_SCHEMA=$has_database_schema
IS_MONOREPO=$is_monorepo
RECOMMENDED_DIAGRAMS=$(echo "$recommended_diagrams" | jq -r 'join(",")')
FILES_ANALYZED=$files_analyzed
DIRECTORIES_SCANNED=$directories_scanned
EOF

echo "✅ Repository analysis complete!"
echo "📄 Results saved to: $OUTPUT_PATH/analysis.json"

# Display summary
echo ""
echo "📊 Analysis Summary:"
echo "==================="
echo "Repository Type: $repo_type"
echo "Languages: $(echo "$languages" | jq -r 'join(", ")')"
echo "Frameworks: $(echo "$frameworks" | jq -r 'join(", ")')"
echo "Has Infrastructure: $has_infrastructure"
echo "Has Application Code: $has_application_code"
echo "Has Database Schema: $has_database_schema"
echo "Is Monorepo: $is_monorepo"
echo "Files Analyzed: $files_analyzed"
echo "Directories Scanned: $directories_scanned"
echo ""
echo "🎯 Recommended Diagrams:"
echo "$recommended_diagrams" | jq -r '.[]' | sed 's/^/  - /'
