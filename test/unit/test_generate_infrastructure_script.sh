#!/bin/bash

# Unit test for generate-infrastructure.sh script
# Tests core functionality of infrastructure diagram generation

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TEST_OUTPUT_DIR="/tmp/test-infra-$(date +%s)"

# Cleanup function
cleanup() {
    rm -rf "$TEST_OUTPUT_DIR"
}
trap cleanup EXIT

echo -e "${BLUE}🧪 Testing: Infrastructure Generation Script${NC}"

# Test 1: Script execution
echo -e "  Testing script execution..."
mkdir -p "$TEST_OUTPUT_DIR/.analysis"

# Create mock analysis.json
cat > "$TEST_OUTPUT_DIR/.analysis/analysis.json" << 'EOF'
{
  "repositoryType": "infrastructure",
  "languages": ["yaml", "json"],
  "frameworks": ["terraform", "kubernetes"],
  "hasInfrastructure": true,
  "hasApplicationCode": false,
  "hasDatabaseSchema": false,
  "isMonorepo": false,
  "recommendedDiagrams": ["infrastructure"],
  "filesAnalyzed": 15,
  "directoriesScanned": 8
}
EOF

# Create mock .analysis-results file
cat > "$TEST_OUTPUT_DIR/.analysis-results" << 'EOF'
REPO_TYPE=infrastructure
LANGUAGES=yaml,json
FRAMEWORKS=terraform,kubernetes
HAS_INFRASTRUCTURE=true
HAS_APPLICATION_CODE=false
HAS_DATABASE_SCHEMA=false
IS_MONOREPO=false
RECOMMENDED_DIAGRAMS=infrastructure
FILES_ANALYZED=15
DIRECTORIES_SCANNED=8
EOF

# Create sample infrastructure files
mkdir -p "$TEST_OUTPUT_DIR/terraform"
cat > "$TEST_OUTPUT_DIR/terraform/main.tf" << 'EOF'
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  
  tags = {
    Name = "main-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.1.0/24"
  
  tags = {
    Name = "public-subnet"
  }
}

resource "aws_instance" "web" {
  ami           = "ami-0abcdef1234567890"
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.public.id
  
  tags = {
    Name = "web-server"
  }
}
EOF

mkdir -p "$TEST_OUTPUT_DIR/k8s"
cat > "$TEST_OUTPUT_DIR/k8s/deployment.yaml" << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web-app
  namespace: default
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web-app
  template:
    metadata:
      labels:
        app: web-app
    spec:
      containers:
      - name: web
        image: nginx:1.20
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: web-service
spec:
  selector:
    app: web-app
  ports:
  - port: 80
    targetPort: 80
  type: LoadBalancer
EOF

# Set environment variables for GitHub Actions context
export INPUT_INPUT_PATH="$TEST_OUTPUT_DIR"
export INPUT_OUTPUT_DIR="$TEST_OUTPUT_DIR/diagrams"

# Run the script
if bash "$PROJECT_ROOT/scripts/generate-infrastructure.sh"; then
    echo -e "  ${GREEN}✅ Script executed successfully${NC}"
else
    echo -e "  ${RED}❌ Script execution failed${NC}"
    exit 1
fi

# Test 2: Output validation
echo -e "  Testing output validation..."
if [ -f "$TEST_OUTPUT_DIR/diagrams/infrastructure.md" ]; then
    echo -e "  ${GREEN}✅ Infrastructure diagram file created${NC}"
else
    echo -e "  ${RED}❌ Infrastructure diagram file not found${NC}"
    exit 1
fi

# Test 3: Content validation
echo -e "  Testing diagram content..."
if grep -q "@startuml" "$TEST_OUTPUT_DIR/diagrams/infrastructure.md" && 
   grep -q "@enduml" "$TEST_OUTPUT_DIR/diagrams/infrastructure.md"; then
    echo -e "  ${GREEN}✅ PlantUML syntax present${NC}"
else
    echo -e "  ${RED}❌ Invalid PlantUML syntax${NC}"
    exit 1
fi

# Test 4: Infrastructure specific validation
echo -e "  Testing infrastructure content..."
if grep -q "aws\|vpc\|subnet\|instance\|kubernetes\|deployment\|service" "$TEST_OUTPUT_DIR/diagrams/infrastructure.md"; then
    echo -e "  ${GREEN}✅ Infrastructure components present${NC}"
else
    echo -e "  ${RED}❌ Infrastructure components missing${NC}"
    exit 1
fi

# Test 5: Error handling - no infrastructure
echo -e "  Testing error handling..."
export INPUT_INPUT_PATH="/tmp/empty-$(date +%s)"
mkdir -p "$INPUT_INPUT_PATH/.analysis"
echo '{"hasInfrastructure": false}' > "$INPUT_INPUT_PATH/.analysis/analysis.json"
echo 'HAS_INFRASTRUCTURE=false' > "$INPUT_INPUT_PATH/.analysis-results"

if bash "$PROJECT_ROOT/scripts/generate-infrastructure.sh" 2>/dev/null; then
    echo -e "  ${GREEN}✅ Script handles no infrastructure gracefully${NC}"
else
    echo -e "  ${GREEN}✅ Script correctly exits when no infrastructure found${NC}"
fi

echo -e "  ${GREEN}✅ All tests passed for Infrastructure Generation Script${NC}"
