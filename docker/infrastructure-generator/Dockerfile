# Infrastructure Generator Docker Image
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
    jq \
    yq \
    && rm -rf /var/lib/apt/lists/*

# Install PlantUML
RUN mkdir -p /opt/plantuml && \
    wget -O /opt/plantuml/plantuml.jar \
    "https://github.com/plantuml/plantuml/releases/latest/download/plantuml.jar"

# Install Terraform
RUN wget -O terraform.zip https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip && \
    unzip terraform.zip && \
    mv terraform /usr/local/bin/ && \
    rm terraform.zip

# Install Azure CLI
RUN curl -sL https://aka.ms/InstallAzureCLIDeb | bash

# Install AWS CLI
RUN curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip" && \
    unzip awscliv2.zip && \
    ./aws/install && \
    rm -rf aws awscliv2.zip

# Install Google Cloud CLI
RUN echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | \
    tee -a /etc/apt/sources.list.d/google-cloud-sdk.list && \
    curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | \
    apt-key --keyring /usr/share/keyrings/cloud.google.gpg add - && \
    apt-get update && \
    apt-get install -y google-cloud-cli && \
    rm -rf /var/lib/apt/lists/*

# Install kubectl
RUN curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" && \
    chmod +x kubectl && \
    mv kubectl /usr/local/bin/

# Install Helm
RUN curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Install Python analysis tools
RUN pip3 install \
    pyyaml \
    jinja2 \
    boto3 \
    azure-mgmt-resource \
    google-cloud-resource-manager \
    kubernetes

# Create working directory
WORKDIR /workspace

# Copy infrastructure generator script
COPY scripts/generate-infrastructure.sh /usr/local/bin/generate-infrastructure.sh
RUN chmod +x /usr/local/bin/generate-infrastructure.sh

# Set environment variables
ENV PLANTUML_JAR=/opt/plantuml/plantuml.jar
ENV INPUT_INPUT_PATH=/workspace
ENV INPUT_OUTPUT_PATH=/workspace/docs/diagrams/infrastructure
ENV INPUT_CLOUD_PROVIDERS=aws,azure,gcp
ENV INPUT_INCLUDE_NETWORKING=true
ENV INPUT_INCLUDE_SECURITY_GROUPS=true

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD java -jar $PLANTUML_JAR -version && terraform version && kubectl version --client || exit 1

# Default command
CMD ["/usr/local/bin/generate-infrastructure.sh"]
