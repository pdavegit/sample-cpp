#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${ROOT}/main_app"
WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

expect_status() {
    local expected="$1"
    shift
    set +e
    "$@" >"${WORKDIR}/stdout" 2>"${WORKDIR}/stderr"
    local status=$?
    set -e
    if [[ "$status" -ne "$expected" ]]; then
        echo "stdout:" >&2
        cat "${WORKDIR}/stdout" >&2
        echo "stderr:" >&2
        cat "${WORKDIR}/stderr" >&2
        fail "expected exit ${expected}, got ${status}: $*"
    fi
}

if [[ ! -x "$APP" ]]; then
    fail "missing ${APP}; build it before running CLI tests"
fi

cd "$ROOT"

expect_status 0 "$APP" --help
grep -q "Usage:" "${WORKDIR}/stdout" || fail "--help did not print usage"
grep -q "main_app" "${WORKDIR}/stdout" || fail "--help did not include the program name"
if grep -q "Usage: program " "${WORKDIR}/stdout"; then
    fail "--help still uses the placeholder name 'program'"
fi

expect_status 1 "$APP"
grep -q "required" "${WORKDIR}/stderr" || fail "missing options did not report a required-option error"

expect_status 0 "$APP" --input input.json.gz --output "${WORKDIR}/pretty.json"
diff -u output.json "${WORKDIR}/pretty.json" || fail "happy-path pretty print did not match output.json"

printf '%s' '{"broken":' | gzip > "${WORKDIR}/invalid.json.gz"
printf '%s' 'keep-me' > "${WORKDIR}/invalid.out"
expect_status 1 "$APP" --input "${WORKDIR}/invalid.json.gz" --output "${WORKDIR}/invalid.out"
grep -q "parse error" "${WORKDIR}/stderr" || fail "invalid JSON did not report a parse failure"
grep -q "keep-me" "${WORKDIR}/invalid.out" || fail "parse failure truncated the existing output file"

expect_status 1 "$APP" --input input.json.gz --output /no/such/dir/out.json
grep -q "Cannot create output file" "${WORKDIR}/stderr" || fail "unwritable output path was not reported"

expect_status 1 "$APP" --input "${WORKDIR}/missing.json.gz" --output "${WORKDIR}/missing.out"
grep -q "Cannot open input file" "${WORKDIR}/stderr" || fail "missing gzip input did not report an open error"
[[ ! -e "${WORKDIR}/missing.out" ]] || fail "missing gzip input created an output file"

printf '%s' '{"a":1}' > "${WORKDIR}/plain.json"
expect_status 1 "$APP" --input "${WORKDIR}/plain.json" --output "${WORKDIR}/plain.out"
grep -q "gzip error" "${WORKDIR}/stderr" || fail "uncompressed input did not report a gzip error"
[[ ! -e "${WORKDIR}/plain.out" ]] || fail "uncompressed input created an output file"

expect_status 1 "$APP" --nope --input input.json.gz --output "${WORKDIR}/unknown.out"
grep -q "unrecognised option" "${WORKDIR}/stderr" || fail "unknown flag did not report an option error"

python3 -c 'import gzip,sys; gzip.open(sys.argv[1],"wb").write(b"{" + b"a"*1048577 + b"}")' \
    "${WORKDIR}/too-big.json.gz"
expect_status 1 "$APP" --input "${WORKDIR}/too-big.json.gz" --output "${WORKDIR}/too-big.out"
grep -q "too large" "${WORKDIR}/stderr" || fail "oversized gzip input was not rejected"
[[ ! -e "${WORKDIR}/too-big.out" ]] || fail "oversized gzip input created an output file"

mkdir -p "${WORKDIR}/noconfig"
cp input.json.gz "${WORKDIR}/noconfig/"
(
    cd "${WORKDIR}/noconfig"
    "$APP" --input input.json.gz --output pretty.json
)
grep -q '"program": "main"' "${WORKDIR}/noconfig/pretty.json" || fail "missing logger config prevented pretty-print"

echo "CLI tests passed"
