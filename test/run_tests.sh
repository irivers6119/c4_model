#!/bin/bash

# Master Test Runner for Enterprise Diagram Automation
# Orchestrates comprehensive testing across all components

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR="$PROJECT_ROOT/test"
RESULTS_DIR="$TEST_DIR/results"
SCRIPTS_DIR="$PROJECT_ROOT/scripts"

# Test configuration
TEST_SUITES=${TEST_SUITES:-"unit,integration,performance"}
PARALLEL_TESTS=${PARALLEL_TESTS:-"true"}
GENERATE_REPORT=${GENERATE_REPORT:-"true"}
CLEANUP_AFTER=${CLEANUP_AFTER:-"true"}
VERBOSE=${VERBOSE:-"false"}

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🧪 Enterprise Diagram Automation - Phase 3 Testing${NC}"
echo "========================================================"
echo "Project root: $PROJECT_ROOT"
echo "Test suites: $TEST_SUITES"
echo "Parallel execution: $PARALLEL_TESTS"
echo "Generate report: $GENERATE_REPORT"
echo ""

# Create results directory
mkdir -p "$RESULTS_DIR"
mkdir -p "$RESULTS_DIR/unit"
mkdir -p "$RESULTS_DIR/integration"
mkdir -p "$RESULTS_DIR/performance"

# Initialize test tracking
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
SKIPPED_TESTS=0
START_TIME=$(date +%s)

# Function to log test results
log_test() {
    local test_name="$1"
    local status="$2"
    local duration="$3"
    local details="$4"
    
    echo "$(date -u +%Y-%m-%dT%H:%M:%SZ)|$test_name|$status|$duration|$details" >> "$RESULTS_DIR/test_log.csv"
    
    case "$status" in
        "PASS")
            echo -e "${GREEN}✅ $test_name${NC} (${duration}s)"
            ((PASSED_TESTS++))
            ;;
        "FAIL")
            echo -e "${RED}❌ $test_name${NC} (${duration}s)"
            echo -e "${RED}   Details: $details${NC}"
            ((FAILED_TESTS++))
            ;;
        "SKIP")
            echo -e "${YELLOW}⏭️ $test_name${NC} - $details"
            ((SKIPPED_TESTS++))
            ;;
    esac
    ((TOTAL_TESTS++))
}

# Function to run unit tests
run_unit_tests() {
    echo -e "${BLUE}📋 Running Unit Tests${NC}"
    echo "========================"
    
    local unit_tests=(
        "test_analyze_repository_script"
        "test_generate_c4_script"
        "test_generate_uml_script"
        "test_generate_erd_script"
        "test_generate_dependencies_script"
        "test_generate_infrastructure_script"
        "test_render_images_script"
        "test_docker_containers"
    )
    
    for test in "${unit_tests[@]}"; do
        if [ -f "$TEST_DIR/unit/$test.sh" ]; then
            local test_start=$(date +%s)
            
            if bash "$TEST_DIR/unit/$test.sh" > "$RESULTS_DIR/unit/$test.log" 2>&1; then
                local test_end=$(date +%s)
                local duration=$((test_end - test_start))
                log_test "$test" "PASS" "$duration" ""
            else
                local test_end=$(date +%s)
                local duration=$((test_end - test_start))
                local error_details=$(tail -n 3 "$RESULTS_DIR/unit/$test.log" | tr '\n' ' ')
                log_test "$test" "FAIL" "$duration" "$error_details"
            fi
        else
            log_test "$test" "SKIP" "0" "Test file not found"
        fi
    done
}

# Function to run integration tests
run_integration_tests() {
    echo -e "${BLUE}🔗 Running Integration Tests${NC}"
    echo "============================="
    
    local integration_tests=(
        "test_end_to_end_pipeline"
        "test_github_actions_workflow"
        "test_cross_component_communication"
        "test_sample_repository_processing"
        "test_docker_compose_stack"
        "test_multi_language_support"
        "test_framework_detection"
    )
    
    for test in "${integration_tests[@]}"; do
        if [ -f "$TEST_DIR/integration/$test.sh" ]; then
            local test_start=$(date +%s)
            
            if bash "$TEST_DIR/integration/$test.sh" > "$RESULTS_DIR/integration/$test.log" 2>&1; then
                local test_end=$(date +%s)
                local duration=$((test_end - test_start))
                log_test "$test" "PASS" "$duration" ""
            else
                local test_end=$(date +%s)
                local duration=$((test_end - test_start))
                local error_details=$(tail -n 3 "$RESULTS_DIR/integration/$test.log" | tr '\n' ' ')
                log_test "$test" "FAIL" "$duration" "$error_details"
            fi
        else
            log_test "$test" "SKIP" "0" "Test file not found"
        fi
    done
}

# Function to run performance tests
run_performance_tests() {
    echo -e "${BLUE}⚡ Running Performance Tests${NC}"
    echo "============================="
    
    local performance_tests=(
        "test_large_repository_analysis"
        "test_concurrent_diagram_generation"
        "test_memory_usage_profiling"
        "test_cpu_usage_profiling"
        "test_scalability_limits"
        "test_rendering_performance"
    )
    
    for test in "${performance_tests[@]}"; do
        if [ -f "$TEST_DIR/performance/$test.sh" ]; then
            local test_start=$(date +%s)
            
            if bash "$TEST_DIR/performance/$test.sh" > "$RESULTS_DIR/performance/$test.log" 2>&1; then
                local test_end=$(date +%s)
                local duration=$((test_end - test_start))
                log_test "$test" "PASS" "$duration" ""
            else
                local test_end=$(date +%s)
                local duration=$((test_end - test_start))
                local error_details=$(tail -n 3 "$RESULTS_DIR/performance/$test.log" | tr '\n' ' ')
                log_test "$test" "FAIL" "$duration" "$error_details"
            fi
        else
            log_test "$test" "SKIP" "0" "Test file not found"
        fi
    done
}

# Function to validate test environment
validate_environment() {
    echo -e "${BLUE}🔍 Validating Test Environment${NC}"
    echo "================================"
    
    local env_checks=(
        "docker:Docker Engine"
        "java:Java Runtime"
        "python3:Python 3"
        "node:Node.js"
        "git:Git"
        "bash:Bash Shell"
    )
    
    local env_valid=true
    
    for check in "${env_checks[@]}"; do
        local cmd="${check%%:*}"
        local name="${check##*:}"
        
        if command -v "$cmd" >/dev/null 2>&1; then
            echo -e "${GREEN}✅ $name available${NC}"
        else
            echo -e "${RED}❌ $name not found${NC}"
            env_valid=false
        fi
    done
    
    # Check Docker daemon
    if docker info >/dev/null 2>&1; then
        echo -e "${GREEN}✅ Docker daemon running${NC}"
    else
        echo -e "${RED}❌ Docker daemon not running${NC}"
        env_valid=false
    fi
    
    # Check script permissions
    for script in "$SCRIPTS_DIR"/*.sh; do
        if [ -x "$script" ]; then
            echo -e "${GREEN}✅ $(basename "$script") executable${NC}"
        else
            echo -e "${YELLOW}⚠️ $(basename "$script") not executable - fixing${NC}"
            chmod +x "$script"
        fi
    done
    
    if [ "$env_valid" != "true" ]; then
        echo -e "${RED}❌ Environment validation failed${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}✅ Environment validation passed${NC}"
    echo ""
}

# Function to generate test report
generate_report() {
    if [ "$GENERATE_REPORT" != "true" ]; then
        return 0
    fi
    
    echo -e "${BLUE}📊 Generating Test Report${NC}"
    echo "=========================="
    
    local end_time=$(date +%s)
    local total_duration=$((end_time - START_TIME))
    local success_rate=0
    
    if [ $TOTAL_TESTS -gt 0 ]; then
        success_rate=$((PASSED_TESTS * 100 / TOTAL_TESTS))
    fi
    
    # Generate HTML report
    cat > "$RESULTS_DIR/test_report.html" << EOF
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Enterprise Diagram Automation - Test Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; background-color: #f5f5f5; }
        .container { max-width: 1200px; margin: 0 auto; background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        .header { text-align: center; margin-bottom: 30px; }
        .metrics { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 20px; margin-bottom: 30px; }
        .metric { background: #f8f9fa; padding: 20px; border-radius: 8px; text-align: center; }
        .metric-value { font-size: 2em; font-weight: bold; margin-bottom: 5px; }
        .passed { color: #28a745; }
        .failed { color: #dc3545; }
        .skipped { color: #ffc107; }
        .test-details { margin-top: 30px; }
        .test-suite { margin-bottom: 30px; }
        .test-suite h3 { background: #007bff; color: white; padding: 10px; margin: 0; border-radius: 4px 4px 0 0; }
        .test-list { background: white; border: 1px solid #dee2e6; border-radius: 0 0 4px 4px; }
        .test-item { padding: 10px 15px; border-bottom: 1px solid #dee2e6; display: flex; justify-content: space-between; }
        .test-item:last-child { border-bottom: none; }
        .test-status { font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🧪 Enterprise Diagram Automation</h1>
            <h2>Phase 3 Integration Testing Report</h2>
            <p>Generated on: $(date -u)</p>
        </div>
        
        <div class="metrics">
            <div class="metric">
                <div class="metric-value">$TOTAL_TESTS</div>
                <div>Total Tests</div>
            </div>
            <div class="metric">
                <div class="metric-value passed">$PASSED_TESTS</div>
                <div>Passed</div>
            </div>
            <div class="metric">
                <div class="metric-value failed">$FAILED_TESTS</div>
                <div>Failed</div>
            </div>
            <div class="metric">
                <div class="metric-value skipped">$SKIPPED_TESTS</div>
                <div>Skipped</div>
            </div>
            <div class="metric">
                <div class="metric-value">$success_rate%</div>
                <div>Success Rate</div>
            </div>
            <div class="metric">
                <div class="metric-value">${total_duration}s</div>
                <div>Total Duration</div>
            </div>
        </div>
        
        <div class="test-details">
            <h2>Test Execution Details</h2>
EOF

    # Add test results by suite
    if echo "$TEST_SUITES" | grep -q "unit"; then
        echo "<div class=\"test-suite\"><h3>Unit Tests</h3><div class=\"test-list\">" >> "$RESULTS_DIR/test_report.html"
        
        if [ -f "$RESULTS_DIR/test_log.csv" ]; then
            grep "test_.*_script\|test_docker_containers" "$RESULTS_DIR/test_log.csv" | while IFS='|' read -r timestamp name status duration details; do
                local status_class="passed"
                [ "$status" = "FAIL" ] && status_class="failed"
                [ "$status" = "SKIP" ] && status_class="skipped"
                
                echo "<div class=\"test-item\"><span>$name</span><span class=\"test-status $status_class\">$status (${duration}s)</span></div>" >> "$RESULTS_DIR/test_report.html"
            done
        fi
        
        echo "</div></div>" >> "$RESULTS_DIR/test_report.html"
    fi
    
    # Close HTML
    cat >> "$RESULTS_DIR/test_report.html" << EOF
        </div>
    </div>
</body>
</html>
EOF

    # Generate markdown summary
    cat > "$RESULTS_DIR/test_summary.md" << EOF
# Test Execution Summary

**Date**: $(date -u)  
**Duration**: ${total_duration} seconds  
**Success Rate**: $success_rate%

## Results

- **Total Tests**: $TOTAL_TESTS
- **Passed**: $PASSED_TESTS ✅
- **Failed**: $FAILED_TESTS ❌
- **Skipped**: $SKIPPED_TESTS ⏭️

## Test Suites Executed

$TEST_SUITES

## Next Steps

$([ $FAILED_TESTS -gt 0 ] && echo "- 🔧 Address failed tests before proceeding" || echo "- ✅ All tests passed - ready for Phase 4")
$([ $SKIPPED_TESTS -gt 0 ] && echo "- 📝 Implement skipped test cases")
EOF

    echo -e "${GREEN}✅ Test report generated${NC}"
    echo "📄 HTML Report: $RESULTS_DIR/test_report.html"
    echo "📝 Summary: $RESULTS_DIR/test_summary.md"
}

# Function to cleanup test artifacts
cleanup_test_artifacts() {
    if [ "$CLEANUP_AFTER" != "true" ]; then
        return 0
    fi
    
    echo -e "${BLUE}🧹 Cleaning up test artifacts${NC}"
    
    # Remove temporary test files
    find "$TEST_DIR" -name "*.tmp" -delete 2>/dev/null || true
    find "$TEST_DIR" -name "*.log.backup" -delete 2>/dev/null || true
    
    # Clean up Docker test containers
    docker container prune -f >/dev/null 2>&1 || true
    docker image prune -f >/dev/null 2>&1 || true
    
    echo -e "${GREEN}✅ Cleanup completed${NC}"
}

# Main execution
main() {
    # Initialize CSV log
    echo "timestamp,test_name,status,duration,details" > "$RESULTS_DIR/test_log.csv"
    
    # Validate environment
    validate_environment
    
    # Run test suites
    IFS=',' read -ra SUITE_ARRAY <<< "$TEST_SUITES"
    for suite in "${SUITE_ARRAY[@]}"; do
        suite=$(echo "$suite" | xargs) # trim whitespace
        
        case "$suite" in
            "unit")
                run_unit_tests
                ;;
            "integration")
                run_integration_tests
                ;;
            "performance")
                run_performance_tests
                ;;
            *)
                echo -e "${YELLOW}⚠️ Unknown test suite: $suite${NC}"
                ;;
        esac
        echo ""
    done
    
    # Generate report
    generate_report
    
    # Cleanup
    cleanup_test_artifacts
    
    # Final summary
    echo -e "${BLUE}📊 Final Test Summary${NC}"
    echo "======================="
    echo "Total tests executed: $TOTAL_TESTS"
    echo -e "Passed: ${GREEN}$PASSED_TESTS${NC}"
    echo -e "Failed: ${RED}$FAILED_TESTS${NC}"
    echo -e "Skipped: ${YELLOW}$SKIPPED_TESTS${NC}"
    echo "Success rate: $((PASSED_TESTS * 100 / TOTAL_TESTS))%"
    echo "Total duration: $(($(date +%s) - START_TIME)) seconds"
    
    # Exit with appropriate code
    if [ $FAILED_TESTS -gt 0 ]; then
        echo -e "${RED}❌ Some tests failed${NC}"
        exit 1
    else
        echo -e "${GREEN}✅ All tests passed successfully${NC}"
        exit 0
    fi
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --suites=*)
            TEST_SUITES="${1#*=}"
            shift
            ;;
        --parallel)
            PARALLEL_TESTS="true"
            shift
            ;;
        --sequential)
            PARALLEL_TESTS="false"
            shift
            ;;
        --no-report)
            GENERATE_REPORT="false"
            shift
            ;;
        --no-cleanup)
            CLEANUP_AFTER="false"
            shift
            ;;
        --verbose)
            VERBOSE="true"
            shift
            ;;
        --help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  --suites=SUITES     Comma-separated test suites (unit,integration,performance)"
            echo "  --parallel          Run tests in parallel (default)"
            echo "  --sequential        Run tests sequentially"
            echo "  --no-report         Skip report generation"
            echo "  --no-cleanup        Skip cleanup after tests"
            echo "  --verbose           Enable verbose output"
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
