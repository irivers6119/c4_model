#!/bin/bash

# Docker Build and Test Script
# Builds all Docker images for the diagram generation pipeline

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCKER_DIR="$PROJECT_ROOT/docker"
REGISTRY=${REGISTRY:-"ghcr.io/enterprise"}
VERSION=${VERSION:-"latest"}
SKIP_TESTS=${SKIP_TESTS:-"false"}
PARALLEL_BUILDS=${PARALLEL_BUILDS:-"true"}

echo "🐳 Starting Docker build and test pipeline..."
echo "Project root: $PROJECT_ROOT"
echo "Docker directory: $DOCKER_DIR"
echo "Registry: $REGISTRY"
echo "Version: $VERSION"
echo "Skip tests: $SKIP_TESTS"
echo "Parallel builds: $PARALLEL_BUILDS"

# Define build order (dependency-aware)
IMAGES=(
    "analyzer"
    "c4-generator"
    "uml-generator"
    "erd-generator"
    "dependency-mapper"
    "infrastructure-generator"
    "renderer"
)

# Function to build a single image
build_image() {
    local image_name="$1"
    local dockerfile_path="$DOCKER_DIR/$image_name/Dockerfile"
    local tag="$REGISTRY/diagram-$image_name:$VERSION"
    
    echo "🔨 Building $image_name..."
    
    if [ ! -f "$dockerfile_path" ]; then
        echo "❌ Dockerfile not found: $dockerfile_path"
        return 1
    fi
    
    # Copy scripts to build context
    local build_context="$DOCKER_DIR/$image_name"
    mkdir -p "$build_context/scripts"
    
    case "$image_name" in
        "analyzer")
            cp "$PROJECT_ROOT/scripts/analyze-repository.sh" "$build_context/scripts/"
            ;;
        "c4-generator")
            cp "$PROJECT_ROOT/scripts/generate-c4.sh" "$build_context/scripts/"
            ;;
        "uml-generator")
            cp "$PROJECT_ROOT/scripts/generate-uml.sh" "$build_context/scripts/"
            ;;
        "erd-generator")
            cp "$PROJECT_ROOT/scripts/generate-erd.sh" "$build_context/scripts/"
            ;;
        "dependency-mapper")
            cp "$PROJECT_ROOT/scripts/generate-dependencies.sh" "$build_context/scripts/"
            ;;
        "infrastructure-generator")
            cp "$PROJECT_ROOT/scripts/generate-infrastructure.sh" "$build_context/scripts/"
            ;;
        "renderer")
            cp "$PROJECT_ROOT/scripts/render-images.sh" "$build_context/scripts/"
            ;;
    esac
    
    # Build the image
    docker build \
        --build-arg VERSION="$VERSION" \
        --build-arg BUILD_DATE="$(date -u +'%Y-%m-%dT%H:%M:%SZ')" \
        --build-arg VCS_REF="$(git rev-parse --short HEAD 2>/dev/null || echo 'unknown')" \
        --tag "$tag" \
        --file "$dockerfile_path" \
        "$build_context" || {
            echo "❌ Failed to build $image_name"
            return 1
        }
    
    echo "✅ Built $image_name successfully: $tag"
    
    # Clean up build context
    rm -rf "$build_context/scripts"
    
    return 0
}

# Function to test a single image
test_image() {
    local image_name="$1"
    local tag="$REGISTRY/diagram-$image_name:$VERSION"
    
    echo "🧪 Testing $image_name..."
    
    # Create test workspace
    local test_workspace="/tmp/test-$image_name-$$"
    mkdir -p "$test_workspace"
    
    # Create sample test files based on image type
    case "$image_name" in
        "analyzer")
            # Create sample files for analysis
            mkdir -p "$test_workspace/src/main/java"
            echo "public class TestClass { }" > "$test_workspace/src/main/java/TestClass.java"
            echo '{"name": "test", "dependencies": {}}' > "$test_workspace/package.json"
            ;;
        "c4-generator")
            # Create sample analysis output
            echo "REPO_TYPE=application" > "$test_workspace/.analysis-results"
            echo "LANGUAGES=java,javascript" >> "$test_workspace/.analysis-results"
            ;;
        "uml-generator")
            # Create sample Java classes
            mkdir -p "$test_workspace/src"
            echo "public class User { private String name; }" > "$test_workspace/src/User.java"
            ;;
        "erd-generator")
            # Create sample SQL schema
            echo "CREATE TABLE users (id INT PRIMARY KEY, name VARCHAR(100));" > "$test_workspace/schema.sql"
            ;;
        "dependency-mapper")
            # Create sample package.json
            echo '{"dependencies": {"express": "^4.18.0"}}' > "$test_workspace/package.json"
            ;;
        "infrastructure-generator")
            # Create sample Terraform file
            echo 'resource "aws_instance" "test" { instance_type = "t2.micro" }' > "$test_workspace/main.tf"
            ;;
        "renderer")
            # Create sample PlantUML file
            mkdir -p "$test_workspace/docs/diagrams"
            echo -e "@startuml\nAlice -> Bob: Hello\n@enduml" > "$test_workspace/docs/diagrams/test.puml"
            ;;
    esac
    
    # Run the container
    local exit_code=0
    docker run \
        --rm \
        --volume "$test_workspace:/workspace" \
        --env INPUT_INPUT_PATH="/workspace" \
        "$tag" || exit_code=$?
    
    # Clean up
    rm -rf "$test_workspace"
    
    if [ $exit_code -eq 0 ]; then
        echo "✅ Test passed for $image_name"
        return 0
    else
        echo "❌ Test failed for $image_name (exit code: $exit_code)"
        return 1
    fi
}

# Function to build images in parallel
build_parallel() {
    local pids=()
    local failed_builds=()
    
    for image in "${IMAGES[@]}"; do
        build_image "$image" &
        pids+=($!)
    done
    
    # Wait for all builds to complete
    for i in "${!pids[@]}"; do
        local pid=${pids[$i]}
        local image=${IMAGES[$i]}
        
        if wait $pid; then
            echo "✅ Parallel build completed: $image"
        else
            echo "❌ Parallel build failed: $image"
            failed_builds+=("$image")
        fi
    done
    
    if [ ${#failed_builds[@]} -gt 0 ]; then
        echo "❌ Failed builds: ${failed_builds[*]}"
        return 1
    fi
    
    return 0
}

# Function to build images sequentially
build_sequential() {
    local failed_builds=()
    
    for image in "${IMAGES[@]}"; do
        if ! build_image "$image"; then
            failed_builds+=("$image")
        fi
    done
    
    if [ ${#failed_builds[@]} -gt 0 ]; then
        echo "❌ Failed builds: ${failed_builds[*]}"
        return 1
    fi
    
    return 0
}

# Function to test all images
test_all_images() {
    local failed_tests=()
    
    for image in "${IMAGES[@]}"; do
        if ! test_image "$image"; then
            failed_tests+=("$image")
        fi
    done
    
    if [ ${#failed_tests[@]} -gt 0 ]; then
        echo "❌ Failed tests: ${failed_tests[*]}"
        return 1
    fi
    
    return 0
}

# Function to push images
push_images() {
    echo "📤 Pushing images to registry..."
    
    local failed_pushes=()
    
    for image in "${IMAGES[@]}"; do
        local tag="$REGISTRY/diagram-$image:$VERSION"
        
        echo "📤 Pushing $tag..."
        if docker push "$tag"; then
            echo "✅ Pushed $tag"
        else
            echo "❌ Failed to push $tag"
            failed_pushes+=("$image")
        fi
    done
    
    if [ ${#failed_pushes[@]} -gt 0 ]; then
        echo "❌ Failed pushes: ${failed_pushes[*]}"
        return 1
    fi
    
    echo "✅ All images pushed successfully"
    return 0
}

# Function to create multi-architecture builds
build_multiarch() {
    echo "🏗️ Building multi-architecture images..."
    
    # Check if buildx is available
    if ! docker buildx version >/dev/null 2>&1; then
        echo "❌ Docker buildx is required for multi-architecture builds"
        return 1
    fi
    
    # Create builder if it doesn't exist
    if ! docker buildx inspect multiarch-builder >/dev/null 2>&1; then
        docker buildx create --name multiarch-builder --use
    fi
    
    for image in "${IMAGES[@]}"; do
        local dockerfile_path="$DOCKER_DIR/$image/Dockerfile"
        local tag="$REGISTRY/diagram-$image:$VERSION"
        local build_context="$DOCKER_DIR/$image"
        
        echo "🏗️ Building multi-arch $image..."
        
        # Copy scripts
        mkdir -p "$build_context/scripts"
        case "$image" in
            "analyzer") cp "$PROJECT_ROOT/scripts/analyze-repository.sh" "$build_context/scripts/" ;;
            "c4-generator") cp "$PROJECT_ROOT/scripts/generate-c4.sh" "$build_context/scripts/" ;;
            "uml-generator") cp "$PROJECT_ROOT/scripts/generate-uml.sh" "$build_context/scripts/" ;;
            "erd-generator") cp "$PROJECT_ROOT/scripts/generate-erd.sh" "$build_context/scripts/" ;;
            "dependency-mapper") cp "$PROJECT_ROOT/scripts/generate-dependencies.sh" "$build_context/scripts/" ;;
            "infrastructure-generator") cp "$PROJECT_ROOT/scripts/generate-infrastructure.sh" "$build_context/scripts/" ;;
            "renderer") cp "$PROJECT_ROOT/scripts/render-images.sh" "$build_context/scripts/" ;;
        esac
        
        docker buildx build \
            --platform linux/amd64,linux/arm64 \
            --build-arg VERSION="$VERSION" \
            --build-arg BUILD_DATE="$(date -u +'%Y-%m-%dT%H:%M:%SZ')" \
            --build-arg VCS_REF="$(git rev-parse --short HEAD 2>/dev/null || echo 'unknown')" \
            --tag "$tag" \
            --file "$dockerfile_path" \
            --push \
            "$build_context" || {
                echo "❌ Failed to build multi-arch $image"
                rm -rf "$build_context/scripts"
                return 1
            }
        
        # Clean up
        rm -rf "$build_context/scripts"
        
        echo "✅ Built multi-arch $image: $tag"
    done
    
    return 0
}

# Function to clean up old images
cleanup_images() {
    echo "🧹 Cleaning up old images..."
    
    # Remove dangling images
    docker image prune -f
    
    # Remove old versions (keep latest 3)
    for image in "${IMAGES[@]}"; do
        local image_pattern="$REGISTRY/diagram-$image"
        local old_images=$(docker images --format "table {{.Repository}}:{{.Tag}}" | grep "$image_pattern" | grep -v "latest" | sort -V | head -n -3)
        
        if [ -n "$old_images" ]; then
            echo "🗑️ Removing old images for $image:"
            echo "$old_images" | while read -r old_image; do
                echo "  Removing: $old_image"
                docker rmi "$old_image" 2>/dev/null || true
            done
        fi
    done
    
    echo "✅ Cleanup completed"
}

# Function to create image manifest
create_manifest() {
    echo "📋 Creating image manifest..."
    
    local manifest_file="$PROJECT_ROOT/IMAGE_MANIFEST.md"
    
    cat > "$manifest_file" << EOF
# Docker Image Manifest

Generated on: $(date -u)
Version: $VERSION
Registry: $REGISTRY

## Available Images

EOF

    for image in "${IMAGES[@]}"; do
        local tag="$REGISTRY/diagram-$image:$VERSION"
        local size=$(docker images --format "table {{.Size}}" "$tag" 2>/dev/null | tail -n 1 || echo "Unknown")
        
        cat >> "$manifest_file" << EOF
### $image

- **Image**: \`$tag\`
- **Size**: $size
- **Purpose**: $(get_image_description "$image")
- **Health Check**: $(docker inspect "$tag" --format='{{.Config.Healthcheck}}' 2>/dev/null | grep -q "Test" && echo "✅ Enabled" || echo "❌ Disabled")

EOF
    done
    
    cat >> "$manifest_file" << EOF
## Build Information

- **Build Date**: $(date -u +'%Y-%m-%dT%H:%M:%SZ')
- **Git Commit**: $(git rev-parse --short HEAD 2>/dev/null || echo 'unknown')
- **Docker Version**: $(docker version --format '{{.Server.Version}}')
- **Platform**: $(docker version --format '{{.Server.Os}}/{{.Server.Arch}}')

## Usage

\`\`\`bash
# Pull all images
$(for image in "${IMAGES[@]}"; do echo "docker pull $REGISTRY/diagram-$image:$VERSION"; done)

# Run individual generators
$(for image in "${IMAGES[@]}"; do echo "docker run --rm -v \$(pwd):/workspace $REGISTRY/diagram-$image:$VERSION"; done)
\`\`\`

## Multi-Architecture Support

All images are built for:
- linux/amd64
- linux/arm64

## Security

- All images run as non-root user where possible
- Regular security updates applied
- Minimal attack surface with only required dependencies
EOF

    echo "✅ Image manifest created: $manifest_file"
}

# Function to get image description
get_image_description() {
    case "$1" in
        "analyzer") echo "Repository analysis and classification" ;;
        "c4-generator") echo "C4 architecture diagram generation" ;;
        "uml-generator") echo "UML class and sequence diagram generation" ;;
        "erd-generator") echo "Entity relationship diagram generation" ;;
        "dependency-mapper") echo "Package dependency mapping and visualization" ;;
        "infrastructure-generator") echo "Infrastructure as Code diagram generation" ;;
        "renderer") echo "Diagram rendering to multiple image formats" ;;
        *) echo "Diagram generation component" ;;
    esac
}

# Main execution
echo "🚀 Starting Docker pipeline..."

# Check prerequisites
if ! command -v docker >/dev/null 2>&1; then
    echo "❌ Docker is required but not installed"
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "❌ Docker daemon is not running"
    exit 1
fi

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --parallel)
            PARALLEL_BUILDS="true"
            shift
            ;;
        --sequential)
            PARALLEL_BUILDS="false"
            shift
            ;;
        --skip-tests)
            SKIP_TESTS="true"
            shift
            ;;
        --multiarch)
            MULTIARCH="true"
            shift
            ;;
        --push)
            PUSH_IMAGES="true"
            shift
            ;;
        --cleanup)
            CLEANUP_ONLY="true"
            shift
            ;;
        --registry=*)
            REGISTRY="${1#*=}"
            shift
            ;;
        --version=*)
            VERSION="${1#*=}"
            shift
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Execute cleanup only if requested
if [ "$CLEANUP_ONLY" = "true" ]; then
    cleanup_images
    exit 0
fi

# Build images
if [ "$MULTIARCH" = "true" ]; then
    build_multiarch
elif [ "$PARALLEL_BUILDS" = "true" ]; then
    build_parallel
else
    build_sequential
fi

# Test images
if [ "$SKIP_TESTS" != "true" ]; then
    test_all_images
else
    echo "⏭️ Skipping tests as requested"
fi

# Push images if requested
if [ "$PUSH_IMAGES" = "true" ]; then
    push_images
fi

# Create manifest
create_manifest

# Cleanup old images
cleanup_images

echo ""
echo "✅ Docker pipeline completed successfully!"
echo "📊 Built images:"
for image in "${IMAGES[@]}"; do
    echo "  - $REGISTRY/diagram-$image:$VERSION"
done
echo ""
echo "🎯 Next steps:"
echo "  1. Test the complete pipeline with: docker-compose up"
echo "  2. Push to registry with: ./build-docker.sh --push"
echo "  3. Deploy to GitHub Actions"
