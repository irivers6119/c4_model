FROM ubuntu:22.04

# Install system dependencies
RUN apt-get update && apt-get install -y \
    openjdk-17-jre-headless \
    python3 \
    python3-pip \
    git \
    curl \
    jq \
    graphviz \
    imagemagick \
    ca-certificates \
    gnupg \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 20 (required for Mermaid CLI)
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y nodejs

# Install PlantUML
RUN mkdir -p /opt/plantuml && \
    curl -L https://github.com/plantuml/plantuml/releases/latest/download/plantuml.jar \
    -o /opt/plantuml/plantuml.jar

# Install Mermaid CLI
RUN npm install -g @mermaid-js/mermaid-cli

# Create working directory
WORKDIR /workspace

# Copy scripts
COPY scripts/ /usr/local/bin/
RUN chmod +x /usr/local/bin/*.sh

# Set environment variables
ENV PLANTUML_JAR=/opt/plantuml/plantuml.jar
ENV INPUT_PATH=/workspace
ENV OUTPUT_PATH=/workspace/docs

# Default command
CMD ["/usr/local/bin/diagram-generator.sh"]
