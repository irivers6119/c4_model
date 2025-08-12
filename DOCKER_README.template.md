# Architecture Diagram Generator

🏗️ **Automatically generate architecture diagrams from your codebase**

[![Docker Pulls](https://img.shields.io/docker/pulls/DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator)](https://hub.docker.com/r/DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator)
[![Docker Image Size](https://img.shields.io/docker/image-size/DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator/latest)](https://hub.docker.com/r/DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator)
[![GitHub](https://img.shields.io/github/license/irivers6119/c4_model)](https://github.com/irivers6119/c4_model)

> **Note**: This Docker image is published dynamically using GitHub Actions. The username is automatically populated during the build process.

## Overview

This Docker image contains a complete environment for automatically generating architecture diagrams from source code, including:

- **C4 Diagrams** - Context, Container, Component, and Code diagrams
- **UML Diagrams** - Class diagrams, sequence diagrams, component diagrams
- **Dependency Maps** - Package and module dependency visualization
- **ERD Diagrams** - Database schema relationships
- **Infrastructure Diagrams** - Terraform, Kubernetes, Docker deployments

## Quick Start

### Basic Usage

```bash
# Pull the image
docker pull DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest

# Generate diagrams for your project
docker run --rm \
  -v $(pwd):/workspace \
  DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
```

### Custom Configuration

```bash
# Generate specific diagram types with custom output
docker run --rm \
  -v $(pwd):/workspace \
  -e DIAGRAM_TYPES="c4,uml" \
  -e OUTPUT_FORMATS="png,svg" \
  DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
```

### Using with Docker Compose

```yaml
# docker-compose.yml
version: '3.8'
services:
  diagram-generator:
    image: DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
    volumes:
      - ./src:/workspace
    environment:
      - DIAGRAM_TYPES=c4,uml,dependencies
      - OUTPUT_FORMATS=png,svg
      - OUTPUT_PATH=/workspace/docs/diagrams
```

## Environment Variables

| Variable | Description | Default | Example |
|----------|-------------|---------|---------|
| `INPUT_PATH` | Source code directory | `/workspace` | `/workspace/src` |
| `OUTPUT_PATH` | Diagram output directory | `/workspace/diagrams` | `/workspace/docs` |
| `DIAGRAM_TYPES` | Comma-separated diagram types | `c4,uml` | `c4,uml,erd,dependencies` |
| `OUTPUT_FORMATS` | Output formats | `png,svg` | `png,svg,puml` |
| `ANALYSIS_DEPTH` | Analysis thoroughness | `deep` | `quick,deep` |
| `THEME` | Diagram theme | `default` | `default,dark,blue` |

## Advanced Usage

### Mount Specific Directories

```bash
# Analyze only source code, output to docs
docker run --rm \
  -v $(pwd)/src:/workspace/src \
  -v $(pwd)/docs:/workspace/output \
  -e INPUT_PATH=/workspace/src \
  -e OUTPUT_PATH=/workspace/output \
  DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
```

### Custom Configuration File

```bash
# Use a configuration file
docker run --rm \
  -v $(pwd):/workspace \
  -v $(pwd)/diagram-config.yml:/app/config.yml \
  DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
```

### Continuous Integration

```yaml
# GitHub Actions example
- name: Generate Architecture Diagrams
  run: |
    docker run --rm \
      -v ${{ github.workspace }}:/workspace \
      -e DIAGRAM_TYPES=c4,uml,dependencies \
      -e OUTPUT_FORMATS=png,svg \
      DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
```

## Multi-Architecture Support

This image supports multiple architectures:

- **linux/amd64** - Intel/AMD 64-bit (most common)
- **linux/arm64** - ARM 64-bit (Apple Silicon, ARM servers)

Docker will automatically pull the correct architecture for your system.

## Supported Technologies

### Programming Languages
- Java (Spring Boot, Maven, Gradle)
- Python (Django, FastAPI, Flask)
- TypeScript/JavaScript (Node.js, React, Vue)
- C# (.NET Core, ASP.NET)
- Go (Gin, Echo, standard library)

### Infrastructure
- Terraform (.tf files)
- Kubernetes (YAML manifests)
- Docker (Dockerfile, docker-compose)
- CloudFormation (AWS templates)

### Databases
- SQL Scripts (.sql files)
- Prisma (schema.prisma)
- TypeORM (entity definitions)
- Hibernate (JPA entities)

## Image Variants

| Tag | Description | Size |
|-----|-------------|------|
| `latest` | Latest stable release | ~850MB |
| `main` | Latest development build | ~850MB |
| `v1.x.x` | Specific version releases | ~850MB |

## Docker Compose Integration

```yaml
version: '3.8'
services:
  app:
    build: .
    ports:
      - "3000:3000"
  
  diagrams:
    image: DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
    volumes:
      - .:/workspace
    environment:
      - DIAGRAM_TYPES=c4,dependencies
      - OUTPUT_PATH=/workspace/docs/architecture
    depends_on:
      - app
```

## Performance Considerations

- **Memory**: Minimum 512MB RAM recommended
- **Disk**: ~1GB free space for large projects
- **CPU**: Multi-core systems will process faster
- **Network**: Internet connection required for PlantUML rendering

## Troubleshooting

### Common Issues

1. **Permission Denied**:
   ```bash
   # Fix file permissions
   docker run --rm -v $(pwd):/workspace --user $(id -u):$(id -g) DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
   ```

2. **Out of Memory**:
   ```bash
   # Increase memory limit
   docker run --rm -m 2g -v $(pwd):/workspace DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
   ```

3. **Large Projects**:
   ```bash
   # Use quick analysis for large codebases
   docker run --rm -v $(pwd):/workspace -e ANALYSIS_DEPTH=quick DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
   ```

### Debug Mode

```bash
# Enable verbose logging
docker run --rm -v $(pwd):/workspace -e DEBUG=true DOCKERHUB_USERNAME_PLACEHOLDER/diagram-generator:latest
```

## Security

- ✅ **Vulnerability Scanning**: Images scanned with Trivy
- ✅ **Non-Root User**: Runs as non-privileged user
- ✅ **Minimal Base**: Ubuntu 22.04 minimal image
- ✅ **Regular Updates**: Dependencies updated automatically

## Links

- **GitHub Repository**: https://github.com/irivers6119/c4_model
- **Documentation**: https://github.com/irivers6119/c4_model/blob/main/README.md
- **Issues**: https://github.com/irivers6119/c4_model/issues

---

**Ready to visualize your architecture?** Pull the image and start generating diagrams in seconds! 🚀
