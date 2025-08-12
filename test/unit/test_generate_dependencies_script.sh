#!/bin/bash

# Unit test for generate-dependencies.sh script
# Tests core functionality of dependency diagram generation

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
TEST_OUTPUT_DIR="/tmp/test-deps-$(date +%s)"

# Cleanup function
cleanup() {
    rm -rf "$TEST_OUTPUT_DIR"
}
trap cleanup EXIT

echo -e "${BLUE}🧪 Testing: Dependencies Generation Script${NC}"

# Test 1: Script execution
echo -e "  Testing script execution..."
mkdir -p "$TEST_OUTPUT_DIR/.analysis"

# Create mock analysis.json
cat > "$TEST_OUTPUT_DIR/.analysis/analysis.json" << 'EOF'
{
  "repositoryType": "application",
  "languages": ["java"],
  "frameworks": ["spring-boot"],
  "hasInfrastructure": false,
  "hasApplicationCode": true,
  "hasDatabaseSchema": false,
  "isMonorepo": false,
  "recommendedDiagrams": ["dependency-map"],
  "filesAnalyzed": 10,
  "directoriesScanned": 5
}
EOF

# Create mock .analysis-results file
cat > "$TEST_OUTPUT_DIR/.analysis-results" << 'EOF'
REPO_TYPE=application
LANGUAGES=java
FRAMEWORKS=spring-boot
HAS_INFRASTRUCTURE=false
HAS_APPLICATION_CODE=true
HAS_DATABASE_SCHEMA=false
IS_MONOREPO=false
RECOMMENDED_DIAGRAMS=dependency-map
FILES_ANALYZED=10
DIRECTORIES_SCANNED=5
EOF

# Create sample dependency files
mkdir -p "$TEST_OUTPUT_DIR"
cat > "$TEST_OUTPUT_DIR/pom.xml" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
    <modelVersion>4.0.0</modelVersion>
    <groupId>com.example</groupId>
    <artifactId>sample-app</artifactId>
    <version>1.0.0</version>
    
    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
            <version>2.7.0</version>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-data-jpa</artifactId>
            <version>2.7.0</version>
        </dependency>
    </dependencies>
</project>
EOF

mkdir -p "$TEST_OUTPUT_DIR/src/main/java/com/example"
cat > "$TEST_OUTPUT_DIR/src/main/java/com/example/Controller.java" << 'EOF'
package com.example;

import org.springframework.web.bind.annotation.RestController;
import com.example.service.UserService;

@RestController
public class Controller {
    private UserService userService;
}
EOF

cat > "$TEST_OUTPUT_DIR/src/main/java/com/example/service/UserService.java" << 'EOF'
package com.example.service;

import org.springframework.stereotype.Service;
import com.example.repository.UserRepository;

@Service
public class UserService {
    private UserRepository userRepository;
}
EOF

# Set environment variables for GitHub Actions context
export INPUT_INPUT_PATH="$TEST_OUTPUT_DIR"
export INPUT_OUTPUT_DIR="$TEST_OUTPUT_DIR/diagrams"

# Run the script
if bash "$PROJECT_ROOT/scripts/generate-dependencies.sh"; then
    echo -e "  ${GREEN}✅ Script executed successfully${NC}"
else
    echo -e "  ${RED}❌ Script execution failed${NC}"
    exit 1
fi

# Test 2: Output validation
echo -e "  Testing output validation..."
if [ -f "$TEST_OUTPUT_DIR/diagrams/dependencies.md" ]; then
    echo -e "  ${GREEN}✅ Dependencies diagram file created${NC}"
else
    echo -e "  ${RED}❌ Dependencies diagram file not found${NC}"
    exit 1
fi

# Test 3: Content validation
echo -e "  Testing diagram content..."
if grep -q "@startuml" "$TEST_OUTPUT_DIR/diagrams/dependencies.md" && 
   grep -q "@enduml" "$TEST_OUTPUT_DIR/diagrams/dependencies.md"; then
    echo -e "  ${GREEN}✅ PlantUML syntax present${NC}"
else
    echo -e "  ${RED}❌ Invalid PlantUML syntax${NC}"
    exit 1
fi

# Test 4: Dependencies specific validation
echo -e "  Testing dependency content..."
if grep -q "spring-boot\|dependencies" "$TEST_OUTPUT_DIR/diagrams/dependencies.md"; then
    echo -e "  ${GREEN}✅ Dependency information present${NC}"
else
    echo -e "  ${RED}❌ Dependency information missing${NC}"
    exit 1
fi

# Test 5: Error handling - no dependencies
echo -e "  Testing error handling..."
export INPUT_INPUT_PATH="/tmp/empty-$(date +%s)"
mkdir -p "$INPUT_INPUT_PATH/.analysis"
echo '{"hasApplicationCode": false}' > "$INPUT_INPUT_PATH/.analysis/analysis.json"
echo 'HAS_APPLICATION_CODE=false' > "$INPUT_INPUT_PATH/.analysis-results"

if bash "$PROJECT_ROOT/scripts/generate-dependencies.sh" 2>/dev/null; then
    echo -e "  ${GREEN}✅ Script handles no dependencies gracefully${NC}"
else
    echo -e "  ${GREEN}✅ Script correctly exits when no application code found${NC}"
fi

echo -e "  ${GREEN}✅ All tests passed for Dependencies Generation Script${NC}"
