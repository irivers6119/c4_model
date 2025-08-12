#!/bin/bash

# Cleanup Verification Script
# This script verifies that all resources are properly cleaned up

set -e

echo "🔍 Starting cleanup verification..."

# Function to check if files exist
check_file_cleanup() {
    local file_pattern="$1"
    local description="$2"
    
    if ls $file_pattern 2>/dev/null; then
        echo "❌ $description files still exist:"
        ls -la $file_pattern
        return 1
    else
        echo "✅ $description files cleaned up"
        return 0
    fi
}

# Function to check directory size
check_directory_size() {
    local dir="$1"
    local max_size_mb="$2"
    local description="$3"
    
    if [ -d "$dir" ]; then
        local size_kb=$(du -sk "$dir" | cut -f1)
        local size_mb=$((size_kb / 1024))
        
        if [ $size_mb -gt $max_size_mb ]; then
            echo "⚠️  $description directory is larger than expected: ${size_mb}MB"
            echo "Contents (top 10 largest):"
            du -sh "$dir"/* 2>/dev/null | sort -hr | head -10
            return 1
        else
            echo "✅ $description directory size OK: ${size_mb}MB"
            return 0
        fi
    else
        echo "✅ $description directory doesn't exist (good)"
        return 0
    fi
}

# Function to check memory usage
check_memory() {
    echo "💾 Current memory usage:"
    free -h
    
    local available_mb=$(free -m | awk 'NR==2{printf "%d", $7}')
    if [ $available_mb -lt 100 ]; then
        echo "⚠️  Low available memory: ${available_mb}MB"
        return 1
    else
        echo "✅ Memory usage OK: ${available_mb}MB available"
        return 0
    fi
}

# Check for common temporary files
echo -e "\n🗂️  Checking temporary files..."
check_file_cleanup "/tmp/diagram-generator*" "Diagram generator"
check_file_cleanup "/tmp/plantuml*" "PlantUML"
check_file_cleanup "/tmp/mermaid*" "Mermaid"
check_file_cleanup "/tmp/chart-*" "Chart generator"

# Check directory sizes
echo -e "\n📁 Checking directory sizes..."
check_directory_size "/tmp" 500 "Temp directory"
check_directory_size "$HOME/.npm" 200 "NPM cache"
check_directory_size "$HOME/.cache" 300 "User cache"

# Check memory usage
echo -e "\n💾 Checking memory usage..."
check_memory

# Check Docker resources (if Docker is available)
echo -e "\n🐳 Checking Docker resources..."
if command -v docker &> /dev/null; then
    echo "Docker system status:"
    docker system df 2>/dev/null || echo "Docker not accessible or no resources to report"
    
    # Check for dangling images
    local dangling_images=$(docker images -f "dangling=true" -q 2>/dev/null | wc -l)
    if [ $dangling_images -gt 0 ]; then
        echo "⚠️  Found $dangling_images dangling Docker images"
    else
        echo "✅ No dangling Docker images"
    fi
else
    echo "Docker not available, skipping Docker checks"
fi

# Check disk space
echo -e "\n💿 Checking disk space..."
local available_space=$(df / | awk 'NR==2 {print $4}')
local available_gb=$((available_space / 1024 / 1024))

if [ $available_gb -lt 1 ]; then
    echo "⚠️  Low disk space: ${available_gb}GB available"
else
    echo "✅ Disk space OK: ${available_gb}GB available"
fi

echo -e "\n🏁 Cleanup verification completed!"
echo "Summary of current system state:"
echo "- Temp directory size: $(du -sh /tmp | cut -f1)"
echo "- Available memory: $(free -h | awk 'NR==2{print $7}')"
echo "- Available disk: ${available_gb}GB"

exit 0
