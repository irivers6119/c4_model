# Architecture Diagram Generator

A comprehensive GitHub Action that automatically generates professional architecture diagrams from your codebase including C4 diagrams, UML diagrams, dependency maps, ERD diagrams, and infrastructure diagrams with cloud provider logos.

## 📋 Table of Contents

1. [Features](#features)
2. [Quick Start](#quick-start)
3. [Configuration Options](#configuration-options)
4. [Chart Format Configuration](#chart-format-configuration)
5. [Diagram Types](#diagram-types)
6. [Supported Technologies](#supported-technologies)
7. [Advanced Usage](#advanced-usage)
8. [Docker Usage](#docker-usage)
9. [Docker Setup & Publishing](#docker-setup--publishing)
10. [Infrastructure Diagrams with Logos](#infrastructure-diagrams-with-logos)
11. [Deployment Guide](#deployment-guide)
12. [Solution Architecture](#solution-architecture)
13. [Resource Management & Cleanup](#resource-management--cleanup)
14. [Project Cleanup Summary](#project-cleanup-summary)
15. [Troubleshooting](#troubleshooting)
16. [Contributing](#contributing)
17. [Examples](#examples)
18. [License](#license)

---

## Features

- **🔍 Smart Analysis**: Automatically detects languages, frameworks, and project structure
- **📊 Multiple Diagram Types**: C4, UML, ERD, Dependencies, Infrastructure
- **🎨 Multiple Output Formats**: PNG, SVG, PlantUML source files, Mermaid with logos
- **🏗️ Chart Format Choice**: Generate PlantUML, Mermaid, or both formats
- **🤖 Zero Configuration**: Works out of the box with sensible defaults
- **📚 Auto Documentation**: Generates comprehensive documentation with diagram links
- **🔄 PR Integration**: Automatically comments on pull requests with generated diagrams
- **🧹 Clean Execution**: Automatically cleans up all temporary resources and files
- **🐳 Docker Support**: Available as Docker image for consistent execution environment
- **🔧 Resource Monitoring**: Provides disk space and memory usage monitoring
- **🛡️ Failure-Safe Cleanup**: Ensures cleanup runs even when diagram generation fails
- **☁️ Cloud Logos**: Professional AWS and Azure service logos in infrastructure diagrams

## Quick Start

### Method 1: Use in Your Repository (Recommended)

Create `.github/workflows/diagrams.yml` in your repository:

```yaml
name: Generate Architecture Diagrams

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main ]
  workflow_dispatch:
    inputs:
      diagram_types:
        description: 'Diagram types to generate'
        required: false
        default: 'c4,uml,erd,dependency'
        type: choice
        options:
          - 'all'
          - 'c4,uml'
          - 'c4,uml,erd,dependency'
          - 'infrastructure'
      chart_format:
        description: 'Chart format to use for diagram generation'
        required: false
        default: 'both'
        type: choice
        options:
          - 'plantuml'
          - 'mermaid'
          - 'both'

jobs:
  generate-diagrams:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Generate Architecture Diagrams
        uses: irivers6119/chart_generator_gha@main
        with:
          input-path: '.'
          diagram-types: ${{ github.event.inputs.diagram_types || 'c4,uml,dependencies' }}
          chart-format: ${{ github.event.inputs.chart_format || 'both' }}
          output-formats: 'png,svg'
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

### Method 2: Quick Test

Add this to any repository to test:

```yaml
name: Test Diagram Generator

on:
  workflow_dispatch:

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: irivers6119/chart_generator_gha@main
        with:
          input-path: '.'
          diagram-types: 'c4'
```

## Configuration Options

| Input | Description | Default | Required |
|-------|-------------|---------|----------|
| `input-path` | Path to analyze (relative to repo root) | `.` | No |
| `diagram-types` | Comma-separated list: `c4,uml,erd,dependencies,infrastructure` | `c4,uml` | No |
| `chart-format` | Chart format: `plantuml,mermaid,both` | `both` | No |
| `output-formats` | Output formats: `png,svg,puml,none` | `png,svg` | No |
| `analysis-depth` | Analysis depth: `quick,deep` | `deep` | No |
| `theme` | Diagram theme: `default,dark,blue` | `default` | No |

## Chart Format Configuration

### Overview

You can configure the chart format preference in the `diagram-config.yml` file, providing a centralized way to control whether diagrams are generated in PlantUML, Mermaid, or both formats.

### Configuration in diagram-config.yml

```yaml
# Output settings
output:
  formats: [png, svg]           # Image formats
  directory: "./docs/diagrams"  # Output directory
  theme: "enterprise"           # Diagram theme
  chart_format: "both"          # Chart format: plantuml, mermaid, or both
```

### Available Chart Format Values

| Value | Description | Output |
|-------|-------------|---------|
| `"plantuml"` | Generate only PlantUML diagrams | `.puml` files with traditional PlantUML syntax |
| `"mermaid"` | Generate only Mermaid diagrams | `.md` files with modern Mermaid syntax and logos |
| `"both"` | Generate both formats (default) | Both `.puml` and `.md` files |

### Priority Order

The chart format is determined in the following priority order:

1. **GitHub Actions Input** (highest priority) - When triggering via GitHub Actions workflow
2. **Environment Variable** - `CHART_FORMAT` environment variable for local development and CI/CD
3. **Configuration File** (lowest priority) - `diagram-config.yml` file setting as default fallback

### Usage Examples

#### Team Prefers Mermaid
```yaml
# diagram-config.yml
output:
  chart_format: "mermaid"
```
Result: All team members generate Mermaid diagrams by default, but can still override via GitHub Actions.

#### GitHub Actions Override
```yaml
# .github/workflows/diagrams.yml
- name: Generate Diagrams
  uses: irivers6119/c4_model@main
  with:
    chart-format: 'plantuml'  # Overrides config file setting
```

#### Local Development Override
```bash
# Override for single run
CHART_FORMAT=plantuml ./scripts/diagram-generator.sh

# Override for session
export CHART_FORMAT=mermaid
./scripts/diagram-generator.sh
```

### Benefits

- **🎯 Team Standardization**: Set team-wide preferences in configuration
- **🔧 Flexibility**: GitHub Actions can still override for specific needs
- **📚 Documentation**: Clear configuration file shows team preferences
- **🚀 Performance**: Generate only needed formats by default

### Troubleshooting Chart Format

**Config Not Being Read**: Ensure `yq` is installed and `diagram-config.yml` is in the input path.

**Environment Variable Override Not Working**: Set `CHART_FORMAT_SET=true` along with `CHART_FORMAT`.

**GitHub Actions Override Not Working**: The action automatically sets `CHART_FORMAT_SET=true` when a non-default value is provided.

## Diagram Types

### C4 Diagrams
- **Context**: System context and external dependencies
- **Container**: High-level containers and their relationships
- **Component**: Internal components and interactions

### UML Diagrams  
- **Class**: Object-oriented class relationships
- **Sequence**: Method call flows and interactions
- **Component**: Module dependencies

### Dependency Diagrams
- **Package Dependencies**: External library usage
- **Module Dependencies**: Internal module relationships
- **Service Map**: Microservice communications

### ERD Diagrams (Database Schema)
- **Entity Relationships**: Database table relationships
- **Schema Overview**: Complete database structure

### Infrastructure Diagrams
- **Terraform**: Infrastructure as Code visualization
- **Kubernetes**: Container orchestration structure
- **Cloud Architecture**: Multi-cloud deployments with AWS and Azure logos

## Supported Technologies

### Languages
- **Java** (Spring Boot, Maven, Gradle)
- **Python** (Django, FastAPI, Flask)
- **TypeScript/JavaScript** (Node.js, React, Vue)
- **C#** (.NET Core, ASP.NET)
- **Go** (Gin, Echo, standard library)
- **Rust** (Actix, Rocket, Warp)

### Infrastructure
- **Terraform** (.tf files)
- **Kubernetes** (YAML manifests)
- **Docker** (Dockerfile, docker-compose)
- **CloudFormation** (AWS templates)

### Databases
- **SQL Scripts** (.sql files)
- **Prisma** (schema.prisma)
- **TypeORM** (entity definitions)
- **Hibernate** (JPA entities)

## Advanced Usage

### Custom Configuration

Create `diagram-config.yml` in your repository root:

```yaml
# Simplified Diagram Generation Configuration

# What diagrams to generate (set to false to disable)
diagrams:
  c4: true # C4 Context and Container diagrams
  uml: true # UML class diagrams (for source code)
  erd: true # Entity relationship diagrams (for databases)
  dependency: true # Package dependency maps
  infrastructure: true # Infrastructure diagrams (for IaC)

# Output settings
output:
  formats: [png, svg] # Image formats
  directory: "./docs/diagrams" # Output directory
  theme: "enterprise" # Diagram theme
  chart_format: "both" # Chart format: plantuml, mermaid, or both

# Analysis settings
analysis:
  include_external_dependencies: true
  include_private_members: false
  max_file_size_mb: 10
  excluded_directories:
    - node_modules
    - .git
    - build
    - dist
    - target

# Integration settings (for GitHub Actions)
github:
  auto_commit: true
  create_pr_comments: true
  update_readme: true
```

### Multiple Paths

Analyze specific directories:

```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: 'src/main/java'
    diagram-types: 'uml'
```

### Matrix Strategy

Generate diagrams for multiple services:

```yaml
strategy:
  matrix:
    service: [user-service, order-service, payment-service]
steps:
  - uses: irivers6119/chart_generator_gha@main
    with:
      input-path: 'services/${{ matrix.service }}'
      diagram-types: 'c4,dependencies'
```

### Outputs

The action provides these outputs:

| Output | Description |
|--------|-------------|
| `diagrams-path` | Path to generated diagrams |
| `analysis-summary` | JSON summary of repository analysis |
| `diagram-count` | Number of diagrams generated |

Use outputs in subsequent steps:

```yaml
- name: Generate Diagrams
  id: diagrams
  uses: irivers6119/chart_generator_gha@main
  
- name: Upload Artifacts
  uses: actions/upload-artifact@v4
  with:
    name: architecture-diagrams
    path: ${{ steps.diagrams.outputs.diagrams-path }}
```

## Docker Usage

### Overview

This Docker image contains a complete environment for automatically generating architecture diagrams from source code.

> **Note**: Replace `<username>` with the actual Docker Hub username in the examples below.

### Basic Usage

```bash
# Analyze current directory and generate C4 diagrams
docker run --rm -v $(pwd):/workspace \
  <username>/diagram-generator:latest
```

### Custom Configuration

```bash
# Generate specific diagram types with custom output
docker run --rm \
  -v $(pwd):/workspace \
  -v $(pwd)/output:/workspace/docs \
  -e DIAGRAM_TYPES="c4,uml,dependencies" \
  -e OUTPUT_FORMATS="png,svg" \
  -e INPUT_PATH="/workspace/src" \
  <username>/diagram-generator:latest
```

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `INPUT_PATH` | Path to analyze | `/workspace` |
| `OUTPUT_PATH` | Output directory | `/workspace/docs/diagrams` |
| `DIAGRAM_TYPES` | Comma-separated types: `c4,uml,erd,dependencies,infrastructure` | `c4,uml` |
| `OUTPUT_FORMATS` | Output formats: `png,svg,puml,none` | `png,svg` |
| `ANALYSIS_DEPTH` | Analysis depth: `quick,deep` | `deep` |

### Docker Compose

```yaml
version: '3.8'
services:
  diagram-generator:
    image: <username>/diagram-generator:latest
    volumes:
      - .:/workspace
      - ./docs:/workspace/docs
    environment:
      - DIAGRAM_TYPES=c4,uml,dependencies
      - OUTPUT_FORMATS=png,svg
```

### Volume Mounts

- **`/workspace`**: Your source code directory
- **`/workspace/docs`**: Generated diagrams output directory

### Included Tools

- **PlantUML**: For rendering UML and C4 diagrams
- **Mermaid CLI**: For modern diagram generation
- **ImageMagick**: For image processing
- **Graphviz**: For dependency graphs
- **Java 17**: For PlantUML execution
- **Python 3**: For analysis scripts
- **Node.js**: For JavaScript/TypeScript analysis

## Docker Setup & Publishing

### Prerequisites

Before the Docker image can be published to Docker Hub, you need to set up secrets in your GitHub repository.

### Step 1: Create Docker Hub Access Token

1. **Log in to Docker Hub**: https://hub.docker.com/
2. **Go to Account Settings** → **Security** → **Access Tokens**
3. **Create New Access Token**:
   - Description: `GitHub Actions - Chart Generator`
   - Permissions: `Read, Write, Delete`
4. **Copy the token** (you won't be able to see it again)

### Step 2: Set GitHub Repository Secrets

1. **Go to your GitHub repository**: https://github.com/irivers6119/c4_model
2. **Navigate to Settings** → **Secrets and variables** → **Actions**
3. **Add the following secrets**:

   - **Secret Name**: `DOCKERHUB_USERNAME`
     - **Value**: Your Docker Hub username (e.g., `irivers1982`)
   
   - **Secret Name**: `DOCKERHUB_TOKEN`
     - **Value**: The access token you created in Step 1

### Step 3: Trigger Publishing

Once the secrets are set up, the Docker image will be automatically published when you:

1. **Push to main branch** (automatic publishing)
2. **Create a tag** (versioned publishing)
3. **Manually trigger** the workflow

### Manual Publishing Trigger

1. Go to **Actions** tab in your repository
2. Select **"Build and Publish Docker Image"** workflow
3. Click **"Run workflow"** button
4. Choose the branch (usually `main`)
5. Click **"Run workflow"**

### Image Tags

The following tags will be created:

- `latest` - Latest version from main branch
- `main` - Latest development build
- `v1.0.0` - Specific version tags (when you create releases)

## Infrastructure Diagrams with Logos

### Implementation Status

The infrastructure chart generation has been successfully updated to use the correct logos for AWS and Azure services, ensuring professional-quality diagrams with proper cloud provider branding.

### AWS Logos - Correctly Implemented ✅
- **Format**: `logos:aws-[service-name]` (e.g., `logos:aws-lambda`, `logos:aws-s3`)
- **Coverage**: 12+ AWS service-specific logos available
- **Quality**: Official AWS service icons from iconify.design
- **Examples**: Lambda, S3, EC2, RDS Aurora, DynamoDB, API Gateway, CloudFront, Cognito, SNS, SQS, CloudWatch

### Azure Logos - Correctly Implemented ✅  
- **Format**: `logos:azure` (Microsoft Azure logo for all services)
- **Reasoning**: Iconify doesn't provide individual Azure service icons, so using consistent Azure branding
- **Quality**: Official Microsoft Azure logo from iconify.design
- **Consistency**: All Azure services use the same professional Azure logo for uniform branding

### Example AWS Infrastructure with Logos

```mermaid
architecture-beta
    group aws_cloud(logos:aws)[AWS Cloud Infrastructure]

    service lambda_processor(logos:aws-lambda)[Data Processor] in aws_cloud
    service rds_primary(logos:aws-aurora)[Primary Database] in aws_cloud
    service s3_data_lake(logos:aws-s3)[Data Lake] in aws_cloud
    service ec2_api_server(logos:aws-ec2)[API Server] in aws_cloud

    lambda_processor:R --> L:rds_primary
    s3_data_lake:R --> L:ec2_api_server
```

### Example Azure Infrastructure with Logos

```mermaid
architecture-beta
    group azure_cloud(logos:azure)[Azure Cloud Infrastructure]

    service app_service_api(logos:azure)[API Service] in azure_cloud
    service azure_functions(logos:azure)[Event Processor] in azure_cloud
    service sql_database(logos:azure)[Primary Database] in azure_cloud
    service storage_account(logos:azure)[Data Storage] in azure_cloud

    app_service_api:R --> L:sql_database
    azure_functions:B --> T:storage_account
```

### Resource Mapping

**AWS Resource Type → Logo Mapping**:
- Lambda/function → `logos:aws-lambda`
- RDS/Aurora/database → `logos:aws-aurora`  
- S3/bucket → `logos:aws-s3`
- EC2/instance → `logos:aws-ec2`
- DynamoDB → `logos:aws-dynamodb`
- API Gateway → `logos:aws-api-gateway`
- CloudFront/CDN → `logos:aws-cloudfront`

**Azure Resource Type → Logo Mapping**:
- All Microsoft.* resources → `logos:azure`
- App Service, Functions, SQL Database, Storage, etc. → `logos:azure`

### Output Formats
1. **PlantUML diagrams** (.puml) - Uses AWS and Azure PlantUML libraries for detailed technical diagrams
2. **Mermaid architecture diagrams** (.md) - Uses iconify logos for modern, web-friendly diagrams with proper branding

## Deployment Guide

### Step 1: Create a Test Repository

1. **Create a new repository** on GitHub (or use an existing one)
   - Name: `diagram-generator-test` (or any name you prefer)
   - Initialize with a README.md
   - Make it public (for easier testing)

### Step 2: Add Test Code

Create a simple project structure in your test repository. Choose one:

#### Option A: Java Spring Boot Test
```bash
mkdir -p src/main/java/com/example/demo
```

Create `src/main/java/com/example/demo/DemoApplication.java`:
```java
package com.example.demo;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@SpringBootApplication
public class DemoApplication {
    public static void main(String[] args) {
        SpringApplication.run(DemoApplication.class, args);
    }
}

@RestController
class UserController {
    
    @GetMapping("/users")
    public String getUsers() {
        return "Users endpoint";
    }
}

class User {
    private String name;
    private String email;
    
    // getters and setters
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
}
```

#### Option B: Python FastAPI Test
Create `main.py`:
```python
from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI()

class User(BaseModel):
    name: str
    email: str

class UserService:
    def __init__(self):
        self.users = []
    
    def get_users(self):
        return self.users
    
    def create_user(self, user: User):
        self.users.append(user)
        return user

user_service = UserService()

@app.get("/")
async def root():
    return {"message": "Hello World"}

@app.get("/users")
async def get_users():
    return user_service.get_users()

@app.post("/users")
async def create_user(user: User):
    return user_service.create_user(user)
```

### Step 3: Test the Workflow

1. **Commit and push** your test repository
2. **Monitor the workflow** in the Actions tab
3. **Check the results** - artifacts should be uploaded containing the generated diagrams

### Step 4: Test Pull Request Integration

1. **Create a new branch** and make changes
2. **Push and create a pull request**
3. **Check for a comment** on the PR with diagram information

### Expected Results

After successful execution, you should see:

```
docs/
  diagrams/
    analysis/
      analysis.json
      .analysis-results
    c4/
      01-context.puml
      02-container.puml
      index.md
    uml/
      class-diagram-[language].puml
      sequence-diagram-[language].puml
      overview-classes.puml
      index.md
    images/
      [generated PNG/SVG files]
    README.md
```

### Success Criteria

✅ **Workflow runs without errors**
✅ **Diagrams are generated and uploaded as artifacts**
✅ **PR comments are created automatically**
✅ **Generated diagrams are accurate and reflect the code structure**
✅ **Documentation is created with proper links**

## Solution Architecture

### 🎯 Solution Overview

This solution provides a comprehensive automated diagram generation system for enterprise repositories, replacing manual Lucid Chart creation with automated GitHub Actions that analyze code structure and generate architectural diagrams.

### 🏗️ Architecture Components

#### 1. Analysis Engine
**Location**: `scripts/analyze-repository.sh`
- ✅ Multi-language detection (Java, C#, Python, JS/TS, Go, Rust)
- ✅ Framework identification (Spring Boot, ASP.NET, Django, React, etc.)
- ✅ Repository classification (monorepo, application, infrastructure)
- ✅ Dependency analysis (package.json, pom.xml, requirements.txt)
- ✅ Database schema detection (SQL, migrations, ORM models)

#### 2. Diagram Generators
**C4 Diagrams** (`scripts/generate-c4.sh`):
- ✅ Context diagrams with external dependencies
- ✅ Container diagrams with internal components  
- ✅ Component diagrams for monorepos
- ✅ Automatic system boundary detection

**Infrastructure Diagrams**:
- AWS/Azure resource topology with service-specific logos
- Network architecture visualization
- Multi-cloud architecture support

#### 3. GitHub Actions Workflow
**Location**: `.github/workflows/generate-diagrams.yml`
- ✅ Multi-job parallel execution
- ✅ Conditional diagram generation based on content
- ✅ Artifact management and storage
- ✅ README.md automatic updates
- ✅ Pull request integration
- ✅ Manual workflow dispatch with options

### 🔍 Repository Analysis Capabilities

| Type | Indicators | Output |
|------|------------|--------|
| **Java Spring** | @RestController, @Service, pom.xml | C4 + UML + API diagrams |
| **C# ASP.NET** | [ApiController], .csproj, Entity Framework | C4 + UML + ERD |
| **Python Django** | models.py, manage.py, migrations/ | C4 + UML + ERD |
| **Node.js Express** | package.json, express imports | C4 + UML + API flow |
| **React Frontend** | JSX/TSX files, React imports | C4 + Component diagrams |
| **Infrastructure** | *.tf, CloudFormation, K8s manifests | Infrastructure diagrams |
| **Monorepo** | Multiple package.json, services/ | All diagram types |

### 📈 Success Metrics

#### Coverage Metrics
- **Repository Coverage**: % of repos with generated diagrams
- **Diagram Freshness**: Average age of diagram updates
- **Accuracy Score**: Manual validation results

#### Performance Metrics  
- **Generation Time**: Average workflow execution time
- **Success Rate**: % of successful diagram generations
- **Error Rate**: % of failed generations with reasons

#### Adoption Metrics
- **Developer Usage**: Active users and engagement
- **Feedback Score**: User satisfaction ratings
- **Time Savings**: Reduction in manual diagram creation

## Resource Management & Cleanup

The action automatically cleans up all resources after execution to ensure efficient resource usage and prevent temporary file accumulation.

### Automatic Cleanup Features
- **Always Executed**: Cleanup runs regardless of success or failure using `if: always()` conditions
- **Comprehensive Coverage**: Cleans all temporary files, caches, and downloaded dependencies
- **Resource Monitoring**: Provides disk space and memory usage reports
- **Multi-Level Cleanup**: Operates at both workflow and action levels

### What Gets Cleaned Up
| Resource Type | Description | Examples |
|---------------|-------------|----------|
| **Temporary Files** | All `/tmp` files and directories | diagram-*, plantuml-*, mermaid-* |
| **Downloaded Dependencies** | External tools and libraries | PlantUML JARs, diagram generator scripts |
| **Package Caches** | Language-specific caches | NPM cache, pip cache, apt cache |
| **Docker Resources** | Container and image artifacts | Build cache, dangling images, containers |
| **Generated Artifacts** | Output and test directories | Test outputs, temporary build files |
| **System Resources** | OS-level cleanup | Unused packages, system caches |

### Cleanup Guarantee
✅ **Always Executed**: Uses `if: always()` to run cleanup on success AND failure  
✅ **Comprehensive**: Covers all resource types created during execution  
✅ **Verified**: Includes monitoring and verification of cleanup effectiveness  
✅ **Safe**: Uses error-tolerant commands to prevent cleanup failures

### Resource Monitoring
```bash
# Example cleanup output in logs:
🧹 Starting cleanup process...
✅ diagram-generator.sh cleaned
✅ plantuml.jar cleaned  
✅ Temporary directories cleaned
📊 Disk space after cleanup: 2.1GB available
💾 Memory usage: 1.2GB available
✅ Cleanup completed successfully
```

### Manual Cleanup
If needed, you can manually trigger cleanup:

```bash
# Clean temporary files
sudo rm -rf /tmp/diagram-* /tmp/plantuml* /tmp/mermaid*

# Clean package caches
npm cache clean --force
pip cache purge
sudo apt-get clean && sudo apt-get autoremove -y

# Clean Docker resources (if using Docker)
docker system prune -af --volumes
```

## Project Cleanup Summary

**Date**: August 11, 2025  
**Action**: Comprehensive cleanup of unnecessary and redundant files

### Files and Directories Removed

#### 1. Temporary Test Output Directories
- ❌ `test-output/` - Generated test results (can be recreated)
- ❌ `test-output-azure-logos/` - Temporary test output from logo testing
- ❌ `test-output-infra-logos/` - Temporary test output from logo testing
- ❌ `test_results/` - Old test logs

#### 2. Redundant Documentation Files
- ❌ `architecture.md` - Basic example (superseded by `architecture2.md`)
- ❌ `infrastructure-logos-test.md` - Development test file
- ❌ `infrastructure-logos-examples.md` - Merged into verification document
- ❌ `DOCKER_README.template.md` - Template file (actual file exists)

#### 3. Development Phase Documentation
- ❌ `PHASE_1_PLANNING_ARCHITECTURE.md` - Development planning artifact
- ❌ `PHASE_2_COMPLETION.md` - Development planning artifact 
- ❌ `PHASE_3_INTEGRATION_TESTING.md` - Development planning artifact
- ❌ `IMPLEMENTATION_CHECKLIST.md` - Completed development checklist

#### 4. Redundant Files
- ❌ `Dockerfile` (root level) - Organized Dockerfiles exist in `docker/` directory
- ❌ `test-docker.sh` - Redundant with scripts in `test/` directory

### Project Structure After Cleanup

```
├── action.yml
├── architecture2.md
├── common.puml
├── diagram-config.yml
├── docker/ (7 subdirectories)
├── docker-compose.yml
├── icons.js
├── images/
├── LICENSE
├── quick-start.sh
├── README.md
├── scripts/ (11 scripts)
└── test/ (6 subdirectories)
```

### Benefits of Cleanup

1. **✅ Reduced Repository Size**: Removed ~15 redundant files and empty directories
2. **✅ Improved Navigation**: Cleaner file structure, easier to find essential files
3. **✅ Eliminated Redundancy**: Consolidated overlapping documentation
4. **✅ Maintained Functionality**: All core features and scripts preserved
5. **✅ Better Organization**: Clear separation between development artifacts and production code

## Troubleshooting

### Common Issues

1. **No diagrams generated**
   - Check if your project has supported file types
   - Verify the `input-path` is correct
   - Try `analysis-depth: quick` for faster processing

2. **Missing dependencies in UML**
   - Ensure dependency files exist (package.json, pom.xml, etc.)
   - Check if files are in the analyzed path

3. **Large repositories timeout**
   - Use specific `input-path` instead of entire repo
   - Set `analysis-depth: quick`
   - Exclude test directories

4. **Docker permission denied**
   - Ensure proper volume mounting: `-v $(pwd):/workspace:rw`

5. **Chart format not being read**
   - Ensure `yq` is installed
   - Verify config file location: `diagram-config.yml` must be in the input path
   - Check YAML syntax

### Debug Mode

Enable verbose logging:

```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: '.'
    diagram-types: 'c4'
  env:
    DEBUG: 'true'
```

## Contributing

1. Fork this repository
2. Create a feature branch
3. Test your changes locally using the test scripts
4. Submit a pull request

### Local Development

```bash
# Test locally
./quick-start.sh

# Run specific diagram type
INPUT_PATH="./test/sample-repos/java-spring-boot" \
OUTPUT_PATH="./test-output" \
DIAGRAM_TYPES="c4,uml" \
bash scripts/diagram-generator.sh
```

## Examples

### Java Spring Boot
```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: '.'
    diagram-types: 'c4,uml,dependencies'
    chart-format: 'both'
```

### Python FastAPI
```yaml  
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: '.'
    diagram-types: 'c4,dependencies'
    chart-format: 'mermaid'
```

### Microservices
```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: '.'
    diagram-types: 'c4,dependencies,infrastructure'
    chart-format: 'both'
```

### Database Schema
```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: 'database/migrations'
    diagram-types: 'erd'
    chart-format: 'plantuml'
```

### Infrastructure Only
```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: '.'
    diagram-types: 'infrastructure'
    chart-format: 'mermaid'  # Get cloud logos in Mermaid format
```

## License

MIT License - see [LICENSE](LICENSE) for details.

---

**Need help?** Open an issue or check our [documentation](https://github.com/irivers6119/chart_generator_gha/wiki).

**Ready for Enterprise Deployment** 🚀

This solution provides a complete framework for automated diagram generation that will transform how your organization maintains architectural documentation. The modular design allows for incremental rollout and customization based on specific enterprise needs.

