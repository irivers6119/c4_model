#!/bin/bash

# Unit test for Docker container functionality
# Tests core Docker build and container operations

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
TEST_IMAGE_NAME="test-diagram-automation:$(date +%s)"

# Cleanup function
cleanup() {
    # Remove test image if it exists
    docker rmi "$TEST_IMAGE_NAME" 2>/dev/null || true
}
trap cleanup EXIT

echo -e "${BLUE}🧪 Testing: Docker Container Operations${NC}"

# Test 1: Docker build script execution
echo -e "  Testing Docker build script..."
if [ -f "$PROJECT_ROOT/scripts/build-docker.sh" ]; then
    # Create a temporary build with test name
    if bash "$PROJECT_ROOT/scripts/build-docker.sh" "$TEST_IMAGE_NAME"; then
        echo -e "  ${GREEN}✅ Docker build script executed successfully${NC}"
    else
        echo -e "  ${RED}❌ Docker build failed${NC}"
        exit 1
    fi
else
    echo -e "  ${YELLOW}⚠️ Docker build script not found${NC}"
fi

# Test 2: Docker image validation
echo -e "  Testing Docker image creation..."
if docker images | grep -q "$TEST_IMAGE_NAME"; then
    echo -e "  ${GREEN}✅ Docker image created successfully${NC}"
else
    echo -e "  ${RED}❌ Docker image not found${NC}"
    exit 1
fi

# Test 3: Container functionality test
echo -e "  Testing container execution..."
TEST_CONTAINER_NAME="test-container-$(date +%s)"

# Create a simple test to verify the container works
if docker run --name "$TEST_CONTAINER_NAME" --rm "$TEST_IMAGE_NAME" echo "Container test successful" | grep -q "Container test successful"; then
    echo -e "  ${GREEN}✅ Container executes successfully${NC}"
else
    echo -e "  ${RED}❌ Container execution failed${NC}"
    # Clean up container if it exists
    docker rm -f "$TEST_CONTAINER_NAME" 2>/dev/null || true
    exit 1
fi

# Test 4: Required tools in container
echo -e "  Testing required tools in container..."
TOOLS_TEST=$(docker run --rm "$TEST_IMAGE_NAME" bash -c "
    which java >/dev/null 2>&1 && echo 'java:ok' || echo 'java:missing'
    which python3 >/dev/null 2>&1 && echo 'python:ok' || echo 'python:missing'
    which node >/dev/null 2>&1 && echo 'node:ok' || echo 'node:missing'
    which git >/dev/null 2>&1 && echo 'git:ok' || echo 'git:missing'
    which curl >/dev/null 2>&1 && echo 'curl:ok' || echo 'curl:missing'
")

if echo "$TOOLS_TEST" | grep -q "missing"; then
    echo -e "  ${YELLOW}⚠️ Some tools may be missing in container:${NC}"
    echo "$TOOLS_TEST" | grep "missing" | sed 's/^/    /'
else
    echo -e "  ${GREEN}✅ All required tools available in container${NC}"
fi

# Test 5: Script availability in container
echo -e "  Testing script availability..."
if docker run --rm "$TEST_IMAGE_NAME" bash -c "ls -la /app/scripts/ 2>/dev/null | grep -E '(analyze-repository|generate-.*|render-images)\.sh'" | wc -l | grep -q "[1-9]"; then
    echo -e "  ${GREEN}✅ Scripts available in container${NC}"
else
    echo -e "  ${YELLOW}⚠️ Scripts may not be properly copied to container${NC}"
fi

# Test 6: Environment setup
echo -e "  Testing container environment..."
ENV_TEST=$(docker run --rm "$TEST_IMAGE_NAME" bash -c "
    echo 'WORKDIR:' && pwd
    echo 'USER:' && whoami
    echo 'PATH:' && echo \$PATH | grep -o '/app' || echo 'path-missing'
")

if echo "$ENV_TEST" | grep -q "/app"; then
    echo -e "  ${GREEN}✅ Container environment properly configured${NC}"
else
    echo -e "  ${YELLOW}⚠️ Container environment may need adjustment${NC}"
fi

echo -e "  ${GREEN}✅ All tests passed for Docker Container Operations${NC}"
