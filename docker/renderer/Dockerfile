# Image Renderer Docker Image
FROM ubuntu:22.04

# Avoid interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install system dependencies
RUN apt-get update && apt-get install -y \
    openjdk-17-jdk \
    python3 \
    python3-pip \
    nodejs \
    npm \
    curl \
    wget \
    unzip \
    git \
    imagemagick \
    inkscape \
    graphviz \
    fonts-dejavu \
    fonts-liberation \
    && rm -rf /var/lib/apt/lists/*

# Configure ImageMagick policy for better security
RUN sed -i 's/rights="none" pattern="PDF"/rights="read|write" pattern="PDF"/' /etc/ImageMagick-6/policy.xml

# Install PlantUML
RUN mkdir -p /opt/plantuml && \
    wget -O /opt/plantuml/plantuml.jar \
    "https://github.com/plantuml/plantuml/releases/latest/download/plantuml.jar"

# Install Mermaid CLI
RUN npm install -g @mermaid-js/mermaid-cli

# Install additional fonts for better diagram rendering
RUN apt-get update && apt-get install -y \
    fonts-noto \
    fonts-noto-color-emoji \
    fonts-font-awesome \
    && rm -rf /var/lib/apt/lists/*

# Install Python image processing libraries
RUN pip3 install \
    pillow \
    wand \
    opencv-python-headless \
    matplotlib \
    seaborn

# Create working directory
WORKDIR /workspace

# Copy image renderer script
COPY scripts/render-images.sh /usr/local/bin/render-images.sh
RUN chmod +x /usr/local/bin/render-images.sh

# Set environment variables
ENV PLANTUML_JAR=/opt/plantuml/plantuml.jar
ENV MERMAID_CLI=mmdc
ENV INPUT_INPUT_PATH=/workspace/docs/diagrams
ENV INPUT_OUTPUT_PATH=/workspace/docs/images
ENV INPUT_OUTPUT_FORMATS=png,svg
ENV INPUT_DPI=300
ENV INPUT_THEME=default
ENV INPUT_MAX_WIDTH=4096
ENV INPUT_BACKGROUND_COLOR=white

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD java -jar $PLANTUML_JAR -version && mmdc --version && convert -version || exit 1

# Default command
CMD ["/usr/local/bin/render-images.sh"]
