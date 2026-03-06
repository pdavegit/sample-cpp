FROM ubuntu:22.04

# Install build essentials and tools (same commands work on Debian)
RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    git \
    wget \
    curl \
    vim \
    nano \
    gdb \
    valgrind \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

# Install VS Code server dependencies
RUN apt-get update && apt-get install -y \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Create a non-root user for development
RUN useradd -m -s /bin/bash vscode && \
    apt-get update && \
    apt-get install -y sudo && \
    echo vscode ALL=\(ALL\) NOPASSWD:ALL > /etc/sudoers.d/vscode && \
    chmod 0440 /etc/sudoers.d/vscode && \
    rm -rf /var/lib/apt/lists/*

USER vscode
WORKDIR /workspace
