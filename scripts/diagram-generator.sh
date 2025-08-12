#!/bin/bash

# Unified Diagram Generator
# Single entry point for all diagram generation tasks

set -e

# Default configuration
INPUT_PATH=${INPUT_PATH:-"/workspace"}
OUTPUT_PATH=${OUTPUT_PATH:-"/workspace/docs/diagrams"}
DIAGRAM_TYPES=${DIAGRAM_TYPES:-"c4,uml,erd,dependency,infrastructure"}
CHART_FORMAT=${CHART_FORMAT:-"both"}
OUTPUT_FORMATS=${OUTPUT_FORMATS:-"png,svg"}
ANALYSIS_DEPTH=${ANALYSIS_DEPTH:-"deep"}

# Function to read chart format from config file
read_chart_format_from_config() {
    local config_file="${INPUT_PATH}/diagram-config.yml"
    
    # If config file exists and yq is available, read chart_format
    if [ -f "$config_file" ] && command -v yq >/dev/null 2>&1; then
        local config_chart_format
        config_chart_format=$(yq eval '.output.chart_format // "both"' "$config_file" 2>/dev/null || echo "both")
        echo "$config_chart_format"
    else
        echo "both"
    fi
}

# Override CHART_FORMAT with config file value if environment variable is not set explicitly
if [ -z "${CHART_FORMAT_SET}" ]; then
    CHART_FORMAT=$(read_chart_format_from_config)
fi

# Color output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}🏗️ Unified Diagram Generator${NC}"
echo "================================"
echo "Input: $INPUT_PATH"
echo "Output: $OUTPUT_PATH"
echo "Types: $DIAGRAM_TYPES"
echo "Chart Format: $CHART_FORMAT"
echo "Formats: $OUTPUT_FORMATS"
echo ""

# Create output directory
mkdir -p "$OUTPUT_PATH"

# Function to run analysis
run_analysis() {
    echo -e "${BLUE}🔍 Analyzing repository...${NC}"
    
    # Use existing analyze-repository.sh but with simplified output
    export INPUT_INPUT_PATH="$INPUT_PATH"
    export INPUT_OUTPUT_DIR="$OUTPUT_PATH/analysis"
    export INPUT_ANALYSIS_DEPTH="$ANALYSIS_DEPTH"
    
    bash "$(dirname "$0")/analyze-repository.sh"
    
    # Source the analysis results
    local results_file="$OUTPUT_PATH/analysis/.analysis-results"
    if [ -f "$results_file" ]; then
        # Clean up the results file to remove extra spaces (macOS compatible)
        if [[ "$OSTYPE" == "darwin"* ]]; then
            sed -i '' 's/= */=/g' "$results_file"
        else
            sed -i 's/= */=/g' "$results_file"
        fi
        source "$results_file"
        echo -e "${GREEN}✅ Analysis complete: $REPO_TYPE repository${NC}"
    else
        echo -e "${RED}❌ Analysis failed - results file not found${NC}"
        exit 1
    fi
}

# Function to generate diagrams based on type
generate_diagrams() {
    local diagram_type="$1"
    
    case "$diagram_type" in
        "c4")
            echo -e "${BLUE}📊 Generating C4 diagrams...${NC}"
            export INPUT_INPUT_PATH="$INPUT_PATH"
            export INPUT_OUTPUT_DIR="$OUTPUT_PATH/c4"
            export INPUT_REPO_TYPE="$REPO_TYPE"
            export INPUT_LANGUAGES="$LANGUAGES"
            export INPUT_CHART_FORMAT="$CHART_FORMAT"
            bash "$(dirname "$0")/generate-c4.sh"
            ;;
        "uml")
            if [ "$HAS_APPLICATION_CODE" = "true" ]; then
                echo -e "${BLUE}📊 Generating UML diagrams...${NC}"
                export INPUT_INPUT_PATH="$INPUT_PATH"
                export INPUT_OUTPUT_DIR="$OUTPUT_PATH/uml"
                export INPUT_LANGUAGES="$LANGUAGES"
                export INPUT_CHART_FORMAT="$CHART_FORMAT"
                bash "$(dirname "$0")/generate-uml.sh"
            else
                echo -e "${YELLOW}⏭️ Skipping UML - no application code detected${NC}"
            fi
            ;;
        "erd")
            if [ "$HAS_DATABASE_SCHEMA" = "true" ]; then
                echo -e "${BLUE}📊 Generating ERD diagrams...${NC}"
                export INPUT_INPUT_PATH="$INPUT_PATH"
                export INPUT_OUTPUT_DIR="$OUTPUT_PATH/erd"
                export INPUT_CHART_FORMAT="$CHART_FORMAT"
                bash "$(dirname "$0")/generate-erd.sh"
            else
                echo -e "${YELLOW}⏭️ Skipping ERD - no database schema detected${NC}"
            fi
            ;;
        "dependency")
            if [ "$HAS_APPLICATION_CODE" = "true" ]; then
                echo -e "${BLUE}📊 Generating dependency diagrams...${NC}"
                export INPUT_INPUT_PATH="$INPUT_PATH"
                export INPUT_OUTPUT_DIR="$OUTPUT_PATH/dependencies"
                export INPUT_CHART_FORMAT="$CHART_FORMAT"
                bash "$(dirname "$0")/generate-dependencies.sh"
            else
                echo -e "${YELLOW}⏭️ Skipping dependencies - no application code detected${NC}"
            fi
            ;;
        "infrastructure")
            if [ "$HAS_INFRASTRUCTURE" = "true" ]; then
                echo -e "${BLUE}📊 Generating infrastructure diagrams...${NC}"
                export INPUT_INPUT_PATH="$INPUT_PATH"
                export INPUT_OUTPUT_DIR="$OUTPUT_PATH/infrastructure"
                export INPUT_CHART_FORMAT="$CHART_FORMAT"
                bash "$(dirname "$0")/generate-infrastructure.sh"
            else
                echo -e "${YELLOW}⏭️ Skipping infrastructure - no IaC detected${NC}"
            fi
            ;;
        *)
            echo -e "${RED}❌ Unknown diagram type: $diagram_type${NC}"
            ;;
    esac
}

# Function to render images
render_images() {
    echo -e "${BLUE}🎨 Rendering images...${NC}"
    export INPUT_INPUT_PATH="$OUTPUT_PATH"
    export INPUT_OUTPUT_DIR="$OUTPUT_PATH/images"
    export INPUT_OUTPUT_FORMATS="$OUTPUT_FORMATS"
    bash "$(dirname "$0")/render-images.sh"
}

# Function to create documentation
create_documentation() {
    echo -e "${BLUE}📚 Creating documentation...${NC}"
    
    local readme_file="$OUTPUT_PATH/README.md"
    
    cat > "$readme_file" << EOF
# Architecture Diagrams

Auto-generated on: $(date -u)

## Repository Analysis

- **Type**: $REPO_TYPE
- **Languages**: $LANGUAGES
- **Frameworks**: $FRAMEWORKS
- **Has Infrastructure**: $HAS_INFRASTRUCTURE
- **Has Database Schema**: $HAS_DATABASE_SCHEMA

## Available Diagrams

EOF

    # Add diagram links
    IFS=',' read -ra types <<< "$DIAGRAM_TYPES"
    for type in "${types[@]}"; do
        type=$(echo "$type" | xargs)
        if [ -d "$OUTPUT_PATH/$type" ]; then
            echo "### $(echo "$type" | tr '[:lower:]' '[:upper:]') Diagrams" >> "$readme_file"
            echo "" >> "$readme_file"
            
            for file in "$OUTPUT_PATH/$type"/*.puml; do
                if [ -f "$file" ]; then
                    local filename=$(basename "$file" .puml)
                    echo "- [$filename]($type/$filename.puml)" >> "$readme_file"
                fi
            done
            echo "" >> "$readme_file"
        fi
    done
    
    echo -e "${GREEN}✅ Documentation created: $readme_file${NC}"
}

# Main execution
main() {
    # Run analysis
    run_analysis
    
    # Generate diagrams
    IFS=',' read -ra types <<< "$DIAGRAM_TYPES"
    for type in "${types[@]}"; do
        type=$(echo "$type" | xargs)
        generate_diagrams "$type"
    done
    
    # Render images
    # Skip rendering if OUTPUT_FORMATS is "none"
    if [ "$OUTPUT_FORMATS" != "none" ]; then
        render_images
    else
        echo -e "${YELLOW}⏭️ Skipping image rendering (OUTPUT_FORMATS=none)${NC}"
    fi
    
    # Create documentation
    create_documentation
    
    echo ""
    echo -e "${GREEN}✅ Diagram generation complete!${NC}"
    echo "📁 Output directory: $OUTPUT_PATH"
    echo "🖼️ Images directory: $OUTPUT_PATH/images"
    echo "📚 Documentation: $OUTPUT_PATH/README.md"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --input=*)
            INPUT_PATH="${1#*=}"
            shift
            ;;
        --output=*)
            OUTPUT_PATH="${1#*=}"
            shift
            ;;
        --types=*)
            DIAGRAM_TYPES="${1#*=}"
            shift
            ;;
        --formats=*)
            OUTPUT_FORMATS="${1#*=}"
            shift
            ;;
        --help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  --input=PATH        Input directory path (default: /workspace)"
            echo "  --output=PATH       Output directory path (default: /workspace/docs/diagrams)"
            echo "  --types=TYPES       Comma-separated diagram types (default: c4,uml,erd,dependency,infrastructure)"
            echo "  --formats=FORMATS   Comma-separated output formats (default: png,svg)"
            echo "  --help              Show this help message"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Execute main function
main
