#!/bin/bash

# Unit Test: Repository Analysis Script
# Tests the analyze-repository.sh script functionality

set -e

TEST_NAME="Repository Analysis Script"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT_PATH="$PROJECT_ROOT/scripts/analyze-repository.sh"
TEST_WORKSPACE="/tmp/test-analyze-repo-$$"

echo "🧪 Testing: $TEST_NAME"

# Setup test workspace
setup_test_workspace() {
    mkdir -p "$TEST_WORKSPACE"
    cd "$TEST_WORKSPACE"
    
    # Create sample Java Spring Boot structure
    mkdir -p src/main/java/com/test
    echo "public class TestClass {}" > src/main/java/com/test/TestClass.java
    echo '{"name": "test-app", "dependencies": {"spring-boot": "3.1.0"}}' > package.json
    
    # Create sample pom.xml
    cat > pom.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<project>
    <groupId>com.test</groupId>
    <artifactId>test-app</artifactId>
    <version>1.0.0</version>
    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
        </dependency>
    </dependencies>
</project>
EOF
}

# Test script execution
test_script_execution() {
    echo "  Testing script execution..."
    
    # Make script executable
    chmod +x "$SCRIPT_PATH"
    
    # Set environment variables
    export INPUT_INPUT_PATH="$TEST_WORKSPACE"
    export INPUT_OUTPUT_DIR="$TEST_WORKSPACE/.analysis"
    unset GITHUB_OUTPUT
    
    # Run the script
    if "$SCRIPT_PATH"; then
        echo "  ✅ Script executed successfully"
    else
        echo "  ❌ Script execution failed"
        return 1
    fi
}

# Test output validation
test_output_validation() {
    echo "  Testing output validation..."
    
    local analysis_file="$TEST_WORKSPACE/.analysis-results"
    
    if [ ! -f "$analysis_file" ]; then
        echo "  ❌ Analysis results file not created"
        return 1
    fi
    
    # Check for expected outputs
    if grep -q "REPO_TYPE=" "$analysis_file" && \
       grep -q "LANGUAGES=" "$analysis_file" && \
       grep -q "FRAMEWORKS=" "$analysis_file"; then
        echo "  ✅ Analysis results contain expected fields"
    else
        echo "  ❌ Analysis results missing expected fields"
        cat "$analysis_file"
        return 1
    fi
    
    # Validate Java detection
    if grep -q "java" "$analysis_file"; then
        echo "  ✅ Java language detected correctly"
    else
        echo "  ❌ Java language not detected"
        return 1
    fi
    
    # Validate Spring Boot detection
    if grep -q "spring" "$analysis_file"; then
        echo "  ✅ Spring framework detected correctly"
    else
        echo "  ❌ Spring framework not detected"
        return 1
    fi
}

# Test error handling
test_error_handling() {
    echo "  Testing error handling..."
    
    # Test with empty directory
    local empty_dir="/tmp/empty-test-$$"
    mkdir -p "$empty_dir"
    
    export INPUT_INPUT_PATH="$empty_dir"
    export INPUT_OUTPUT_DIR="$empty_dir/.analysis"
    
    if "$SCRIPT_PATH"; then
        echo "  ✅ Script handles empty directory gracefully"
    else
        echo "  ❌ Script fails on empty directory"
        rm -rf "$empty_dir"
        return 1
    fi
    
    rm -rf "$empty_dir"
}

# Test GitHub Actions output format
test_github_actions_output() {
    echo "  Testing GitHub Actions output format..."
    
    export INPUT_INPUT_PATH="$TEST_WORKSPACE"
    export INPUT_OUTPUT_DIR="$TEST_WORKSPACE/.analysis"
    export GITHUB_OUTPUT="/tmp/github-output-$$"
    unset GITHUB_ACTIONS
    
    # Run script with GitHub Actions environment
    if "$SCRIPT_PATH"; then
        if [ -f "$GITHUB_OUTPUT" ] && grep -q "repo-type=" "$GITHUB_OUTPUT"; then
            echo "  ✅ GitHub Actions output format correct"
        else
            echo "  ❌ GitHub Actions output format incorrect"
            return 1
        fi
    else
        echo "  ❌ Script failed in GitHub Actions mode"
        return 1
    fi
    
    rm -f "$GITHUB_OUTPUT"
}

# Cleanup
cleanup() {
    rm -rf "$TEST_WORKSPACE"
}

# Main test execution
main() {
    # Check if script exists
    if [ ! -f "$SCRIPT_PATH" ]; then
        echo "  ❌ Script not found: $SCRIPT_PATH"
        return 1
    fi
    
    # Setup
    setup_test_workspace
    
    # Run tests
    test_script_execution
    test_output_validation
    test_error_handling
    test_github_actions_output
    
    # Cleanup
    cleanup
    
    echo "  ✅ All tests passed for $TEST_NAME"
    return 0
}

# Execute main function
main
