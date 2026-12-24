#!/usr/bin/env bash
set -euo pipefail

SRC="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$SRC/.." && pwd)"

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

grep -q 'git submodule update --init' "$ROOT/Jenkinsfile" \
    || fail "Jenkinsfile does not initialize git submodules"

env_line="$(grep -n 'Dockerfile-ubuntu-cpp-env.build' "$ROOT/Jenkinsfile" | head -1 | cut -d: -f1)"
fcgi_env_line="$(grep -n 'Dockerfile-ubuntu-cpp-fcgi-env.build' "$ROOT/Jenkinsfile" | head -1 | cut -d: -f1)"
app_line="$(grep -n 'Dockerfile-ubuntu-cpp-fcgi-app.build' "$ROOT/Jenkinsfile" | head -1 | cut -d: -f1)"
[[ -n "$env_line" && -n "$fcgi_env_line" && -n "$app_line" ]] \
    || fail "Jenkinsfile does not build Ubuntu env, FastCGI env, and app images"
[[ "$env_line" -lt "$fcgi_env_line" && "$fcgi_env_line" -lt "$app_line" ]] \
    || fail "Jenkinsfile does not build env images before the FastCGI app image"

pin="$(git -C "$ROOT" rev-parse :src/thirdparty/Fastcgi-Daemon)"
[[ "$pin" == "d9a45d3c20d72068bd0bacad2f9880a6d722b5e1" ]] \
    || fail "FastCGI submodule pin is ${pin}, expected d9a45d3c20d72068bd0bacad2f9880a6d722b5e1"
grep -q 'github.com/pdavegit/Fastcgi-Daemon.git' "$ROOT/.gitmodules" \
    || fail ".gitmodules does not point at pdavegit/Fastcgi-Daemon"

grep -q 'client_max_body_size 1m' "$SRC/nginx-fastcgi" \
    || fail "nginx-fastcgi does not cap bodies at 1m"
grep -q 'client_max_body_size 1m' "$SRC/nginx-fcgi.conf" \
    || fail "nginx-fcgi.conf does not cap bodies at 1m"
grep -q '512M' "$SRC/nginx-fastcgi" "$SRC/nginx-fcgi.conf" \
    && fail "nginx still allows 512M bodies"

grep -q 'kMaxJsonInputBytes = 1024 \* 1024' "$SRC/json_printer.h" \
    || fail "handler size limit is not 1 MiB"

echo "Packaging tests passed"
