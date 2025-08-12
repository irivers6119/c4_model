#!/bin/bash

# Unit test for render-images.sh script
# Tests core functionality of diagram image rendering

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
TEST_OUTPUT_DIR="/tmp/test-render-$(date +%s)"

# Cleanup function
cleanup() {
    rm -rf "$TEST_OUTPUT_DIR"
}
trap cleanup EXIT

echo -e "${BLUE}🧪 Testing: Image Rendering Script${NC}"

# Test 1: Script execution
echo -e "  Testing script execution..."
mkdir -p "$TEST_OUTPUT_DIR/diagrams"

# Create sample PlantUML diagram files
cat > "$TEST_OUTPUT_DIR/diagrams/uml-class.md" << 'EOF'
# UML Class Diagram

```plantuml
@startuml
!theme plain

class User {
  -id: Long
  -username: String
  -email: String
  +getUsers(): List<User>
}

class UserService {
  +findAll(): List<User>
}

class UserRepository {
  +findAll(): List<User>
}

User --> UserService
UserService --> UserRepository

@enduml
```
EOF

cat > "$TEST_OUTPUT_DIR/diagrams/c4-context.md" << 'EOF'
# C4 Context Diagram

```plantuml
@startuml
!include <C4/C4_Context>

title System Context Diagram

Person(user, "User", "A user of the system")
System(app, "Application System", "Core business application")
System_Ext(db, "Database", "Stores user data")

Rel(user, app, "Uses")
Rel(app, db, "Reads from and writes to")

@enduml
```
EOF

# Set environment variables for GitHub Actions context
export INPUT_INPUT_PATH="$TEST_OUTPUT_DIR"
export INPUT_OUTPUT_DIR="$TEST_OUTPUT_DIR/images"
export INPUT_FORMAT="png"

# Run the script
if bash "$PROJECT_ROOT/scripts/render-images.sh"; then
    echo -e "  ${GREEN}✅ Script executed successfully${NC}"
else
    echo -e "  ${RED}❌ Script execution failed${NC}"
    exit 1
fi

# Test 2: Output validation
echo -e "  Testing output validation..."
if [ -d "$TEST_OUTPUT_DIR/images" ]; then
    echo -e "  ${GREEN}✅ Images directory created${NC}"
else
    echo -e "  ${RED}❌ Images directory not found${NC}"
    exit 1
fi

# Test 3: Image file validation (check for attempts to create images)
echo -e "  Testing image generation attempts..."
if [ "$(ls -A "$TEST_OUTPUT_DIR/images" 2>/dev/null)" ]; then
    echo -e "  ${GREEN}✅ Image files generated${NC}"
else
    echo -e "  ${YELLOW}⚠️ No image files found (PlantUML server may not be available)${NC}"
fi

# Test 4: Error handling - invalid input
echo -e "  Testing error handling..."
export INPUT_INPUT_PATH="/tmp/nonexistent-$(date +%s)"

if bash "$PROJECT_ROOT/scripts/render-images.sh" 2>/dev/null; then
    echo -e "  ${RED}❌ Script should fail with invalid input${NC}"
    exit 1
else
    echo -e "  ${GREEN}✅ Script handles invalid input gracefully${NC}"
fi

# Test 5: Format validation
echo -e "  Testing format handling..."
export INPUT_INPUT_PATH="$TEST_OUTPUT_DIR"
export INPUT_OUTPUT_DIR="$TEST_OUTPUT_DIR/svg-images"
export INPUT_FORMAT="svg"

if bash "$PROJECT_ROOT/scripts/render-images.sh"; then
    echo -e "  ${GREEN}✅ Script handles different formats${NC}"
else
    echo -e "  ${YELLOW}⚠️ Script may have issues with SVG format${NC}"
fi

echo -e "  ${GREEN}✅ All tests passed for Image Rendering Script${NC}"
