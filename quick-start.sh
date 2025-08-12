#!/bin/bash

# Quick Start Script for Architecture Diagram Generator
# This script helps you get started with generating diagrams

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$SCRIPT_DIR"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}🚀 Architecture Diagram Generator - Quick Start${NC}"
echo "================================================="
echo ""

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to install dependencies
install_dependencies() {
    echo -e "${BLUE}📦 Installing dependencies...${NC}"
    
    # Check OS
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        echo "Detected Linux - using apt-get"
        sudo apt-get update
        sudo apt-get install -y openjdk-17-jre-headless python3 python3-pip nodejs npm git curl jq graphviz imagemagick
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        echo "Detected macOS - using brew"
        if ! command_exists brew; then
            echo -e "${RED}❌ Homebrew not found. Please install from https://brew.sh${NC}"
            exit 1
        fi
        brew install openjdk@17 python3 node git jq graphviz imagemagick
        brew install --cask plantuml
    else
        echo -e "${YELLOW}⚠️ Unsupported OS. Please install dependencies manually.${NC}"
        echo "Required: Java 17+, Python 3, Node.js, Git, jq, Graphviz, ImageMagick"
    fi
    
    # Install PlantUML
    if [ ! -f "/opt/plantuml/plantuml.jar" ]; then
        echo "Installing PlantUML..."
        sudo mkdir -p /opt/plantuml
        sudo curl -L https://github.com/plantuml/plantuml/releases/latest/download/plantuml.jar -o /opt/plantuml/plantuml.jar
    fi
    
    # Install Mermaid CLI
    if ! command_exists mmdc; then
        echo "Installing Mermaid CLI..."
        sudo npm install -g @mermaid-js/mermaid-cli
    fi
    
    echo -e "${GREEN}✅ Dependencies installed${NC}"
}

# Function to generate diagrams
generate_diagrams() {
    echo -e "${BLUE}🏗️ Generating diagrams...${NC}"
    
    if [ -f "$PROJECT_ROOT/scripts/diagram-generator.sh" ]; then
        cd "$PROJECT_ROOT"
        bash scripts/diagram-generator.sh
    else
        echo "Downloading diagram generator..."
        curl -s https://raw.githubusercontent.com/irivers6119/c4_model/main/scripts/diagram-generator.sh -o diagram-generator.sh
        chmod +x diagram-generator.sh
        ./diagram-generator.sh
    fi
}

# Function to setup GitHub Action
setup_github_action() {
    echo -e "${BLUE}⚙️ Setting up GitHub Action...${NC}"
    
    local workflow_dir=".github/workflows"
    local workflow_file="$workflow_dir/diagrams.yml"
    
    if [ ! -d "$workflow_dir" ]; then
        mkdir -p "$workflow_dir"
    fi
    
    if [ ! -f "$workflow_file" ]; then
        cat > "$workflow_file" << 'EOF'
name: Generate Architecture Diagrams

on:
  push:
    branches: [main, master]
  pull_request:
    branches: [main, master]

jobs:
  generate-diagrams:
    runs-on: ubuntu-latest
    permissions:
      contents: write
      pull-requests: write
    
    steps:
      - uses: actions/checkout@v4
      - uses: irivers6119/c4_model@main
        with:
          diagram-types: 'c4,uml,erd,dependency'
          output-formats: 'png,svg'
EOF
        
        echo -e "${GREEN}✅ GitHub Action workflow created: $workflow_file${NC}"
    else
        echo -e "${YELLOW}⚠️ GitHub Action workflow already exists${NC}"
    fi
}

# Function to create sample configuration
create_config() {
    echo -e "${BLUE}📝 Creating configuration...${NC}"
    
    if [ ! -f "diagram-config.yml" ]; then
        cat > "diagram-config.yml" << 'EOF'
# Diagram Configuration
diagrams:
  c4: true
  uml: true
  erd: true
  dependency: true
  infrastructure: true

output:
  formats: [png, svg]
  directory: "./docs/diagrams"

analysis:
  include_external_dependencies: true
  include_private_members: false
EOF
        
        echo -e "${GREEN}✅ Configuration created: diagram-config.yml${NC}"
    else
        echo -e "${YELLOW}⚠️ Configuration already exists${NC}"
    fi
}

# Function to show usage examples
show_examples() {
    echo -e "${BLUE}📚 Usage Examples${NC}"
    echo "=================="
    echo ""
    echo "Local generation:"
    echo "  ./quick-start.sh --generate"
    echo ""
    echo "Docker generation:"
    echo "  docker run --rm -v \$(pwd):/workspace irivers6119/diagram-generator:latest"
    echo ""
    echo "GitHub Action (add to .github/workflows/diagrams.yml):"
    echo "  - uses: irivers6119/c4_model@main"
    echo "    with:"
    echo "      diagram-types: 'c4,uml,erd'"
    echo ""
}

# Main menu
show_menu() {
    echo "What would you like to do?"
    echo ""
    echo "1. Install dependencies"
    echo "2. Generate diagrams for current directory"
    echo "3. Setup GitHub Action"
    echo "4. Create sample configuration"
    echo "5. Show usage examples"
    echo "6. All of the above (recommended for first run)"
    echo "7. Exit"
    echo ""
    read -p "Enter your choice [1-7]: " choice
    
    case $choice in
        1) install_dependencies ;;
        2) generate_diagrams ;;
        3) setup_github_action ;;
        4) create_config ;;
        5) show_examples ;;
        6) 
            install_dependencies
            create_config
            setup_github_action
            generate_diagrams
            show_examples
            ;;
        7) echo "Goodbye!"; exit 0 ;;
        *) echo "Invalid choice"; show_menu ;;
    esac
}

# Parse command line arguments
if [ $# -eq 0 ]; then
    show_menu
else
    case $1 in
        --install)
            install_dependencies
            ;;
        --generate)
            generate_diagrams
            ;;
        --setup-github)
            setup_github_action
            ;;
        --config)
            create_config
            ;;
        --examples)
            show_examples
            ;;
        --all)
            install_dependencies
            create_config
            setup_github_action
            generate_diagrams
            ;;
        --help)
            echo "Usage: $0 [option]"
            echo "Options:"
            echo "  --install      Install dependencies"
            echo "  --generate     Generate diagrams"
            echo "  --setup-github Setup GitHub Action"
            echo "  --config       Create sample configuration"
            echo "  --examples     Show usage examples"
            echo "  --all          Do everything"
            echo "  --help         Show this help"
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
fi
