# ERD Generator Docker Image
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
    sqlite3 \
    postgresql-client \
    mysql-client \
    && rm -rf /var/lib/apt/lists/*

# Install PlantUML
RUN mkdir -p /opt/plantuml && \
    wget -O /opt/plantuml/plantuml.jar \
    "https://github.com/plantuml/plantuml/releases/latest/download/plantuml.jar"

# Install Python analysis tools
RUN pip3 install \
    sqlparse \
    sqlalchemy \
    django \
    mysqlclient \
    psycopg2-binary \
    pyodbc \
    cx_Oracle \
    pymongo \
    pyyaml \
    jinja2

# Install Node.js analysis tools
RUN npm install -g \
    sql-parser \
    @typescript-eslint/parser \
    typescript

# Create working directory
WORKDIR /workspace

# Copy ERD generator script
COPY scripts/generate-erd.sh /usr/local/bin/generate-erd.sh
RUN chmod +x /usr/local/bin/generate-erd.sh

# Set environment variables
ENV PLANTUML_JAR=/opt/plantuml/plantuml.jar
ENV INPUT_INPUT_PATH=/workspace
ENV INPUT_OUTPUT_PATH=/workspace/docs/diagrams/erd
ENV INPUT_DATABASE_TYPES=mysql,postgresql,sqlite,oracle,sqlserver

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD java -jar $PLANTUML_JAR -version || exit 1

# Default command
CMD ["/usr/local/bin/generate-erd.sh"]
