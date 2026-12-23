#!/usr/bin/env bash
# Build the Ubuntu and Alpine CLI images.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

docker build -t sample-cpp-cli -f Dockerfile.ubuntu .
docker build -t sample-cpp-cli-alpine -f Dockerfile.alpine .
