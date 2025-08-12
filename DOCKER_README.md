# Architecture Diagram Generator

🏗️ **Automatically generate architecture diagrams from your codebase**

[![Docker Pulls](https://img.shields.io/docker/pulls/irivers6119/diagram-generator)](https://hub.docker.com/r/irivers6119/diagram-generator)
[![Docker Image Size](https://img.shields.io/docker/image-size/irivers6119/diagram-generator/latest)](https://hub.docker.com/r/irivers6119/diagram-generator)
[![GitHub](https://img.shields.io/github/license/irivers6119/c4_model)](https://github.com/irivers6119/c4_model)

## Overview

This Docker image contains a complete environment for automatically generating architecture diagrams from source code, including:

- **C4 Diagrams**: Context, Container, and Component diagrams
- **UML Diagrams**: Class, Sequence, and Component diagrams  
- **Dependency Maps**: Package and module dependencies
- **ERD Diagrams**: Database entity relationships
- **Infrastructure Diagrams**: Terraform, Kubernetes, and cloud architecture

## Supported Technologies

- **Languages**: Java, Python, TypeScript/JavaScript, C#, Go, Rust
- **Frameworks**: Spring Boot, FastAPI, React, .NET Core, and more
- **Infrastructure**: Terraform, Kubernetes, Docker, CloudFormation
- **Databases**: SQL scripts, Prisma, TypeORM, Hibernate

## Quick Start

### Basic Usage

```bash
# Analyze current directory and generate C4 diagrams
docker run --rm -v $(pwd):/workspace \
  irivers6119/diagram-generator:latest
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
  irivers6119/diagram-generator:latest
```

### Java Spring Boot Example

```bash
# For a Java Spring Boot project
docker run --rm \
  -v $(pwd):/workspace \
  -e DIAGRAM_TYPES="c4,uml" \
  -e OUTPUT_FORMATS="png,svg" \
  irivers6119/diagram-generator:latest
```

### Python FastAPI Example

```bash
# For a Python FastAPI project
docker run --rm \
  -v $(pwd):/workspace \
  -e DIAGRAM_TYPES="c4,dependencies" \
  -e OUTPUT_FORMATS="png,svg" \
  irivers6119/diagram-generator:latest
```

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `INPUT_PATH` | Path to analyze | `/workspace` |
| `OUTPUT_PATH` | Output directory | `/workspace/docs/diagrams` |
| `DIAGRAM_TYPES` | Comma-separated types: `c4,uml,erd,dependencies,infrastructure` | `c4,uml` |
| `OUTPUT_FORMATS` | Output formats: `png,svg,puml,none` | `png,svg` |
| `ANALYSIS_DEPTH` | Analysis depth: `quick,deep` | `deep` |

## Volume Mounts

- **`/workspace`**: Your source code directory
- **`/workspace/docs`**: Generated diagrams output directory

## Output Structure

```
docs/
├── diagrams/
│   ├── analysis/
│   │   ├── analysis.json
│   │   └── .analysis-results
│   ├── c4/
│   │   ├── 01-context.puml
│   │   ├── 02-container.puml
│   │   └── index.md
│   ├── uml/
│   │   ├── class-diagram.puml
│   │   ├── sequence-diagram.puml
│   │   └── index.md
│   ├── images/
│   │   ├── *.png
│   │   └── *.svg
│   └── README.md
```

## Docker Compose

```yaml
version: '3.8'
services:
  diagram-generator:
    image: irivers6119/diagram-generator:latest
    volumes:
      - .:/workspace
      - ./docs:/workspace/docs
    environment:
      - DIAGRAM_TYPES=c4,uml,dependencies
      - OUTPUT_FORMATS=png,svg
```

## Advanced Usage

### Custom Configuration File

Create `diagram-config.yml` in your project:

```yaml
analysis:
  depth: deep
  include_tests: false

diagrams:
  c4:
    include_external: true
  uml:
    include_private: false
    max_classes: 20

output:
  formats: [png, svg]
  theme: default
```

Then run:
```bash
docker run --rm -v $(pwd):/workspace \
  irivers6119/diagram-generator:latest
```

### Microservices Architecture

```bash
# Analyze each service separately
for service in user-service order-service payment-service; do
  docker run --rm \
    -v $(pwd):/workspace \
    -v $(pwd)/docs:/workspace/docs \
    -e INPUT_PATH="/workspace/services/$service" \
    -e OUTPUT_PATH="/workspace/docs/$service" \
    -e DIAGRAM_TYPES="c4,dependencies" \
    irivers6119/diagram-generator:latest
done
```

### CI/CD Integration

#### GitHub Actions
```yaml
- name: Generate Architecture Diagrams
  run: |
    docker run --rm \
      -v ${{ github.workspace }}:/workspace \
      -e DIAGRAM_TYPES="c4,uml" \
      -e OUTPUT_FORMATS="png,svg" \
      irivers6119/diagram-generator:latest
```

#### GitLab CI
```yaml
generate-diagrams:
  image: irivers6119/diagram-generator:latest
  script:
    - diagram-generator.sh
  variables:
    DIAGRAM_TYPES: "c4,uml"
    OUTPUT_FORMATS: "png,svg"
  artifacts:
    paths:
      - docs/diagrams/
```

## Included Tools

- **PlantUML**: For rendering UML and C4 diagrams
- **Mermaid CLI**: For modern diagram generation
- **ImageMagick**: For image processing
- **Graphviz**: For dependency graphs
- **Java 17**: For PlantUML execution
- **Python 3**: For analysis scripts
- **Node.js**: For JavaScript/TypeScript analysis

## Image Variants

- `latest`: Latest stable release
- `v1.x.x`: Specific version tags
- `main`: Latest development build

## Troubleshooting

### Common Issues

1. **Permission denied**: Ensure proper volume mounting
   ```bash
   docker run --rm -v $(pwd):/workspace:rw \
     irivers6119/diagram-generator:latest
   ```

2. **No diagrams generated**: Check if your project has supported file types
   ```bash
   # Enable debug mode
   docker run --rm -v $(pwd):/workspace \
     -e DEBUG=true \
     irivers6119/diagram-generator:latest
   ```

3. **Large repositories**: Use specific paths
   ```bash
   docker run --rm -v $(pwd):/workspace \
     -e INPUT_PATH="/workspace/src/main" \
     irivers6119/diagram-generator:latest
   ```

## Links

- **GitHub Repository**: https://github.com/irivers6119/c4_model
- **Documentation**: https://github.com/irivers6119/c4_model/blob/main/README.md
- **Issues**: https://github.com/irivers6119/c4_model/issues

## License

MIT License - see [GitHub repository](https://github.com/irivers6119/c4_model/blob/main/LICENSE) for details.
