# Lightweight Dependency Mapper - Dynamic Language Loading
FROM alpine:3.19 AS base

# Install minimal system dependencies
RUN apk add --no-cache \
    bash curl wget git \
    openjdk17-jre-headless \
    python3 py3-pip \
    nodejs npm \
    && rm -rf /var/cache/apk/*

# Download PlantUML
RUN wget -O /opt/plantuml.jar \
    "https://github.com/plantuml/plantuml/releases/latest/download/plantuml.jar"

# Install minimal Python dependencies
RUN pip install --no-cache-dir --no-compile --break-system-packages \
    pyyaml==6.0.1 \
    jinja2==3.1.2 \
    requests==2.31.0

# Install minimal Node.js tools
RUN npm install -g --production \
    dependency-cruiser@15.0.0

# Create dynamic language installer script
RUN cat > /opt/install-language.sh << 'EOF'
#!/bin/bash
LANG=$1
case $LANG in
  "java")
    apk add --no-cache maven
    ;;
  "go")
    apk add --no-cache go
    ;;
  "dotnet")
    # Install .NET runtime only when needed
    wget -O /tmp/dotnet-install.sh https://dot.net/v1/dotnet-install.sh
    chmod +x /tmp/dotnet-install.sh
    /tmp/dotnet-install.sh --runtime dotnet --version 6.0.0 --install-dir /opt/dotnet
    export PATH="/opt/dotnet:$PATH"
    ;;
  "ruby")
    apk add --no-cache ruby
    ;;
  "php")
    apk add --no-cache php
    ;;
  "python-extended")
    pip install --no-cache-dir --break-system-packages pipdeptree poetry
    ;;
  *)
    echo "Language $LANG not supported or already available"
    ;;
esac
EOF

RUN chmod +x /opt/install-language.sh

# Create smart dependency analyzer script
RUN cat > /opt/smart-analyzer.sh << 'EOF'
#!/bin/bash
set -e

WORKSPACE=${1:-/workspace}
echo "🔍 Analyzing repository structure..."

# Detect languages in repository
DETECTED_LANGS=""
[ -f "$WORKSPACE/pom.xml" ] && DETECTED_LANGS="$DETECTED_LANGS java"
[ -f "$WORKSPACE/go.mod" ] && DETECTED_LANGS="$DETECTED_LANGS go"
[ -f "$WORKSPACE"/*.csproj ] && DETECTED_LANGS="$DETECTED_LANGS dotnet"
[ -f "$WORKSPACE/Gemfile" ] && DETECTED_LANGS="$DETECTED_LANGS ruby"
[ -f "$WORKSPACE/composer.json" ] && DETECTED_LANGS="$DETECTED_LANGS php"
[ -f "$WORKSPACE/poetry.lock" ] && DETECTED_LANGS="$DETECTED_LANGS python-extended"

echo "🎯 Detected languages: $DETECTED_LANGS"

# Install only detected languages
for lang in $DETECTED_LANGS; do
  echo "⚡ Installing $lang support..."
  /opt/install-language.sh $lang
done

# Run analysis with loaded languages
exec /usr/local/bin/generate-dependencies.sh
EOF

RUN chmod +x /opt/smart-analyzer.sh

# Set working directory
WORKDIR /workspace

# Copy dependency mapper script
COPY scripts/generate-dependencies.sh /usr/local/bin/generate-dependencies.sh
RUN chmod +x /usr/local/bin/generate-dependencies.sh

# Set memory-efficient environment variables
ENV PLANTUML_JAR=/opt/plantuml.jar
ENV INPUT_INPUT_PATH=/workspace
ENV INPUT_OUTPUT_PATH=/workspace/docs/diagrams/dependencies
ENV INPUT_PACKAGE_MANAGERS=npm,maven,pip,composer,go,nuget
ENV INPUT_INCLUDE_DEV_DEPENDENCIES=false

# Memory optimization settings
ENV NODE_OPTIONS="--max-old-space-size=256"
ENV JAVA_OPTS="-Xmx128m -XX:+UseG1GC"
ENV PYTHONOPTIMIZE=2

# Lightweight health check
HEALTHCHECK --interval=60s --timeout=5s --start-period=10s --retries=2 \
    CMD java -Xmx32m -jar $PLANTUML_JAR -version > /dev/null || exit 1

# Use smart analyzer as entry point
CMD ["/opt/smart-analyzer.sh"]
