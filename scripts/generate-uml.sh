#!/bin/bash

# UML Diagram Generator Script
# Generates UML Class diagrams based on repository analysis

set -e

INPUT_PATH=${INPUT_INPUT_PATH:-"/workspace"}
OUTPUT_PATH=${INPUT_OUTPUT_DIR:-"/workspace/docs/diagrams/uml"}
CHART_FORMAT=${INPUT_CHART_FORMAT:-"both"}
LANGUAGES=${INPUT_LANGUAGES:-""}
INCLUDE_PRIVATE=${INPUT_INCLUDE_PRIVATE_MEMBERS:-"false"}
MAX_DEPTH=${INPUT_MAX_DEPTH:-"3"}

echo "🏗️ Generating UML diagrams..."
echo "Input path: $INPUT_PATH"
echo "Output path: $OUTPUT_PATH"
echo "Chart format: $CHART_FORMAT"
echo "Languages: $LANGUAGES"
echo "Include private members: $INCLUDE_PRIVATE"
echo "Max depth: $MAX_DEPTH"

# Create output directory
mkdir -p "$OUTPUT_PATH"

# Function to analyze Java classes
analyze_java_classes() {
    local java_files=()
    local class_info=()
    
    echo "🔍 Analyzing Java classes..."
    
    # Find all Java files
    while IFS= read -r -d '' file; do
        java_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.java" -type f -print0)
    
    for file in "${java_files[@]}"; do
        if [ -f "$file" ]; then
            local class_name=$(grep -E "^(public\s+)?(class|interface|enum)\s+\w+" "$file" | head -1 | sed -E 's/.*\b(class|interface|enum)\s+(\w+).*/\2/')
            local package_name=$(grep -E "^package\s+" "$file" | head -1 | sed -E 's/package\s+([^;]+);.*/\1/')
            local class_type=$(grep -E "^(public\s+)?(class|interface|enum)\s+\w+" "$file" | head -1 | sed -E 's/.*(class|interface|enum)\s+.*/\1/')
            
            if [ -n "$class_name" ]; then
                # Extract methods
                local methods=$(grep -E "^\s*(public|private|protected).*\w+\s*\(" "$file" | sed 's/^\s*//' | head -10)
                
                # Extract fields
                local fields=$(grep -E "^\s*(public|private|protected).*\w+\s*[;=]" "$file" | grep -v "(" | sed 's/^\s*//' | head -10)
                
                # Extract inheritance
                local extends=$(grep -E "extends\s+\w+" "$file" | sed -E 's/.*extends\s+(\w+).*/\1/' | head -1)
                local implements=$(grep -E "implements\s+[\w,\s]+" "$file" | sed -E 's/.*implements\s+([^{]+).*/\1/' | head -1)
                
                class_info+=("$package_name|$class_name|$class_type|$extends|$implements|$methods|$fields")
            fi
        fi
    done
    
    printf '%s\n' "${class_info[@]}"
}

# Function to analyze C# classes
analyze_csharp_classes() {
    local cs_files=()
    local class_info=()
    
    echo "🔍 Analyzing C# classes..."
    
    while IFS= read -r -d '' file; do
        cs_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.cs" -type f -print0)
    
    for file in "${cs_files[@]}"; do
        if [ -f "$file" ]; then
            local class_name=$(grep -E "^\s*(public\s+)?(class|interface|struct)\s+\w+" "$file" | head -1 | sed -E 's/.*\b(class|interface|struct)\s+(\w+).*/\2/')
            local namespace_name=$(grep -E "^namespace\s+" "$file" | head -1 | sed -E 's/namespace\s+([^{]+).*/\1/')
            local class_type=$(grep -E "^\s*(public\s+)?(class|interface|struct)\s+\w+" "$file" | head -1 | sed -E 's/.*(class|interface|struct)\s+.*/\1/')
            
            if [ -n "$class_name" ]; then
                # Extract methods
                local methods=$(grep -E "^\s*(public|private|protected).*\w+\s*\(" "$file" | sed 's/^\s*//' | head -10)
                
                # Extract properties/fields
                local fields=$(grep -E "^\s*(public|private|protected).*\w+\s*\{.*\}" "$file" | sed 's/^\s*//' | head -10)
                
                # Extract inheritance
                local inherits=$(grep -E ":\s*[\w,\s]+" "$file" | sed -E 's/.*:\s*([^{]+).*/\1/' | head -1)
                
                class_info+=("$namespace_name|$class_name|$class_type||$inherits|$methods|$fields")
            fi
        fi
    done
    
    printf '%s\n' "${class_info[@]}"
}

# Function to analyze Python classes
analyze_python_classes() {
    local py_files=()
    local class_info=()
    
    echo "🔍 Analyzing Python classes..."
    
    while IFS= read -r -d '' file; do
        py_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.py" -type f -print0)
    
    for file in "${py_files[@]}"; do
        if [ -f "$file" ]; then
            local classes=$(grep -E "^class\s+\w+" "$file")
            
            while IFS= read -r class_line; do
                if [ -n "$class_line" ]; then
                    local class_name=$(echo "$class_line" | sed -E 's/class\s+(\w+).*/\1/')
                    local inherits=$(echo "$class_line" | grep -E "\(" | sed -E 's/.*\(([^)]+)\).*/\1/')
                    local module_name=$(dirname "$file" | sed "s|$INPUT_PATH/||" | tr '/' '.')
                    
                    # Extract methods
                    local methods=$(grep -A 50 "$class_line" "$file" | grep -E "^\s+def\s+\w+" | head -10 | sed 's/^\s*//')
                    
                    # Extract class variables
                    local fields=$(grep -A 50 "$class_line" "$file" | grep -E "^\s+\w+\s*=" | head -10 | sed 's/^\s*//')
                    
                    class_info+=("$module_name|$class_name|class||$inherits|$methods|$fields")
                fi
            done <<< "$classes"
        fi
    done
    
    printf '%s\n' "${class_info[@]}"
}

# Function to analyze TypeScript/JavaScript classes
analyze_typescript_classes() {
    local ts_files=()
    local class_info=()
    
    echo "🔍 Analyzing TypeScript/JavaScript classes..."
    
    while IFS= read -r -d '' file; do
        ts_files+=("$file")
    done < <(find "$INPUT_PATH" \( -name "*.ts" -o -name "*.tsx" -o -name "*.js" -o -name "*.jsx" \) -type f -print0)
    
    for file in "${ts_files[@]}"; do
        if [ -f "$file" ]; then
            local classes=$(grep -E "(export\s+)?(class|interface)\s+\w+" "$file")
            
            while IFS= read -r class_line; do
                if [ -n "$class_line" ]; then
                    local class_name=$(echo "$class_line" | sed -E 's/.*(class|interface)\s+(\w+).*/\2/')
                    local class_type=$(echo "$class_line" | sed -E 's/.*(class|interface)\s+.*/\1/')
                    local extends=$(echo "$class_line" | grep -E "extends\s+\w+" | sed -E 's/.*extends\s+(\w+).*/\1/')
                    local implements=$(echo "$class_line" | grep -E "implements\s+[\w,\s]+" | sed -E 's/.*implements\s+([^{]+).*/\1/')
                    local module_name=$(dirname "$file" | sed "s|$INPUT_PATH/||" | tr '/' '.')
                    
                    # Extract methods
                    local methods=$(grep -A 50 "$class_line" "$file" | grep -E "^\s+\w+\s*\(" | head -10 | sed 's/^\s*//')
                    
                    # Extract properties
                    local fields=$(grep -A 50 "$class_line" "$file" | grep -E "^\s+(public|private|protected)?\s*\w+\s*:" | head -10 | sed 's/^\s*//')
                    
                    class_info+=("$module_name|$class_name|$class_type|$extends|$implements|$methods|$fields")
                fi
            done <<< "$classes"
        fi
    done
    
    printf '%s\n' "${class_info[@]}"
}

# Function to generate UML class diagram
generate_class_diagram() {
    local class_data="$1"
    local language="$2"
    
    cat > "$OUTPUT_PATH/class-diagram-${language}.puml" << EOF
@startuml $(echo "$language" | sed 's/^./\U&/')_Class_Diagram
!theme plain
skinparam classAttributeIconSize 0
skinparam class {
    BackgroundColor #FEFECE
    BorderColor #A80036
    ArrowColor #A80036
}

title $(echo "$language" | sed 's/^./\U&/') Class Diagram

EOF

    # Process class data and generate PlantUML
    local class_count=0
    echo "$class_data" | while IFS='|' read -r package class_name class_type extends implements methods fields; do
        if [ -n "$class_name" ] && [ $class_count -lt 20 ]; then
            local class_id=$(echo "$class_name" | tr '[:upper:]' '[:lower:]')
            
            # Determine class stereotype
            local stereotype=""
            case "$class_type" in
                "interface") stereotype="<<interface>>" ;;
                "enum") stereotype="<<enumeration>>" ;;
                "struct") stereotype="<<struct>>" ;;
                *) stereotype="" ;;
            esac
            
            echo "$class_type $class_name $stereotype {" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
            
            # Add fields if not hiding private members or if public
            if [ -n "$fields" ] && ([ "$INCLUDE_PRIVATE" = "true" ] || echo "$fields" | grep -q "public"); then
                echo "$fields" | head -5 | while IFS= read -r field; do
                    if [ -n "$field" ]; then
                        # Clean up field format
                        local clean_field=$(echo "$field" | sed 's/[{}]//g' | cut -d'(' -f1)
                        if [ "$INCLUDE_PRIVATE" = "true" ] || echo "$field" | grep -q "public"; then
                            echo "  $clean_field" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
                        fi
                    fi
                done
            fi
            
            echo "  --" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
            
            # Add methods
            if [ -n "$methods" ]; then
                echo "$methods" | head -5 | while IFS= read -r method; do
                    if [ -n "$method" ]; then
                        # Clean up method format
                        local clean_method=$(echo "$method" | sed 's/[{}]//g')
                        if [ "$INCLUDE_PRIVATE" = "true" ] || echo "$method" | grep -q "public"; then
                            echo "  $clean_method" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
                        fi
                    fi
                done
            fi
            
            echo "}" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
            echo "" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
            
            class_count=$((class_count + 1))
        fi
    done
    
    # Add relationships
    echo "$class_data" | while IFS='|' read -r package class_name class_type extends implements methods fields; do
        if [ -n "$class_name" ]; then
            local class_id=$(echo "$class_name" | tr '[:upper:]' '[:lower:]')
            
            # Add inheritance relationships
            if [ -n "$extends" ] && [ "$extends" != "" ]; then
                local parent_id=$(echo "$extends" | tr '[:upper:]' '[:lower:]')
                echo "$parent_id ||-- $class_id : extends" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
            fi
            
            # Add implementation relationships
            if [ -n "$implements" ] && [ "$implements" != "" ]; then
                echo "$implements" | tr ',' '\n' | while read -r interface; do
                    interface=$(echo "$interface" | xargs) # trim whitespace
                    if [ -n "$interface" ]; then
                        local interface_id=$(echo "$interface" | tr '[:upper:]' '[:lower:]')
                        echo "$interface_id ||.. $class_id : implements" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
                    fi
                done
            fi
        fi
    done
    
    echo "@enduml" >> "$OUTPUT_PATH/class-diagram-${language}.puml"
}

# Function to generate sequence diagrams for API flows
generate_sequence_diagram() {
    local language="$1"
    
    echo "📊 Generating sequence diagram for $language..."
    
    cat > "$OUTPUT_PATH/sequence-diagram-${language}.puml" << EOF
@startuml $(echo "$language" | sed 's/^./\U&/')_API_Flow
!theme plain

title $language API Flow Sequence

actor User
participant "Web Interface" as UI
participant "Controller" as CTRL
participant "Service" as SVC
participant "Repository" as REPO
participant "Database" as DB

User -> UI: Request
UI -> CTRL: HTTP Request
CTRL -> SVC: Business Logic
SVC -> REPO: Data Access
REPO -> DB: Query
DB --> REPO: Result
REPO --> SVC: Data
SVC --> CTRL: Response
CTRL --> UI: HTTP Response
UI --> User: Display

@enduml
EOF
}

# Main execution
if echo "$LANGUAGES" | grep -q "java"; then
    echo "🔍 Processing Java classes..."
    java_classes=$(analyze_java_classes)
    if [ -n "$java_classes" ]; then
        generate_class_diagram "$java_classes" "java"
        generate_sequence_diagram "java"
    fi
fi

if echo "$LANGUAGES" | grep -q "csharp"; then
    echo "🔍 Processing C# classes..."
    csharp_classes=$(analyze_csharp_classes)
    if [ -n "$csharp_classes" ]; then
        generate_class_diagram "$csharp_classes" "csharp"
        generate_sequence_diagram "csharp"
    fi
fi

if echo "$LANGUAGES" | grep -q "python"; then
    echo "🔍 Processing Python classes..."
    python_classes=$(analyze_python_classes)
    if [ -n "$python_classes" ]; then
        generate_class_diagram "$python_classes" "python"
        generate_sequence_diagram "python"
    fi
fi

if echo "$LANGUAGES" | grep -q "javascript"; then
    echo "🔍 Processing TypeScript/JavaScript classes..."
    typescript_classes=$(analyze_typescript_classes)
    if [ -n "$typescript_classes" ]; then
        generate_class_diagram "$typescript_classes" "typescript"
        generate_sequence_diagram "typescript"
    fi
fi

# Generate overview diagram combining all languages
echo "📊 Generating overview class diagram..."
cat > "$OUTPUT_PATH/overview-classes.puml" << EOF
@startuml Overview_Class_Diagram
!theme plain

title System Overview - Class Relationships

package "Controllers" {
EOF

# Add controller classes from all languages
find "$INPUT_PATH" -name "*.java" -exec grep -l "@RestController\|@Controller" {} \; | head -3 | while read -r file; do
    class_name=$(basename "$file" .java)
    echo "  class $class_name" >> "$OUTPUT_PATH/overview-classes.puml"
done

find "$INPUT_PATH" -name "*.cs" -exec grep -l "\[ApiController\]\|\[Controller\]" {} \; | head -3 | while read -r file; do
    class_name=$(basename "$file" .cs)
    echo "  class $class_name" >> "$OUTPUT_PATH/overview-classes.puml"
done

cat >> "$OUTPUT_PATH/overview-classes.puml" << EOF
}

package "Services" {
EOF

# Add service classes
find "$INPUT_PATH" -name "*.java" -exec grep -l "@Service" {} \; | head -3 | while read -r file; do
    class_name=$(basename "$file" .java)
    echo "  class $class_name" >> "$OUTPUT_PATH/overview-classes.puml"
done

cat >> "$OUTPUT_PATH/overview-classes.puml" << EOF
}

package "Models" {
EOF

# Add model/entity classes
find "$INPUT_PATH" -name "*.java" -exec grep -l "@Entity" {} \; | head -3 | while read -r file; do
    class_name=$(basename "$file" .java)
    echo "  class $class_name" >> "$OUTPUT_PATH/overview-classes.puml"
done

cat >> "$OUTPUT_PATH/overview-classes.puml" << EOF
}

@enduml
EOF

# Function to get diagram description
get_diagram_description() {
    case "$1" in
        *"class-diagram"*) echo "Class relationships and structure" ;;
        *"sequence"*) echo "API flow and method calls" ;;
        *"overview"*) echo "System-wide class overview" ;;
        *) echo "UML diagram" ;;
    esac
}

# Create index file
cat > "$OUTPUT_PATH/index.md" << EOF
# UML Diagrams

Generated on: $(date -u)

## Available Diagrams

EOF

for puml_file in "$OUTPUT_PATH"/*.puml; do
    if [ -f "$puml_file" ]; then
        filename=$(basename "$puml_file" .puml)
        title=$(echo "$filename" | sed 's/-/ /g' | sed 's/\b\w/\U&/g')
        echo "- **[$title]($filename.puml)** - $(get_diagram_description "$filename")" >> "$OUTPUT_PATH/index.md"
    fi
done

echo "" >> "$OUTPUT_PATH/index.md"
echo "## Configuration" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"
echo "- **Languages Analyzed**: $LANGUAGES" >> "$OUTPUT_PATH/index.md"
echo "- **Include Private Members**: $INCLUDE_PRIVATE" >> "$OUTPUT_PATH/index.md"
echo "- **Max Analysis Depth**: $MAX_DEPTH" >> "$OUTPUT_PATH/index.md"
echo "- **Files Generated**: $(ls -1 "$OUTPUT_PATH"/*.puml 2>/dev/null | wc -l)" >> "$OUTPUT_PATH/index.md"

echo "✅ UML diagrams generated successfully!"
echo "📁 Output directory: $OUTPUT_PATH"
echo "📄 Files created:"
ls -la "$OUTPUT_PATH/"
