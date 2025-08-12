#!/bin/bash

# Manual Docker Hub Authentication Test
# Run this locally to test your Docker Hub credentials

set -e

echo "🔐 Docker Hub Authentication Test"
echo "================================="

# Check if credentials are provided
if [ -z "$DOCKERHUB_USERNAME" ] || [ -z "$DOCKERHUB_TOKEN" ]; then
    echo "❌ Missing credentials!"
    echo ""
    echo "Please set your Docker Hub credentials:"
    echo "export DOCKERHUB_USERNAME='your-username'"
    echo "export DOCKERHUB_TOKEN='your-access-token'"
    echo ""
    echo "To create an access token:"
    echo "1. Go to https://hub.docker.com/settings/security"
    echo "2. Create a new access token with Read, Write, Delete permissions"
    echo "3. Copy the token and use it as DOCKERHUB_TOKEN"
    exit 1
fi

echo "Username: $DOCKERHUB_USERNAME"
echo "Token: [HIDDEN for security]"
echo ""

# Test authentication
echo "🔍 Testing Docker Hub login..."
if echo "$DOCKERHUB_TOKEN" | docker login docker.io -u "$DOCKERHUB_USERNAME" --password-stdin; then
    echo "✅ Docker Hub authentication successful!"
    
    # Test repository access
    echo ""
    echo "🔍 Testing repository access..."
    
    # Check if repository exists
    if docker pull $DOCKERHUB_USERNAME/diagram-generator:latest 2>/dev/null; then
        echo "✅ Repository exists and is accessible"
        docker rmi $DOCKERHUB_USERNAME/diagram-generator:latest 2>/dev/null || true
    else
        echo "⚠️  Repository doesn't exist or is empty (this is normal for first-time setup)"
        echo "The repository will be created automatically when you first push an image"
    fi
    
    # Logout for security
    docker logout docker.io
    echo ""
    echo "✅ All tests passed! Your Docker Hub setup is ready."
    echo ""
    echo "Next steps:"
    echo "1. Add these secrets to your GitHub repository:"
    echo "   - DOCKERHUB_USERNAME: $DOCKERHUB_USERNAME"
    echo "   - DOCKERHUB_TOKEN: [your access token]"
    echo "2. Push your changes to trigger the Docker build workflow"
    
else
    echo "❌ Docker Hub authentication failed!"
    echo ""
    echo "Possible issues:"
    echo "• Wrong username or token"
    echo "• Token doesn't have Write permissions"
    echo "• Token has expired"
    echo ""
    echo "Please verify your credentials and try again."
    exit 1
fi
