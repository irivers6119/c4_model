# Architecture Diagram Generator

A GitHub Action that automatically generates architecture diagrams from your codebase including C4 diagrams, UML diagrams, dependency maps, ERD diagrams, and infrastructure diagrams.

## Features

- **🔍 Smart Analysis**: Automatically detects languages, frameworks, and project structure
- **📊 Multiple Diagram Types**: C4, UML, ERD, Dependencies, Infrastructure
- **🎨 Multiple Output Formats**: PNG, SVG, PlantUML source files
- **🤖 Zero Configuration**: Works out of the box with sensible defaults
- **📚 Auto Documentation**: Generates comprehensive documentation with diagram links
- **🔄 PR Integration**: Automatically comments on pull requests with generated diagrams
- **🧹 Clean Execution**: Automatically cleans up all temporary resources and files
- **🐳 Docker Support**: Available as Docker image for consistent execution environment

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

jobs:
  generate-diagrams:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Generate Architecture Diagrams
        uses: irivers6119/chart_generator_gha@main
        with:
          input-path: '.'
          diagram-types: 'c4,uml,dependencies'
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
| `output-formats` | Output formats: `png,svg,puml,none` | `png,svg` | No |
| `analysis-depth` | Analysis depth: `quick,deep` | `deep` | No |
| `theme` | Diagram theme: `default,dark,blue` | `default` | No |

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
- **Cloud Architecture**: Multi-cloud deployments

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

## Example Output

The action generates:
- `diagrams/` - All diagram files
- `diagrams/README.md` - Documentation with links
- Comments on PRs with diagram previews

## Advanced Usage

### Custom Configuration

Create `diagram-config.yml` in your repository root:

```yaml
analysis:
  depth: deep
  include_tests: false
  max_depth: 5

diagrams:
  c4:
    include_external: true
    group_by_layer: true
  uml:
    include_private: false
    max_classes: 20
  dependencies:
    include_dev: false
    group_by_module: true

output:
  formats: [png, svg]
  theme: default
  dpi: 300
  max_width: 4096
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

## Outputs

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

## Resource Management

The action automatically cleans up all resources after execution:

### Automatic Cleanup
- **Temporary Files**: All `/tmp` files and directories created during execution
- **Downloaded Dependencies**: PlantUML JARs, diagram generator scripts
- **Package Caches**: NPM, pip, and apt caches
- **Docker Resources**: Images, containers, and build cache (when using Docker)

### Cleanup Verification
You can verify cleanup using the included verification script:

```bash
./scripts/verify-cleanup.sh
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

### Cleanup Testing
The action includes workflows to test cleanup functionality:

```yaml
name: Test Cleanup
on:
  workflow_dispatch:
    inputs:
      test_cleanup_failure:
        description: 'Test cleanup on failure'
        type: boolean
        default: false

jobs:
  test-cleanup:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: ./
        with:
          path: ./test/sample-repos/java-spring-boot
          diagram-types: c4
      # Cleanup is automatically verified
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

## License

MIT License - see [LICENSE](LICENSE) for details.

## Examples

### Java Spring Boot
```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: '.'
    diagram-types: 'c4,uml,dependencies'
```

### Python FastAPI
```yaml  
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: '.'
    diagram-types: 'c4,dependencies'
```

### Microservices
```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: '.'
    diagram-types: 'c4,dependencies,infrastructure'
```

### Database Schema
```yaml
- uses: irivers6119/chart_generator_gha@main
  with:
    input-path: 'database/migrations'
    diagram-types: 'erd'
```

---

**Need help?** Open an issue or check our [documentation](https://github.com/irivers6119/chart_generator_gha/wiki).

