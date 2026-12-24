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

grep -q 'using std::' "$SRC/json_printer.h" \
    && fail "json_printer.h still pollutes includers with using-declarations"
grep -q 'init_logger' "$SRC/json_printer.h" \
    && fail "init_logger still lives in json_printer.h"
grep -q 'log4cxx' "$SRC/json_printer.h" \
    && fail "json_printer.h still depends on log4cxx"
grep -q 'rapidjson' "$SRC/json_printer.h" \
    && fail "json_printer.h still includes RapidJSON"
[[ -f "$SRC/json_logger.cpp" && -f "$SRC/json_printer.cpp" ]] \
    || fail "logger/printer implementations are not split into .cpp files"
grep -q "Can't find logger config file" "$SRC/json_logger.cpp" \
    || fail "logger fallback message still has the 'Can't file' typo"

for makefile in Makefile.ubuntu Makefile.alpine Makefile.tests Makefile.am; do
    grep -q -- '-std=c++14' "$SRC/$makefile" \
        || fail "$makefile does not pin -std=c++14"
done
if grep -q -- '-lgcov' "$SRC/Makefile.ubuntu" "$SRC/Makefile.alpine" "$SRC/Jamroot.jam"; then
    fail "release builds still link gcov"
fi
grep -q -- '-Wall' "$SRC/Makefile.ubuntu" \
    || fail "Makefile.ubuntu does not enable -Wall"
grep -q -- '-Wall' "$SRC/Makefile.tests" \
    || fail "Makefile.tests does not enable -Wall"
grep -A1 'alpine-cpp-app-run:' "$SRC/Makefile.docker" | grep -q 'alpine-cpp-app:latest' \
    || fail "alpine-cpp-app-run does not start the Alpine image"

grep -q 'Unknown Exception\\n' "$SRC/main.cpp" \
    || fail "unknown-exception path is missing a trailing newline"
grep -q 'nullptr' "$SRC/json_handler.cpp" \
    || fail "json_handler.cpp does not initialize logger_ with nullptr"
grep -q 'override' "$SRC/json_handler.cpp" \
    || fail "json_handler.cpp does not use override"
[[ ! -f "$SRC/hello.cpp" ]] || fail "unused hello.cpp is still in src/"

grep -q 'sha256sum -c' "$SRC/Dockerfile.alpine" \
    || fail "Dockerfile.alpine does not checksum the log4cxx archive"
grep -q 'sha256sum -c' "$SRC/Dockerfile-alpine-cpp-env.build" \
    || fail "Dockerfile-alpine-cpp-env.build does not checksum the log4cxx archive"
grep -q 'json_printer.cpp' "$SRC/Dockerfile.ubuntu" \
    || fail "Dockerfile.ubuntu does not COPY json_printer.cpp"
grep -q 'json_printer.cpp' "$SRC/Dockerfile.alpine" \
    || fail "Dockerfile.alpine does not COPY json_printer.cpp"

echo "Packaging tests passed"
