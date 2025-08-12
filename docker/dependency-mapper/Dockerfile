# Dependency Mapper Docker Image
FROM ubuntu:22.04

# Avoid interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install system dependencies
RUN apt-get update && apt-get install -y \
    openjdk-17-jdk \
    python3 \
    python3-pip \
    python3-venv \
    nodejs \
    npm \
    curl \
    wget \
    unzip \
    git \
    maven \
    gradle \
    golang-go \
    ruby \
    php \
    composer \
    && rm -rf /var/lib/apt/lists/*

# Install PlantUML
RUN mkdir -p /opt/plantuml && \
    wget -O /opt/plantuml/plantuml.jar \
    "https://github.com/plantuml/plantuml/releases/latest/download/plantuml.jar"

# Install Python analysis tools
RUN pip3 install \
    pipdeptree \
    pipenv \
    poetry \
    setuptools \
    wheel \
    pyyaml \
    jinja2 \
    requests

# Install Node.js analysis tools
RUN npm install -g \
    npm-check-updates \
    dependency-cruiser \
    madge \
    @typescript-eslint/parser \
    typescript

# Install .NET CLI
RUN wget https://packages.microsoft.com/config/ubuntu/22.04/packages-microsoft-prod.deb -O packages-microsoft-prod.deb && \
    dpkg -i packages-microsoft-prod.deb && \
    rm packages-microsoft-prod.deb && \
    apt-get update && \
    apt-get install -y dotnet-sdk-6.0 && \
    rm -rf /var/lib/apt/lists/*

# Create working directory
WORKDIR /workspace

# Copy dependency mapper script
COPY scripts/generate-dependencies.sh /usr/local/bin/generate-dependencies.sh
RUN chmod +x /usr/local/bin/generate-dependencies.sh

# Set environment variables
ENV PLANTUML_JAR=/opt/plantuml/plantuml.jar
ENV INPUT_INPUT_PATH=/workspace
ENV INPUT_OUTPUT_PATH=/workspace/docs/diagrams/dependencies
ENV INPUT_PACKAGE_MANAGERS=npm,maven,pip,composer,go,nuget
ENV INPUT_INCLUDE_DEV_DEPENDENCIES=false

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD java -jar $PLANTUML_JAR -version && python3 --version && node --version || exit 1

# Default command
CMD ["/usr/local/bin/generate-dependencies.sh"]
