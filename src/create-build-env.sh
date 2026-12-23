#!/usr/bin/env bash
# Build the Ubuntu and Alpine environment images and the FastCGI app image.
# Pass --push to publish those images after they build.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

PUSH=0
if [[ "${1:-}" == "--push" ]]; then
    PUSH=1
elif [[ $# -gt 0 ]]; then
    echo "Usage: $0 [--push]" >&2
    exit 1
fi

docker build -t prashantdave/ubuntu-cpp-env:24.04 -f Dockerfile-ubuntu-cpp-env.build .
docker build -t prashantdave/ubuntu-cpp-fcgi-env:24.04 -f Dockerfile-ubuntu-cpp-fcgi-env.build .
docker build -t prashantdave/alpine-cpp-env:latest -f Dockerfile-alpine-cpp-env.build .
docker build -t prashantdave/ubuntu-cpp-fcgi:24.04 -f Dockerfile-ubuntu-cpp-fcgi-app.build .

if [[ "$PUSH" -eq 1 ]]; then
    docker push prashantdave/ubuntu-cpp-env:24.04
    docker push prashantdave/ubuntu-cpp-fcgi-env:24.04
    docker push prashantdave/alpine-cpp-env:latest
    docker push prashantdave/ubuntu-cpp-fcgi:24.04
fi
