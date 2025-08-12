#!/bin/bash

# Docker Hub Setup Verification Script
# This script helpsecho "🐳 Docker Hub Repository Information:"
echo "------------------------------------"
echo "Registry: docker.io"
if [ -n "$DOCKERHUB_USERNAME" ]; then
    echo "Repository: $DOCKERHUB_USERNAME/diagram-generator"
    echo "Expected repository URL: https://hub.docker.com/r/$DOCKERHUB_USERNAME/diagram-generator"
else
    echo "Repository: <DOCKERHUB_USERNAME>/diagram-generator"
    echo "Expected repository URL: https://hub.docker.com/r/<DOCKERHUB_USERNAME>/diagram-generator"
fi
echo "Image Tags: latest, main, v*"
echo "" that Docker Hub publishing is correctly configured

set -e

echo "🔍 Docker Hub Setup Verification"
echo "================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to check if a secret exists (this can only be checked in GitHub Actions)
check_secret() {
    local secret_name="$1"
    if [ -n "${!secret_name}" ]; then
        echo -e "${GREEN}✅ $secret_name is set${NC}"
        return 0
    else
        echo -e "${RED}❌ $secret_name is NOT set${NC}"
        return 1
    fi
}

echo -e "\n📋 Required Secrets Check:"
echo "-------------------------"

# Check if running in GitHub Actions
if [ -n "$GITHUB_ACTIONS" ]; then
    echo "Running in GitHub Actions environment..."
    
    # Check required secrets
    secrets_ok=true
    check_secret "DOCKERHUB_USERNAME" || secrets_ok=false
    check_secret "DOCKERHUB_TOKEN" || secrets_ok=false
    
    if [ "$secrets_ok" = true ]; then
        echo -e "${GREEN}✅ All required secrets are configured${NC}"
    else
        echo -e "${RED}❌ Missing required secrets${NC}"
        echo -e "${YELLOW}Please set up the missing secrets in GitHub repository settings${NC}"
        exit 1
    fi
    
    # Test Docker Hub login
    echo -e "\n🔐 Testing Docker Hub Authentication:"
    echo "------------------------------------"
    if echo "$DOCKERHUB_TOKEN" | docker login docker.io -u "$DOCKERHUB_USERNAME" --password-stdin; then
        echo -e "${GREEN}✅ Docker Hub authentication successful${NC}"
        docker logout docker.io
    else
        echo -e "${RED}❌ Docker Hub authentication failed${NC}"
        echo -e "${YELLOW}Please verify your DOCKERHUB_USERNAME and DOCKERHUB_TOKEN${NC}"
        exit 1
    fi
    
else
    echo "Not running in GitHub Actions. This script is designed for CI/CD verification."
    echo -e "${YELLOW}To test locally, you need to set environment variables:${NC}"
    echo "export DOCKERHUB_USERNAME='your-username'"
    echo "export DOCKERHUB_TOKEN='your-token'"
    echo ""
    echo -e "${YELLOW}Required GitHub Repository Secrets:${NC}"
    echo "- DOCKERHUB_USERNAME: Your Docker Hub username"
    echo "- DOCKERHUB_TOKEN: Your Docker Hub access token"
fi

echo -e "\n🐳 Docker Hub Repository Information:"
echo "------------------------------------"
echo "Registry: docker.io"
echo "Repository: irivers6119/diagram-generator"
echo "Image Tags: latest, main, v*"
echo ""
echo "Expected repository URL: https://hub.docker.com/r/irivers6119/diagram-generator"

echo -e "\n📖 Setup Instructions:"
echo "----------------------"
echo "1. Create Docker Hub repository: https://hub.docker.com/repository/create"
echo "   - Repository name: diagram-generator"
echo "   - Visibility: Public"
echo ""
echo "2. Create Docker Hub access token:"
echo "   - Go to: https://hub.docker.com/settings/security"
echo "   - Create new token with Read, Write, Delete permissions"
echo ""
echo "3. Add GitHub repository secrets:"
echo "   - Go to: https://github.com/irivers6119/c4_model/settings/secrets/actions"
echo "   - Add DOCKERHUB_USERNAME and DOCKERHUB_TOKEN"

echo -e "\n🔍 Troubleshooting Common Issues:"
echo "--------------------------------"
echo "• 'repository does not exist': Create the Docker Hub repository first"
echo "• 'authorization failed': Check DOCKERHUB_USERNAME and DOCKERHUB_TOKEN"
echo "• 'insufficient_scope': Ensure token has Write permissions"
echo "• 'access denied': Verify repository name matches exactly"

echo -e "\n✅ Verification completed!"
