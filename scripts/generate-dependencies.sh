#!/bin/bash

# Dependency Mapper Script
# Generates dependency diagrams based on repository analysis

set -e

INPUT_PATH=${INPUT_INPUT_PATH:-"/workspace"}
OUTPUT_PATH=${INPUT_OUTPUT_DIR:-"/workspace/docs/diagrams/dependencies"}
INCLUDE_EXTERNAL=${INPUT_INCLUDE_EXTERNAL:-"true"}
GROUP_BY=${INPUT_GROUP_BY:-"module"}
MAX_DEPTH=${INPUT_MAX_DEPTH:-"5"}

echo "🏗️ Generating dependency diagrams..."
echo "Input path: $INPUT_PATH"
echo "Output path: $OUTPUT_PATH"
echo "Include external: $INCLUDE_EXTERNAL"
echo "Group by: $GROUP_BY"
echo "Max depth: $MAX_DEPTH"

# Create output directory
mkdir -p "$OUTPUT_PATH"

# Function to analyze NPM dependencies
analyze_npm_dependencies() {
    local package_files=()
    local dependencies=()
    
    echo "🔍 Analyzing NPM dependencies..."
    
    while IFS= read -r -d '' file; do
        package_files+=("$file")
    done < <(find "$INPUT_PATH" -name "package.json" -type f -print0)
    
    for file in "${package_files[@]}"; do
        if [ -f "$file" ]; then
            local package_name=$(jq -r '.name // "unknown"' "$file" 2>/dev/null || echo "unknown")
            local package_dir=$(dirname "$file" | sed "s|$INPUT_PATH/||")
            
            # Extract dependencies
            local deps=$(jq -r '.dependencies // {} | keys[]' "$file" 2>/dev/null || echo "")
            local dev_deps=$(jq -r '.devDependencies // {} | keys[]' "$file" 2>/dev/null || echo "")
            
            # Internal dependencies (workspace packages)
            while IFS= read -r dep; do
                if [ -n "$dep" ]; then
                    # Check if it's an internal dependency
                    if find "$INPUT_PATH" -name "package.json" -exec grep -l "\"name\".*\"$dep\"" {} \; | head -1 | grep -q .; then
                        dependencies+=("$package_name|$dep|internal|production")
                    elif [ "$INCLUDE_EXTERNAL" = "true" ]; then
                        dependencies+=("$package_name|$dep|external|production")
                    fi
                fi
            done <<< "$deps"
            
            # Development dependencies
            while IFS= read -r dep; do
                if [ -n "$dep" ] && [ "$INCLUDE_EXTERNAL" = "true" ]; then
                    dependencies+=("$package_name|$dep|external|development")
                fi
            done <<< "$dev_deps"
        fi
    done
    
    printf '%s\n' "${dependencies[@]}"
}

# Function to analyze Maven dependencies
analyze_maven_dependencies() {
    local pom_files=()
    local dependencies=()
    
    echo "🔍 Analyzing Maven dependencies..."
    
    while IFS= read -r -d '' file; do
        pom_files+=("$file")
    done < <(find "$INPUT_PATH" -name "pom.xml" -type f -print0)
    
    for file in "${pom_files[@]}"; do
        if [ -f "$file" ]; then
            # Extract artifact ID as project name
            local artifact_id=$(grep -E "<artifactId>" "$file" | head -1 | sed -E 's/.*<artifactId>([^<]+)<\/artifactId>.*/\1/')
            
            # Extract dependencies from pom.xml
            local deps=$(sed -n '/<dependencies>/,/<\/dependencies>/p' "$file" | grep -E "<artifactId>" | sed -E 's/.*<artifactId>([^<]+)<\/artifactId>.*/\1/')
            
            while IFS= read -r dep; do
                if [ -n "$dep" ] && [ "$dep" != "$artifact_id" ]; then
                    # Check if it's an internal dependency (same groupId)
                    local group_id=$(grep -E "<groupId>" "$file" | head -1 | sed -E 's/.*<groupId>([^<]+)<\/groupId>.*/\1/')
                    
                    if find "$INPUT_PATH" -name "pom.xml" -exec grep -l "<artifactId>$dep</artifactId>" {} \; | head -1 | grep -q .; then
                        dependencies+=("$artifact_id|$dep|internal|compile")
                    elif [ "$INCLUDE_EXTERNAL" = "true" ]; then
                        dependencies+=("$artifact_id|$dep|external|compile")
                    fi
                fi
            done <<< "$deps"
        fi
    done
    
    printf '%s\n' "${dependencies[@]}"
}

# Function to analyze Python dependencies
analyze_python_dependencies() {
    local req_files=()
    local dependencies=()
    
    echo "🔍 Analyzing Python dependencies..."
    
    # Check requirements.txt files
    while IFS= read -r -d '' file; do
        req_files+=("$file")
    done < <(find "$INPUT_PATH" -name "requirements*.txt" -type f -print0)
    
    # Also check setup.py and pyproject.toml
    while IFS= read -r -d '' file; do
        req_files+=("$file")
    done < <(find "$INPUT_PATH" -name "setup.py" -o -name "pyproject.toml" -type f -print0)
    
    for file in "${req_files[@]}"; do
        if [ -f "$file" ]; then
            local project_name=$(basename "$(dirname "$file")")
            
            if [[ "$file" == *"requirements"* ]]; then
                # Parse requirements.txt format
                local deps=$(grep -v "^#" "$file" | grep -v "^$" | sed 's/[>=<].*//' | sed 's/\[.*\]//')
                
                while IFS= read -r dep; do
                    if [ -n "$dep" ] && [ "$INCLUDE_EXTERNAL" = "true" ]; then
                        dependencies+=("$project_name|$dep|external|runtime")
                    fi
                done <<< "$deps"
                
            elif [[ "$file" == *"setup.py"* ]]; then
                # Parse setup.py install_requires
                local deps=$(grep -A 20 "install_requires" "$file" | grep -E "^\s*['\"]" | sed -E "s/.*['\"]([^'\">=<]+).*/\1/")
                
                while IFS= read -r dep; do
                    if [ -n "$dep" ] && [ "$INCLUDE_EXTERNAL" = "true" ]; then
                        dependencies+=("$project_name|$dep|external|runtime")
                    fi
                done <<< "$deps"
            fi
        fi
    done
    
    # Analyze Python imports for internal dependencies
    local py_files=()
    while IFS= read -r -d '' file; do
        py_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.py" -type f -print0)
    
    for file in "${py_files[@]}"; do
        if [ -f "$file" ]; then
            local module_name=$(dirname "$file" | sed "s|$INPUT_PATH/||" | tr '/' '.')
            
            # Extract local imports
            local imports=$(grep -E "^from\s+\." "$file" | sed -E 's/from\s+\.([^\s]+).*/\1/' | head -10)
            
            while IFS= read -r import; do
                if [ -n "$import" ]; then
                    dependencies+=("$module_name|$import|internal|import")
                fi
            done <<< "$imports"
        fi
    done
    
    printf '%s\n' "${dependencies[@]}"
}

# Function to analyze C# dependencies
analyze_csharp_dependencies() {
    local csproj_files=()
    local dependencies=()
    
    echo "🔍 Analyzing C# dependencies..."
    
    while IFS= read -r -d '' file; do
        csproj_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.csproj" -type f -print0)
    
    for file in "${csproj_files[@]}"; do
        if [ -f "$file" ]; then
            local project_name=$(basename "$file" .csproj)
            
            # Extract PackageReference dependencies
            local package_refs=$(grep -E "<PackageReference" "$file" | sed -E 's/.*Include="([^"]+)".*/\1/')
            
            while IFS= read -r dep; do
                if [ -n "$dep" ] && [ "$INCLUDE_EXTERNAL" = "true" ]; then
                    dependencies+=("$project_name|$dep|external|package")
                fi
            done <<< "$package_refs"
            
            # Extract ProjectReference dependencies
            local project_refs=$(grep -E "<ProjectReference" "$file" | sed -E 's/.*Include="[^\/]*\/([^\/]+)\.csproj".*/\1/')
            
            while IFS= read -r dep; do
                if [ -n "$dep" ]; then
                    dependencies+=("$project_name|$dep|internal|project")
                fi
            done <<< "$project_refs"
        fi
    done
    
    printf '%s\n' "${dependencies[@]}"
}

# Function to analyze Go dependencies
analyze_go_dependencies() {
    local go_mod_files=()
    local dependencies=()
    
    echo "🔍 Analyzing Go dependencies..."
    
    while IFS= read -r -d '' file; do
        go_mod_files+=("$file")
    done < <(find "$INPUT_PATH" -name "go.mod" -type f -print0)
    
    for file in "${go_mod_files[@]}"; do
        if [ -f "$file" ]; then
            local module_name=$(grep -E "^module\s+" "$file" | sed -E 's/module\s+(.+)/\1/')
            
            # Extract require dependencies
            local deps=$(sed -n '/^require (/,/^)/p' "$file" | grep -E "^\s+[a-zA-Z]" | sed -E 's/^\s+([^\s]+).*/\1/')
            
            while IFS= read -r dep; do
                if [ -n "$dep" ] && [ "$INCLUDE_EXTERNAL" = "true" ]; then
                    dependencies+=("$module_name|$dep|external|module")
                fi
            done <<< "$deps"
        fi
    done
    
    printf '%s\n' "${dependencies[@]}"
}

# Function to generate dependency diagram
generate_dependency_diagram() {
    local dep_data="$1"
    local diagram_type="$2"
    
    cat > "$OUTPUT_PATH/dependency-${diagram_type}.puml" << EOF
@startuml Dependency_$(echo "$diagram_type" | sed 's/^./\U&/')
!theme plain

skinparam package {
    BackgroundColor #E6F3FF
    BorderColor #4A90E2
}

skinparam component {
    BackgroundColor #FFF2E6
    BorderColor #FF8C00
}

title $(echo "$diagram_type" | sed 's/^./\U&/') Dependencies

EOF

    # Group dependencies by type or module
    local internal_deps=$(echo "$dep_data" | grep "|internal|")
    local external_deps=$(echo "$dep_data" | grep "|external|")
    
    # Generate internal dependencies
    if [ -n "$internal_deps" ]; then
        echo "package \"Internal Modules\" {" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
        
        echo "$internal_deps" | cut -d'|' -f1,2 | sort -u | while IFS='|' read -r source target; do
            if [ -n "$source" ] && [ -n "$target" ]; then
                echo "  component [$source]" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
                echo "  component [$target]" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
            fi
        done
        
        echo "}" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
        echo "" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
    fi
    
    # Generate external dependencies if enabled
    if [ "$INCLUDE_EXTERNAL" = "true" ] && [ -n "$external_deps" ]; then
        echo "package \"External Dependencies\" {" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
        
        echo "$external_deps" | cut -d'|' -f2 | sort -u | head -15 | while read -r dep; do
            if [ -n "$dep" ]; then
                echo "  component [$dep] <<external>>" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
            fi
        done
        
        echo "}" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
        echo "" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
    fi
    
    # Generate relationships
    echo "$dep_data" | while IFS='|' read -r source target type scope; do
        if [ -n "$source" ] && [ -n "$target" ]; then
            case "$type" in
                "internal")
                    echo "[$source] --> [$target] : uses" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
                    ;;
                "external")
                    if [ "$INCLUDE_EXTERNAL" = "true" ]; then
                        echo "[$source] --> [$target] : depends" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
                    fi
                    ;;
            esac
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
    echo "@enduml" >> "$OUTPUT_PATH/dependency-${diagram_type}.puml"
}

# Function to generate service map for microservices
generate_service_map() {
    local all_deps="$1"
    
    echo "📊 Generating service map..."
    
    cat > "$OUTPUT_PATH/service-map.puml" << EOF
@startuml Service_Map
!theme plain

skinparam cloud {
    BackgroundColor #E6F7FF
    BorderColor #1890FF
}

title Microservices Dependency Map

EOF

    # Identify services (directories with their own package.json or build files)
    local services=()
    
    if [ -d "$INPUT_PATH/services" ]; then
        while IFS= read -r -d '' service_dir; do
            services+=($(basename "$service_dir"))
        done < <(find "$INPUT_PATH/services" -maxdepth 1 -type d -print0)
    fi
    
    # Look for common microservice patterns
    while IFS= read -r -d '' dir; do
        local dir_name=$(basename "$dir")
        if [[ "$dir_name" =~ (api|service|app|gateway|auth|user|order|payment|notification)$ ]]; then
            services+=("$dir_name")
        fi
    done < <(find "$INPUT_PATH" -maxdepth 2 -type d -print0)
    
    # Generate service nodes
    for service in "${services[@]}"; do
        if [ -n "$service" ] && [ "$service" != "services" ]; then
            echo "cloud \"$service\" as ${service}_service" >> "$OUTPUT_PATH/service-map.puml"
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/service-map.puml"
    
    # Generate service relationships based on dependencies
    echo "$all_deps" | grep "|internal|" | while IFS='|' read -r source target type scope; do
        if [ -n "$source" ] && [ -n "$target" ]; then
            # Check if both source and target are services
            for service1 in "${services[@]}"; do
                for service2 in "${services[@]}"; do
                    if [[ "$source" == *"$service1"* ]] && [[ "$target" == *"$service2"* ]] && [ "$service1" != "$service2" ]; then
                        echo "${service1}_service --> ${service2}_service : API calls" >> "$OUTPUT_PATH/service-map.puml"
                    fi
                done
            done
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/service-map.puml"
    echo "@enduml" >> "$OUTPUT_PATH/service-map.puml"
}

# Main execution
echo "🔍 Analyzing project dependencies..."

# Collect all dependencies
all_dependencies=""

# NPM/Node.js dependencies
npm_deps=$(analyze_npm_dependencies)
if [ -n "$npm_deps" ]; then
    all_dependencies="$all_dependencies\n$npm_deps"
    generate_dependency_diagram "$npm_deps" "npm"
fi

# Maven dependencies
maven_deps=$(analyze_maven_dependencies)
if [ -n "$maven_deps" ]; then
    all_dependencies="$all_dependencies\n$maven_deps"
    generate_dependency_diagram "$maven_deps" "maven"
fi

# Python dependencies
python_deps=$(analyze_python_dependencies)
if [ -n "$python_deps" ]; then
    all_dependencies="$all_dependencies\n$python_deps"
    generate_dependency_diagram "$python_deps" "python"
fi

# C# dependencies
csharp_deps=$(analyze_csharp_dependencies)
if [ -n "$csharp_deps" ]; then
    all_dependencies="$all_dependencies\n$csharp_deps"
    generate_dependency_diagram "$csharp_deps" "csharp"
fi

# Go dependencies
go_deps=$(analyze_go_dependencies)
if [ -n "$go_deps" ]; then
    all_dependencies="$all_dependencies\n$go_deps"
    generate_dependency_diagram "$go_deps" "go"
fi

# Generate combined overview
if [ -n "$all_dependencies" ]; then
    echo "📊 Generating dependency overview..."
    
    cat > "$OUTPUT_PATH/dependency-overview.puml" << EOF
@startuml Dependency_Overview
!theme plain

title Project Dependencies Overview

note top : Showing all internal and external dependencies

EOF

    # Show top internal dependencies
    echo -e "$all_dependencies" | grep "|internal|" | cut -d'|' -f1,2 | sort | uniq -c | sort -nr | head -10 | while read -r count source_target; do
        source=$(echo "$source_target" | cut -d'|' -f1)
        target=$(echo "$source_target" | cut -d'|' -f2)
        if [ -n "$source" ] && [ -n "$target" ]; then
            echo "[$source] --> [$target] : $count references" >> "$OUTPUT_PATH/dependency-overview.puml"
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/dependency-overview.puml"
    echo "@enduml" >> "$OUTPUT_PATH/dependency-overview.puml"
    
    # Generate service map for microservices
    generate_service_map "$all_dependencies"
fi

# Create index file
cat > "$OUTPUT_PATH/index.md" << EOF
# Dependency Diagrams

Generated on: $(date -u)

## Available Dependency Maps

EOF

for puml_file in "$OUTPUT_PATH"/*.puml; do
    if [ -f "$puml_file" ]; then
        filename=$(basename "$puml_file" .puml)
        title=$(echo "$filename" | sed 's/-/ /g' | sed 's/\b\w/\U&/g')
        echo "- **[$title]($filename.puml)** - $(get_dependency_description "$filename")" >> "$OUTPUT_PATH/index.md"
    fi
done

# Function to get dependency description
get_dependency_description() {
    case "$1" in
        *"npm"*) echo "Node.js/NPM package dependencies" ;;
        *"maven"*) echo "Java Maven project dependencies" ;;
        *"python"*) echo "Python package and module dependencies" ;;
        *"csharp"*) echo "C# NuGet and project dependencies" ;;
        *"go"*) echo "Go module dependencies" ;;
        *"service-map"*) echo "Microservices communication map" ;;
        *"overview"*) echo "Combined dependency overview" ;;
        *) echo "Project dependencies" ;;
    esac
}

echo "" >> "$OUTPUT_PATH/index.md"
echo "## Configuration" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"
echo "- **Include External Dependencies**: $INCLUDE_EXTERNAL" >> "$OUTPUT_PATH/index.md"
echo "- **Group By**: $GROUP_BY" >> "$OUTPUT_PATH/index.md"
echo "- **Max Depth**: $MAX_DEPTH" >> "$OUTPUT_PATH/index.md"
echo "- **Files Generated**: $(ls -1 "$OUTPUT_PATH"/*.puml 2>/dev/null | wc -l)" >> "$OUTPUT_PATH/index.md"

echo "" >> "$OUTPUT_PATH/index.md"
echo "## Dependency Statistics" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"

if [ -n "$all_dependencies" ]; then
    local total_deps=$(echo -e "$all_dependencies" | wc -l)
    local internal_count=$(echo -e "$all_dependencies" | grep -c "|internal|" || echo "0")
    local external_count=$(echo -e "$all_dependencies" | grep -c "|external|" || echo "0")
    
    echo "- **Total Dependencies**: $total_deps" >> "$OUTPUT_PATH/index.md"
    echo "- **Internal Dependencies**: $internal_count" >> "$OUTPUT_PATH/index.md"
    echo "- **External Dependencies**: $external_count" >> "$OUTPUT_PATH/index.md"
fi

echo "✅ Dependency diagrams generated successfully!"
echo "📁 Output directory: $OUTPUT_PATH"
echo "📄 Files created:"
ls -la "$OUTPUT_PATH/"
