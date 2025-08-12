#!/bin/bash

# Performance Test: Large Repository Analysis
# Tests performance with large repositories

set -e

TEST_NAME="Large Repository Analysis Performance"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TEST_WORKSPACE="/tmp/test-perf-large-$$"

echo "🧪 Testing: $TEST_NAME"

# Create large test repository
create_large_repository() {
    echo "  Creating large test repository..."
    
    mkdir -p "$TEST_WORKSPACE/large-repo"
    cd "$TEST_WORKSPACE/large-repo"
    
    # Create directory structure
    for module in user order product payment notification; do
        mkdir -p "src/main/java/com/enterprise/$module"
        mkdir -p "src/main/java/com/enterprise/$module/controller"
        mkdir -p "src/main/java/com/enterprise/$module/service"
        mkdir -p "src/main/java/com/enterprise/$module/repository"
        mkdir -p "src/main/java/com/enterprise/$module/model"
        mkdir -p "src/main/java/com/enterprise/$module/dto"
    done
    
    # Generate many Java classes
    local file_count=0
    for module in user order product payment notification; do
        for component in controller service repository model dto; do
            for i in {1..20}; do
                cat > "src/main/java/com/enterprise/$module/$component/${module^}${component^}$i.java" << EOF
package com.enterprise.$module.$component;

import org.springframework.stereotype.*;
import javax.persistence.*;
import java.util.*;

/**
 * Generated class for performance testing
 * Module: $module, Component: $component, Index: $i
 */
@Component
public class ${module^}${component^}$i {
    
    @Autowired
    private ${module^}Service service;
    
    @Autowired
    private ${module^}Repository repository;
    
    private Long id;
    private String name;
    private Date createdAt;
    private boolean active;
    
    public ${module^}${component^}$i() {}
    
    public ${module^}${component^}$i(String name) {
        this.name = name;
        this.createdAt = new Date();
        this.active = true;
    }
    
    // Getters and setters
    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    
    public Date getCreatedAt() { return createdAt; }
    public void setCreatedAt(Date createdAt) { this.createdAt = createdAt; }
    
    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }
    
    // Business methods
    public void activate() { this.active = true; }
    public void deactivate() { this.active = false; }
    
    public void processData() {
        service.process(this);
        repository.save(this);
    }
    
    public List<${module^}${component^}$i> findRelated() {
        return repository.findByName(this.name);
    }
}
EOF
                ((file_count++))
            done
        done
    done
    
    # Create TypeScript files
    mkdir -p "frontend/src/components"
    mkdir -p "frontend/src/services"
    mkdir -p "frontend/src/models"
    
    for module in user order product payment notification; do
        for i in {1..10}; do
            cat > "frontend/src/components/${module^}Component$i.ts" << EOF
import { Component, OnInit } from '@angular/core';
import { ${module^}Service } from '../services/${module^}Service';
import { ${module^}Model } from '../models/${module^}Model';

@Component({
  selector: 'app-${module}-$i',
  templateUrl: './${module}-component-$i.html'
})
export class ${module^}Component$i implements OnInit {
  
  private ${module}List: ${module^}Model[] = [];
  
  constructor(private ${module}Service: ${module^}Service) {}
  
  ngOnInit(): void {
    this.load${module^}s();
  }
  
  load${module^}s(): void {
    this.${module}Service.getAll().subscribe(
      data => this.${module}List = data
    );
  }
  
  create${module^}(${module}: ${module^}Model): void {
    this.${module}Service.create(${module}).subscribe(
      data => this.${module}List.push(data)
    );
  }
  
  update${module^}(${module}: ${module^}Model): void {
    this.${module}Service.update(${module}).subscribe();
  }
  
  delete${module^}(id: number): void {
    this.${module}Service.delete(id).subscribe(
      () => this.${module}List = this.${module}List.filter(u => u.id !== id)
    );
  }
}
EOF
            ((file_count++))
        done
    done
    
    # Create package.json with many dependencies
    cat > package.json << 'EOF'
{
  "name": "large-enterprise-app",
  "version": "1.0.0",
  "dependencies": {
    "@angular/core": "^15.0.0",
    "@angular/common": "^15.0.0",
    "@angular/forms": "^15.0.0",
    "@angular/router": "^15.0.0",
    "@angular/animations": "^15.0.0",
    "@angular/material": "^15.0.0",
    "rxjs": "^7.5.0",
    "typescript": "^4.8.0",
    "lodash": "^4.17.21",
    "moment": "^2.29.0",
    "axios": "^1.0.0",
    "express": "^4.18.0",
    "mongoose": "^6.0.0",
    "bcrypt": "^5.0.0",
    "jsonwebtoken": "^8.5.0",
    "multer": "^1.4.0",
    "cors": "^2.8.0",
    "helmet": "^6.0.0",
    "winston": "^3.8.0"
  },
  "devDependencies": {
    "@types/node": "^18.0.0",
    "@types/express": "^4.17.0",
    "jest": "^29.0.0",
    "supertest": "^6.2.0",
    "ts-node": "^10.9.0",
    "nodemon": "^2.0.0",
    "webpack": "^5.74.0",
    "babel-loader": "^8.2.0"
  }
}
EOF
    
    # Create pom.xml with many dependencies
    cat > pom.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<project>
    <modelVersion>4.0.0</modelVersion>
    <groupId>com.enterprise</groupId>
    <artifactId>large-enterprise-app</artifactId>
    <version>1.0.0</version>
    <packaging>jar</packaging>
    
    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
            <version>3.1.0</version>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-data-jpa</artifactId>
            <version>3.1.0</version>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-security</artifactId>
            <version>3.1.0</version>
        </dependency>
        <dependency>
            <groupId>org.springframework.cloud</groupId>
            <artifactId>spring-cloud-starter-netflix-eureka-client</artifactId>
            <version>4.0.0</version>
        </dependency>
        <dependency>
            <groupId>org.springframework.cloud</groupId>
            <artifactId>spring-cloud-starter-openfeign</artifactId>
            <version>4.0.0</version>
        </dependency>
        <dependency>
            <groupId>org.postgresql</groupId>
            <artifactId>postgresql</artifactId>
            <version>42.6.0</version>
        </dependency>
        <dependency>
            <groupId>org.apache.kafka</groupId>
            <artifactId>kafka-clients</artifactId>
            <version>3.4.0</version>
        </dependency>
        <dependency>
            <groupId>redis.clients</groupId>
            <artifactId>jedis</artifactId>
            <version>4.3.0</version>
        </dependency>
        <dependency>
            <groupId>com.fasterxml.jackson.core</groupId>
            <artifactId>jackson-databind</artifactId>
            <version>2.15.0</version>
        </dependency>
        <dependency>
            <groupId>io.jsonwebtoken</groupId>
            <artifactId>jjwt</artifactId>
            <version>0.9.1</version>
        </dependency>
    </dependencies>
</project>
EOF
    
    echo "  ✅ Created large repository with $file_count files"
}

# Test analysis performance
test_analysis_performance() {
    echo "  Testing analysis performance on large repository..."
    
    export INPUT_INPUT_PATH="$TEST_WORKSPACE/large-repo"
    export INPUT_OUTPUT_PATH="$TEST_WORKSPACE/large-repo/.analysis"
    
    local start_time=$(date +%s)
    local start_memory=$(ps -o rss= -p $$ 2>/dev/null || echo "0")
    
    # Run repository analysis
    if bash "$PROJECT_ROOT/scripts/analyze-repository.sh" >/dev/null 2>&1; then
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        local end_memory=$(ps -o rss= -p $$ 2>/dev/null || echo "0")
        local memory_diff=$((end_memory - start_memory))
        
        echo "  ✅ Analysis completed in $duration seconds"
        echo "  📊 Memory usage: ${memory_diff}KB additional"
        
        # Performance thresholds
        if [ $duration -lt 60 ]; then
            echo "  ✅ Analysis time within acceptable limits"
        else
            echo "  ⚠️ Analysis time exceeded threshold (${duration}s > 60s)"
        fi
        
        if [ $memory_diff -lt 102400 ]; then  # 100MB
            echo "  ✅ Memory usage within acceptable limits"
        else
            echo "  ⚠️ Memory usage exceeded threshold (${memory_diff}KB > 100MB)"
        fi
        
    else
        echo "  ❌ Analysis failed on large repository"
        return 1
    fi
}

# Test UML generation performance
test_uml_generation_performance() {
    echo "  Testing UML generation performance..."
    
    export INPUT_INPUT_PATH="$TEST_WORKSPACE/large-repo"
    export INPUT_OUTPUT_PATH="$TEST_WORKSPACE/large-repo/docs/diagrams/uml"
    
    local start_time=$(date +%s)
    
    # Run UML generation
    if bash "$PROJECT_ROOT/scripts/generate-uml.sh" >/dev/null 2>&1; then
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        
        echo "  ✅ UML generation completed in $duration seconds"
        
        # Check output file size (should be reasonable)
        if [ -f "$TEST_WORKSPACE/large-repo/docs/diagrams/uml/class-diagram.puml" ]; then
            local file_size=$(wc -l < "$TEST_WORKSPACE/large-repo/docs/diagrams/uml/class-diagram.puml")
            echo "  📊 Generated PlantUML file: $file_size lines"
            
            if [ $file_size -lt 10000 ]; then
                echo "  ✅ Output file size reasonable"
            else
                echo "  ⚠️ Output file very large (${file_size} lines)"
            fi
        fi
        
        if [ $duration -lt 120 ]; then
            echo "  ✅ UML generation time acceptable"
        else
            echo "  ⚠️ UML generation time exceeded threshold"
        fi
        
    else
        echo "  ❌ UML generation failed"
        return 1
    fi
}

# Test dependency analysis performance
test_dependency_performance() {
    echo "  Testing dependency analysis performance..."
    
    export INPUT_INPUT_PATH="$TEST_WORKSPACE/large-repo"
    export INPUT_OUTPUT_PATH="$TEST_WORKSPACE/large-repo/docs/diagrams/dependencies"
    
    local start_time=$(date +%s)
    
    # Run dependency analysis
    if bash "$PROJECT_ROOT/scripts/generate-dependencies.sh" >/dev/null 2>&1; then
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        
        echo "  ✅ Dependency analysis completed in $duration seconds"
        
        if [ $duration -lt 60 ]; then
            echo "  ✅ Dependency analysis time acceptable"
        else
            echo "  ⚠️ Dependency analysis time exceeded threshold"
        fi
        
    else
        echo "  ❌ Dependency analysis failed"
        return 1
    fi
}

# Test concurrent processing
test_concurrent_processing() {
    echo "  Testing concurrent processing capabilities..."
    
    # Create multiple repository copies for concurrent testing
    for i in {1..3}; do
        cp -r "$TEST_WORKSPACE/large-repo" "$TEST_WORKSPACE/repo-$i"
    done
    
    local start_time=$(date +%s)
    local pids=()
    
    # Start concurrent analysis processes
    for i in {1..3}; do
        (
            export INPUT_INPUT_PATH="$TEST_WORKSPACE/repo-$i"
            export INPUT_OUTPUT_PATH="$TEST_WORKSPACE/repo-$i/.analysis"
            bash "$PROJECT_ROOT/scripts/analyze-repository.sh" >/dev/null 2>&1
        ) &
        pids+=($!)
    done
    
    # Wait for all processes to complete
    local failures=0
    for pid in "${pids[@]}"; do
        if ! wait $pid; then
            ((failures++))
        fi
    done
    
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    
    if [ $failures -eq 0 ]; then
        echo "  ✅ Concurrent processing successful in $duration seconds"
    else
        echo "  ❌ $failures concurrent processes failed"
        return 1
    fi
    
    # Cleanup concurrent test repos
    rm -rf "$TEST_WORKSPACE/repo-"*
}

# Test memory pressure
test_memory_pressure() {
    echo "  Testing behavior under memory pressure..."
    
    # Monitor memory usage during processing
    local max_memory=0
    local analysis_pid
    
    # Start analysis in background
    (
        export INPUT_INPUT_PATH="$TEST_WORKSPACE/large-repo"
        export INPUT_OUTPUT_PATH="$TEST_WORKSPACE/large-repo/.analysis-pressure"
        bash "$PROJECT_ROOT/scripts/analyze-repository.sh" >/dev/null 2>&1
    ) &
    analysis_pid=$!
    
    # Monitor memory usage
    while kill -0 $analysis_pid 2>/dev/null; do
        local current_memory=$(ps -o rss= -p $analysis_pid 2>/dev/null || echo "0")
        if [ $current_memory -gt $max_memory ]; then
            max_memory=$current_memory
        fi
        sleep 1
    done
    
    wait $analysis_pid
    local exit_code=$?
    
    echo "  📊 Peak memory usage: ${max_memory}KB"
    
    if [ $exit_code -eq 0 ]; then
        echo "  ✅ Analysis completed successfully under monitoring"
    else
        echo "  ❌ Analysis failed under memory monitoring"
        return 1
    fi
    
    # Memory threshold check
    if [ $max_memory -lt 512000 ]; then  # 500MB
        echo "  ✅ Memory usage within acceptable limits"
    else
        echo "  ⚠️ High memory usage detected (${max_memory}KB)"
    fi
}

# Cleanup
cleanup() {
    rm -rf "$TEST_WORKSPACE"
}

# Main test execution
main() {
    create_large_repository
    test_analysis_performance
    test_uml_generation_performance
    test_dependency_performance
    test_concurrent_processing
    test_memory_pressure
    cleanup
    
    echo "  ✅ All performance tests completed for $TEST_NAME"
    return 0
}

main
