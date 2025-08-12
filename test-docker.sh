#!/bin/bash

# Docker Image Test Script
# Tests the diagram generator Docker image locally before publishing

set -e

echo "🐳 Testing Docker Image for Diagram Generator"
echo "============================================="

# Build the image
echo "📦 Building Docker image..."
docker build -t diagram-generator-test .

# Create test output directory
mkdir -p ./docker-test-output

echo ""
echo "🧪 Running Tests..."
echo "==================="

# Test 1: Java Spring Boot
echo "🔍 Test 1: Java Spring Boot project"
docker run --rm \
  -v "$(pwd)/test/sample-repos/java-spring-boot:/workspace" \
  -v "$(pwd)/docker-test-output/java:/workspace/output" \
  -e INPUT_PATH="/workspace" \
  -e OUTPUT_PATH="/workspace/output" \
  -e DIAGRAM_TYPES="c4,uml" \
  -e OUTPUT_FORMATS="none" \
  diagram-generator-test

echo "✅ Java Spring Boot test completed"
echo ""

# Test 2: Python FastAPI
echo "🔍 Test 2: Python FastAPI project"
docker run --rm \
  -v "$(pwd)/test/sample-repos/python-fastapi-openai:/workspace" \
  -v "$(pwd)/docker-test-output/python:/workspace/output" \
  -e INPUT_PATH="/workspace" \
  -e OUTPUT_PATH="/workspace/output" \
  -e DIAGRAM_TYPES="c4,uml" \
  -e OUTPUT_FORMATS="none" \
  diagram-generator-test

echo "✅ Python FastAPI test completed"
echo ""

# Test 3: TypeScript project
echo "🔍 Test 3: TypeScript project"
docker run --rm \
  -v "$(pwd)/test/sample-repos/typescript-mobile-bff:/workspace" \
  -v "$(pwd)/docker-test-output/typescript:/workspace/output" \
  -e INPUT_PATH="/workspace" \
  -e OUTPUT_PATH="/workspace/output" \
  -e DIAGRAM_TYPES="c4" \
  -e OUTPUT_FORMATS="none" \
  diagram-generator-test

echo "✅ TypeScript test completed"
echo ""

# Validate results
echo "🔍 Validating Results..."
echo "========================"

for lang in java python typescript; do
  echo "Checking $lang results..."
  
  if [ -f "./docker-test-output/$lang/analysis/analysis.json" ]; then
    echo "  ✅ Analysis completed"
    cat "./docker-test-output/$lang/analysis/analysis.json" | jq -r '.repository.type + " - " + (.repository.languages | join(","))'
  else
    echo "  ❌ Analysis failed"
    exit 1
  fi
  
  puml_count=$(find "./docker-test-output/$lang" -name "*.puml" | wc -l | xargs)
  if [ "$puml_count" -gt 0 ]; then
    echo "  ✅ Generated $puml_count diagram files"
  else
    echo "  ❌ No diagrams generated"
    exit 1
  fi
  echo ""
done

echo "🎉 All Docker tests passed!"
echo ""
echo "📊 Summary:"
echo "==========="
echo "Java diagrams:      $(find ./docker-test-output/java -name "*.puml" | wc -l | xargs)"
echo "Python diagrams:    $(find ./docker-test-output/python -name "*.puml" | wc -l | xargs)"
echo "TypeScript diagrams: $(find ./docker-test-output/typescript -name "*.puml" | wc -l | xargs)"
echo ""

# Test with docker-compose
echo "🔧 Testing Docker Compose..."
echo "============================="

cat > docker-compose.test.yml << EOF
version: '3.8'
services:
  test-generator:
    image: diagram-generator-test
    volumes:
      - ./test/sample-repos/java-spring-boot:/workspace
      - ./docker-test-output/compose:/workspace/output
    environment:
      - INPUT_PATH=/workspace
      - OUTPUT_PATH=/workspace/output
      - DIAGRAM_TYPES=c4
      - OUTPUT_FORMATS=none
EOF

docker-compose -f docker-compose.test.yml up --abort-on-container-exit

if [ -f "./docker-test-output/compose/analysis/analysis.json" ]; then
  echo "✅ Docker Compose test passed"
else
  echo "❌ Docker Compose test failed"
  exit 1
fi

# Cleanup
docker-compose -f docker-compose.test.yml down
rm docker-compose.test.yml

echo ""
echo "🚀 Docker image is ready for publishing!"
echo ""
echo "Next steps:"
echo "1. Set up Docker Hub secrets in GitHub:"
echo "   - DOCKERHUB_USERNAME: your Docker Hub username"
echo "   - DOCKERHUB_TOKEN: your Docker Hub access token"
echo ""
echo "2. Push to GitHub to trigger automatic publishing:"
echo "   git add ."
echo "   git commit -m 'Add Docker Hub publishing workflow'"
echo "   git push"
echo ""
echo "3. The image will be published to: docker.io/irivers6119/diagram-generator"
