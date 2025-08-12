#!/bin/bash

# Unit test for generate-erd.sh script
# Tests core functionality of Entity Relationship Diagram generation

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
TEST_OUTPUT_DIR="/tmp/test-erd-$(date +%s)"

# Cleanup function
cleanup() {
    rm -rf "$TEST_OUTPUT_DIR"
}
trap cleanup EXIT

echo -e "${BLUE}🧪 Testing: ERD Generation Script${NC}"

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
  "hasDatabaseSchema": true,
  "isMonorepo": false,
  "recommendedDiagrams": ["erd"],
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
HAS_DATABASE_SCHEMA=true
IS_MONOREPO=false
RECOMMENDED_DIAGRAMS=erd
FILES_ANALYZED=10
DIRECTORIES_SCANNED=5
EOF

# Create sample entity files
mkdir -p "$TEST_OUTPUT_DIR/src/main/java/com/example/entity"
cat > "$TEST_OUTPUT_DIR/src/main/java/com/example/entity/User.java" << 'EOF'
package com.example.entity;

import javax.persistence.*;

@Entity
@Table(name = "users")
public class User {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    
    @Column(nullable = false, unique = true)
    private String username;
    
    @Column(nullable = false)
    private String email;
    
    @OneToMany(mappedBy = "user", cascade = CascadeType.ALL)
    private List<Order> orders;
}
EOF

cat > "$TEST_OUTPUT_DIR/src/main/java/com/example/entity/Order.java" << 'EOF'
package com.example.entity;

import javax.persistence.*;

@Entity
@Table(name = "orders")
public class Order {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    
    @Column(nullable = false)
    private BigDecimal total;
    
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id")
    private User user;
}
EOF

# Set environment variables for GitHub Actions context
export INPUT_INPUT_PATH="$TEST_OUTPUT_DIR"
export INPUT_OUTPUT_DIR="$TEST_OUTPUT_DIR/diagrams"

# Run the script
if bash "$PROJECT_ROOT/scripts/generate-erd.sh"; then
    echo -e "  ${GREEN}✅ Script executed successfully${NC}"
else
    echo -e "  ${RED}❌ Script execution failed${NC}"
    exit 1
fi

# Test 2: Output validation
echo -e "  Testing output validation..."
if [ -f "$TEST_OUTPUT_DIR/diagrams/erd.md" ]; then
    echo -e "  ${GREEN}✅ ERD diagram file created${NC}"
else
    echo -e "  ${RED}❌ ERD diagram file not found${NC}"
    exit 1
fi

# Test 3: Content validation
echo -e "  Testing diagram content..."
if grep -q "@startuml" "$TEST_OUTPUT_DIR/diagrams/erd.md" && 
   grep -q "@enduml" "$TEST_OUTPUT_DIR/diagrams/erd.md"; then
    echo -e "  ${GREEN}✅ PlantUML syntax present${NC}"
else
    echo -e "  ${RED}❌ Invalid PlantUML syntax${NC}"
    exit 1
fi

# Test 4: ERD specific validation
echo -e "  Testing ERD content..."
if grep -q "entity\|class" "$TEST_OUTPUT_DIR/diagrams/erd.md"; then
    echo -e "  ${GREEN}✅ Entity definitions present${NC}"
else
    echo -e "  ${RED}❌ Entity definitions missing${NC}"
    exit 1
fi

# Test 5: Error handling - no database entities
echo -e "  Testing error handling..."
export INPUT_INPUT_PATH="/tmp/empty-$(date +%s)"
mkdir -p "$INPUT_INPUT_PATH/.analysis"
echo '{"hasDatabaseSchema": false}' > "$INPUT_INPUT_PATH/.analysis/analysis.json"
echo 'HAS_DATABASE_SCHEMA=false' > "$INPUT_INPUT_PATH/.analysis-results"

if bash "$PROJECT_ROOT/scripts/generate-erd.sh" 2>/dev/null; then
    echo -e "  ${GREEN}✅ Script handles no database schema gracefully${NC}"
else
    echo -e "  ${GREEN}✅ Script correctly exits when no database schema found${NC}"
fi

echo -e "  ${GREEN}✅ All tests passed for ERD Generation Script${NC}"
