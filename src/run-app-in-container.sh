#!/usr/bin/env bash
# Run the Alpine CLI image built by run-build-in-docker.sh.
set -euo pipefail

IMAGE="${IMAGE:-sample-cpp-cli-alpine}"

if [[ -t 0 && -t 1 ]]; then
    exec docker run --rm -it "$IMAGE" "$@"
fi

exec docker run --rm -i "$IMAGE" "$@"
