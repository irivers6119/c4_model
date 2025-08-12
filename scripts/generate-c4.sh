#!/bin/bash

# C4 Diagram Generator Script
# Generates C4 Context and Container diagrams based on repository analysis

set -e

INPUT_PATH=${INPUT_INPUT_PATH:-"/workspace"}
OUTPUT_PATH=${INPUT_OUTPUT_DIR:-"/workspace/docs/diagrams/c4"}
CHART_FORMAT=${INPUT_CHART_FORMAT:-"both"}
REPO_TYPE=${INPUT_REPO_TYPE:-"application"}
LANGUAGES=${INPUT_LANGUAGES:-""}
INCLUDE_EXTERNAL=${INPUT_INCLUDE_EXTERNAL_DEPENDENCIES:-"true"}

echo "🏗️ Generating C4 diagrams..."
echo "Input path: $INPUT_PATH"
echo "Output path: $OUTPUT_PATH"
echo "Chart format: $CHART_FORMAT"
echo "Repository type: $REPO_TYPE"
echo "Languages: $LANGUAGES"

# Create output directory
mkdir -p "$OUTPUT_PATH"

# Function to extract system name from repository
extract_system_name() {
    local repo_name=$(basename "$INPUT_PATH")
    # Convert to title case and remove common suffixes
    echo "$repo_name" | sed 's/-/ /g' | sed 's/_/ /g' | sed 's/api//gi' | sed 's/service//gi' | sed 's/app//gi' | awk '{for(i=1;i<=NF;i++) $i=toupper(substr($i,1,1)) tolower(substr($i,2))}1'
}

# Function to detect external dependencies
detect_external_dependencies() {
    local deps=()
    
    # Database dependencies
    if find "$INPUT_PATH" -name "*.properties" -o -name "*.yml" -o -name "*.yaml" -exec grep -l "database\|datasource\|mongodb\|redis" {} \; | head -1 | grep -q .; then
        deps+=("Database")
    fi
    
    # Authentication services
    if find "$INPUT_PATH" -name "*.java" -o -name "*.cs" -o -name "*.py" -o -name "*.js" -o -name "*.ts" -exec grep -l "auth\|oauth\|jwt\|keycloak\|auth0" {} \; | head -1 | grep -q .; then
        deps+=("Authentication Service")
    fi
    
    # Email services
    if find "$INPUT_PATH" -name "*.java" -o -name "*.cs" -o -name "*.py" -o -name "*.js" -o -name "*.ts" -exec grep -l "mail\|smtp\|sendgrid\|ses" {} \; | head -1 | grep -q .; then
        deps+=("Email Service")
    fi
    
    # Payment services
    if find "$INPUT_PATH" -name "*.java" -o -name "*.cs" -o -name "*.py" -o -name "*.js" -o -name "*.ts" -exec grep -l "stripe\|paypal\|payment" {} \; | head -1 | grep -q .; then
        deps+=("Payment Service")
    fi
    
    # Cloud services
    if find "$INPUT_PATH" -name "*.java" -o -name "*.cs" -o -name "*.py" -o -name "*.js" -o -name "*.ts" -exec grep -l "aws\|azure\|gcp" {} \; | head -1 | grep -q .; then
        deps+=("Cloud Services")
    fi
    
    printf '%s\n' "${deps[@]}"
}

# Function to detect internal components
detect_internal_components() {
    local components=()
    
    # Web API/Controllers
    if find "$INPUT_PATH" -name "*.java" -exec grep -l "@RestController\|@Controller" {} \; | head -1 | grep -q .; then
        components+=("Web API:REST API endpoints:Java Spring")
    elif find "$INPUT_PATH" -name "*.cs" -exec grep -l "\[ApiController\]\|\[Controller\]" {} \; | head -1 | grep -q .; then
        components+=("Web API:REST API endpoints:C# ASP.NET")
    elif find "$INPUT_PATH" -name "*.py" -exec grep -l "from flask\|from django" {} \; | head -1 | grep -q .; then
        components+=("Web API:REST API endpoints:Python")
    elif find "$INPUT_PATH" -name "*.js" -o -name "*.ts" -exec grep -l "express\|fastify\|koa" {} \; | head -1 | grep -q .; then
        components+=("Web API:REST API endpoints:Node.js")
    fi
    
    # Database layer
    if find "$INPUT_PATH" -name "*.java" -exec grep -l "@Repository\|@Entity" {} \; | head -1 | grep -q .; then
        components+=("Database Layer:Data persistence:JPA/Hibernate")
    elif find "$INPUT_PATH" -name "*.cs" -exec grep -l "DbContext\|Entity" {} \; | head -1 | grep -q .; then
        components+=("Database Layer:Data persistence:Entity Framework")
    elif find "$INPUT_PATH" -name "*.py" -exec grep -l "models.py\|Model" {} \; | head -1 | grep -q .; then
        components+=("Database Layer:Data persistence:ORM")
    fi
    
    # Business logic
    if find "$INPUT_PATH" -name "*.java" -exec grep -l "@Service" {} \; | head -1 | grep -q .; then
        components+=("Business Logic:Core business rules:Spring Services")
    elif find "$INPUT_PATH" -path "*/services/*" -name "*.cs" -type f | head -1 | grep -q .; then
        components+=("Business Logic:Core business rules:.NET Services")
    elif find "$INPUT_PATH" -path "*/services/*" -name "*.py" -type f | head -1 | grep -q .; then
        components+=("Business Logic:Core business rules:Python Services")
    elif find "$INPUT_PATH" -path "*/services/*" -name "*.js" -o -path "*/services/*" -name "*.ts" -type f | head -1 | grep -q .; then
        components+=("Business Logic:Core business rules:Node.js Services")
    fi
    
    # Frontend
    if find "$INPUT_PATH" -name "*.jsx" -o -name "*.tsx" -type f | head -1 | grep -q .; then
        components+=("Web Frontend:User interface:React")
    elif find "$INPUT_PATH" -name "angular.json" -type f | head -1 | grep -q .; then
        components+=("Web Frontend:User interface:Angular")
    elif find "$INPUT_PATH" -name "*.vue" -type f | head -1 | grep -q .; then
        components+=("Web Frontend:User interface:Vue.js")
    fi
    
    printf '%s\n' "${components[@]}"
}

# Generate C4 Context Diagram
generate_context_diagram() {
    local system_name="$1"
    local external_deps="$2"
    
    cat > "$OUTPUT_PATH/01-context.puml" << EOF
@startuml C4_Context
!include https://raw.githubusercontent.com/plantuml-stdlib/C4-PlantUML/master/C4_Context.puml

title System Context diagram for $system_name

Person(user, "User", "A user of the system")
System(system, "$system_name", "$(get_system_description)")

EOF

    # Add external dependencies
    if [ "$INCLUDE_EXTERNAL" = "true" ] && [ -n "$external_deps" ]; then
        echo "$external_deps" | while IFS= read -r dep; do
            if [ -n "$dep" ]; then
                local dep_id=$(echo "$dep" | tr ' ' '_' | tr '[:upper:]' '[:lower:]')
                cat >> "$OUTPUT_PATH/01-context.puml" << EOF
System_Ext(${dep_id}, "$dep", "External service")
EOF
            fi
        done
    fi

    cat >> "$OUTPUT_PATH/01-context.puml" << EOF

Rel(user, system, "Uses")
EOF

    # Add relationships to external dependencies
    if [ "$INCLUDE_EXTERNAL" = "true" ] && [ -n "$external_deps" ]; then
        echo "$external_deps" | while IFS= read -r dep; do
            if [ -n "$dep" ]; then
                local dep_id=$(echo "$dep" | tr ' ' '_' | tr '[:upper:]' '[:lower:]')
                echo "Rel(system, ${dep_id}, \"Uses\")" >> "$OUTPUT_PATH/01-context.puml"
            fi
        done
    fi

    echo "@enduml" >> "$OUTPUT_PATH/01-context.puml"
}

# Generate C4 Container Diagram
generate_container_diagram() {
    local system_name="$1"
    local components="$2"
    
    cat > "$OUTPUT_PATH/02-container.puml" << EOF
!include https://raw.githubusercontent.com/plantuml-stdlib/C4-PlantUML/master/C4_Container.puml

title Container diagram for $system_name

Person(user, "User", "A user of the system")

System_Boundary(system, "$system_name") {
EOF

    # Add components
    if [ -n "$components" ]; then
        echo "$components" | while IFS=':' read -r name desc tech; do
            if [ -n "$name" ]; then
                local container_id=$(echo "$name" | tr ' ' '_' | tr '[:upper:]' '[:lower:]')
                cat >> "$OUTPUT_PATH/02-container.puml" << EOF
    Container(${container_id}, "$name", "$tech", "$desc")
EOF
            fi
        done
    fi

    cat >> "$OUTPUT_PATH/02-container.puml" << EOF
}

Rel(user, web_api, "Uses", "HTTPS")
EOF

    # Add internal relationships based on common patterns
    if echo "$components" | grep -q "Web API"; then
        if echo "$components" | grep -q "Business Logic"; then
            echo "Rel(web_api, business_logic, \"Uses\")" >> "$OUTPUT_PATH/02-container.puml"
        fi
        if echo "$components" | grep -q "Database Layer"; then
            echo "Rel(business_logic, database_layer, \"Uses\")" >> "$OUTPUT_PATH/02-container.puml"
        fi
    fi

    echo "@enduml" >> "$OUTPUT_PATH/02-container.puml"
}

# Function to get system description based on detected patterns
get_system_description() {
    case "$REPO_TYPE" in
        "application")
            echo "Core application providing business functionality"
            ;;
        "infrastructure")
            echo "Infrastructure components and deployment configurations"
            ;;
        "monorepo")
            echo "Multi-service platform with integrated components"
            ;;
        "full-stack")
            echo "Complete application stack with frontend, backend, and infrastructure"
            ;;
        *)
            echo "Software system"
            ;;
    esac
}

# Main execution
system_name=$(extract_system_name)
echo "📝 System name: $system_name"

echo "🔍 Detecting external dependencies..."
external_deps=$(detect_external_dependencies)
echo "External dependencies:"
echo "$external_deps" | sed 's/^/  - /'

echo "🔍 Detecting internal components..."
internal_components=$(detect_internal_components)
echo "Internal components:"
echo "$internal_components" | sed 's/^/  - /'

echo "📊 Generating C4 Context diagram..."
generate_context_diagram "$system_name" "$external_deps"

echo "📊 Generating C4 Container diagram..."
generate_container_diagram "$system_name" "$internal_components"

# Generate component diagram for monorepos
if [ "$REPO_TYPE" = "monorepo" ]; then
    echo "📊 Generating C4 Component diagram for monorepo..."
    cat > "$OUTPUT_PATH/03-component.puml" << EOF
@startuml C4_Component
!include https://raw.githubusercontent.com/plantuml-stdlib/C4-PlantUML/master/C4_Component.puml

title Component diagram for $system_name

Person(user, "User", "System user")

System_Boundary(system, "$system_name") {
    Container_Boundary(api_container, "API Gateway") {
        Component(gateway, "API Gateway", "Kong/Nginx", "Routes requests to services")
    }
    
    Container_Boundary(services, "Microservices") {
EOF

    # Detect microservices in common directories
    if [ -d "$INPUT_PATH/services" ]; then
        find "$INPUT_PATH/services" -maxdepth 1 -type d | tail -n +2 | while read -r service_dir; do
            local service_name=$(basename "$service_dir")
            local service_id=$(echo "$service_name" | tr '-' '_' | tr '[:upper:]' '[:lower:]')
            echo "        Component(${service_id}, \"${service_name^} Service\", \"Microservice\", \"Handles ${service_name} operations\")" >> "$OUTPUT_PATH/03-component.puml"
        done
    fi

    cat >> "$OUTPUT_PATH/03-component.puml" << EOF
    }
}

Rel(user, gateway, "Uses", "HTTPS")
@enduml
EOF
fi

# Create index file
cat > "$OUTPUT_PATH/index.md" << EOF
# C4 Architecture Diagrams

## System: $system_name

Generated on: $(date -u)

### Available Diagrams

1. **[Context Diagram](01-context.puml)** - Shows the system in its environment
2. **[Container Diagram](02-container.puml)** - Shows the high-level containers within the system
EOF

if [ "$REPO_TYPE" = "monorepo" ]; then
    echo "3. **[Component Diagram](03-component.puml)** - Shows the components within containers" >> "$OUTPUT_PATH/index.md"
fi

cat >> "$OUTPUT_PATH/index.md" << EOF

### System Information

- **Type**: $REPO_TYPE
- **Languages**: $LANGUAGES
- **External Dependencies**: $(echo "$external_deps" | wc -l) detected
- **Internal Components**: $(echo "$internal_components" | wc -l) detected

### External Dependencies

EOF

if [ -n "$external_deps" ]; then
    echo "$external_deps" | while IFS= read -r dep; do
        if [ -n "$dep" ]; then
            echo "- $dep" >> "$OUTPUT_PATH/index.md"
        fi
    done
else
    echo "- None detected" >> "$OUTPUT_PATH/index.md"
fi

echo "" >> "$OUTPUT_PATH/index.md"
echo "### Internal Components" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"

if [ -n "$internal_components" ]; then
    echo "$internal_components" | while IFS=':' read -r name desc tech; do
        if [ -n "$name" ]; then
            echo "- **$name** ($tech): $desc" >> "$OUTPUT_PATH/index.md"
        fi
    done
else
    echo "- None detected" >> "$OUTPUT_PATH/index.md"
fi

echo "✅ C4 diagrams generated successfully!"
echo "📁 Output directory: $OUTPUT_PATH"
echo "📄 Files created:"
ls -la "$OUTPUT_PATH/"
