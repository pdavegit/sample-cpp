#!/usr/bin/env bash
# POST the sample gzip JSON file to the local FastCGI service.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8001}"

gzip -dc "${ROOT}/input.json.gz" | curl -sS -f "http://${HOST}:${PORT}/json" \
    -H 'Content-Type: application/json' --data-binary @-
