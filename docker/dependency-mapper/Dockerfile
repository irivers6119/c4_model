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
RUN echo '#!/bin/bash' > /opt/install-language.sh && \
    echo 'LANG=$1' >> /opt/install-language.sh && \
    echo 'case $LANG in' >> /opt/install-language.sh && \
    echo '  "java")' >> /opt/install-language.sh && \
    echo '    apk add --no-cache maven' >> /opt/install-language.sh && \
    echo '    ;;' >> /opt/install-language.sh && \
    echo '  "go")' >> /opt/install-language.sh && \
    echo '    apk add --no-cache go' >> /opt/install-language.sh && \
    echo '    ;;' >> /opt/install-language.sh && \
    echo '  "dotnet")' >> /opt/install-language.sh && \
    echo '    wget -O /tmp/dotnet-install.sh https://dot.net/v1/dotnet-install.sh' >> /opt/install-language.sh && \
    echo '    chmod +x /tmp/dotnet-install.sh' >> /opt/install-language.sh && \
    echo '    /tmp/dotnet-install.sh --runtime dotnet --version 6.0.0 --install-dir /opt/dotnet' >> /opt/install-language.sh && \
    echo '    export PATH="/opt/dotnet:$PATH"' >> /opt/install-language.sh && \
    echo '    ;;' >> /opt/install-language.sh && \
    echo '  "ruby")' >> /opt/install-language.sh && \
    echo '    apk add --no-cache ruby' >> /opt/install-language.sh && \
    echo '    ;;' >> /opt/install-language.sh && \
    echo '  "php")' >> /opt/install-language.sh && \
    echo '    apk add --no-cache php' >> /opt/install-language.sh && \
    echo '    ;;' >> /opt/install-language.sh && \
    echo '  "python-extended")' >> /opt/install-language.sh && \
    echo '    pip install --no-cache-dir --break-system-packages pipdeptree poetry' >> /opt/install-language.sh && \
    echo '    ;;' >> /opt/install-language.sh && \
    echo '  *)' >> /opt/install-language.sh && \
    echo '    echo "Language $LANG not supported or already available"' >> /opt/install-language.sh && \
    echo '    ;;' >> /opt/install-language.sh && \
    echo 'esac' >> /opt/install-language.sh

RUN chmod +x /opt/install-language.sh

# Create smart dependency analyzer script
RUN echo '#!/bin/bash' > /opt/smart-analyzer.sh && \
    echo 'set -e' >> /opt/smart-analyzer.sh && \
    echo '' >> /opt/smart-analyzer.sh && \
    echo 'WORKSPACE=${1:-/workspace}' >> /opt/smart-analyzer.sh && \
    echo 'echo "🔍 Analyzing repository structure..."' >> /opt/smart-analyzer.sh && \
    echo '' >> /opt/smart-analyzer.sh && \
    echo '# Detect languages in repository' >> /opt/smart-analyzer.sh && \
    echo 'DETECTED_LANGS=""' >> /opt/smart-analyzer.sh && \
    echo '[ -f "$WORKSPACE/pom.xml" ] && DETECTED_LANGS="$DETECTED_LANGS java"' >> /opt/smart-analyzer.sh && \
    echo '[ -f "$WORKSPACE/go.mod" ] && DETECTED_LANGS="$DETECTED_LANGS go"' >> /opt/smart-analyzer.sh && \
    echo '[ -f "$WORKSPACE"/*.csproj ] && DETECTED_LANGS="$DETECTED_LANGS dotnet"' >> /opt/smart-analyzer.sh && \
    echo '[ -f "$WORKSPACE/Gemfile" ] && DETECTED_LANGS="$DETECTED_LANGS ruby"' >> /opt/smart-analyzer.sh && \
    echo '[ -f "$WORKSPACE/composer.json" ] && DETECTED_LANGS="$DETECTED_LANGS php"' >> /opt/smart-analyzer.sh && \
    echo '[ -f "$WORKSPACE/poetry.lock" ] && DETECTED_LANGS="$DETECTED_LANGS python-extended"' >> /opt/smart-analyzer.sh && \
    echo '' >> /opt/smart-analyzer.sh && \
    echo 'echo "🎯 Detected languages: $DETECTED_LANGS"' >> /opt/smart-analyzer.sh && \
    echo '' >> /opt/smart-analyzer.sh && \
    echo '# Install only detected languages' >> /opt/smart-analyzer.sh && \
    echo 'for lang in $DETECTED_LANGS; do' >> /opt/smart-analyzer.sh && \
    echo '  echo "⚡ Installing $lang support..."' >> /opt/smart-analyzer.sh && \
    echo '  /opt/install-language.sh $lang' >> /opt/smart-analyzer.sh && \
    echo 'done' >> /opt/smart-analyzer.sh && \
    echo '' >> /opt/smart-analyzer.sh && \
    echo '# Run analysis with loaded languages' >> /opt/smart-analyzer.sh && \
    echo 'exec /usr/local/bin/generate-dependencies.sh' >> /opt/smart-analyzer.sh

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
