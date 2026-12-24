#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODULE="${ROOT}/json_handler_test.so"
WORKDIR="$(mktemp -d)"
chmod 755 "$WORKDIR"
SOCKET="${WORKDIR}/fastcgi.sock"
DAEMON_PIDFILE="${WORKDIR}/fastcgi.pid"
NGINX_PIDFILE="${WORKDIR}/nginx.pid"
PORT=18001

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

cleanup() {
    if [[ -f "$NGINX_PIDFILE" ]]; then
        sudo kill "$(sudo cat "$NGINX_PIDFILE")" >/dev/null 2>&1 || true
    fi
    if [[ -f "$DAEMON_PIDFILE" ]]; then
        sudo kill "$(sudo cat "$DAEMON_PIDFILE")" >/dev/null 2>&1 || true
    fi
    rm -rf "$WORKDIR"
}
trap cleanup EXIT

if [[ ! -f "$MODULE" ]]; then
    fail "missing ${MODULE}; build it before running handler tests"
fi
if [[ ! -x /usr/app/sbin/fastcgi-daemon2 ]]; then
    fail "fastcgi-daemon2 is not installed"
fi
if ! command -v nginx >/dev/null || ! command -v curl >/dev/null; then
    fail "nginx and curl are required for handler tests"
fi

cat > "${WORKDIR}/fastcgi.conf" <<EOF
<?xml version="1.0" ?>
<fastcgi>
    <daemon>
        <endpoint>
            <socket>${SOCKET}</socket>
            <threads>2</threads>
            <backlog>16</backlog>
        </endpoint>
        <pidfile>${DAEMON_PIDFILE}</pidfile>
        <monitor_port>13333</monitor_port>
        <logger component="daemon-logger"/>
    </daemon>
    <pools>
        <pool name="work_pool" threads="2" queue="16"/>
    </pools>
    <modules>
        <module name="json_handler" path="${MODULE}"/>
        <module name="logger" path="/usr/app/lib/fastcgi2/fastcgi2-filelogger.so"/>
    </modules>
    <components>
        <component name="json_handler" type="json_handler:json_handler">
            <logger>daemon-logger</logger>
        </component>
        <component name="daemon-logger" type="logger:logger">
            <level>DEBUG</level>
            <file>${WORKDIR}/daemon.log</file>
            <ident>json-handler-test</ident>
            <pattern>%r [%d] %p %c %x - %m%n</pattern>
        </component>
    </components>
    <handlers>
        <handler url="/json" pool="work_pool">
            <component name="json_handler"/>
        </handler>
    </handlers>
</fastcgi>
EOF

cat > "${WORKDIR}/nginx.conf" <<EOF
worker_processes 1;
pid ${NGINX_PIDFILE};
error_log ${WORKDIR}/nginx.error;
events { worker_connections 32; }
http {
    access_log ${WORKDIR}/nginx.access;
    client_max_body_size 2m;
    server {
        listen ${PORT};
        location / {
            include /etc/nginx/fastcgi_params;
            fastcgi_pass unix:${SOCKET};
        }
    }
}
EOF

sudo LD_LIBRARY_PATH=/usr/app/lib /usr/app/sbin/fastcgi-daemon2 --config="${WORKDIR}/fastcgi.conf" \
    2>&1 | tee "${WORKDIR}/daemon.out" >/dev/null &
for _ in $(seq 1 20); do
    [[ -S "$SOCKET" ]] && break
    sleep 0.1
done
[[ -S "$SOCKET" ]] || fail "FastCGI daemon did not create ${SOCKET}"

sudo nginx -c "${WORKDIR}/nginx.conf" -g 'daemon off;' 2>&1 | tee "${WORKDIR}/nginx.out" >/dev/null &
ready=0
for _ in $(seq 1 20); do
    if curl -sS -o /dev/null "http://127.0.0.1:${PORT}/json" \
        -H 'Content-Type: application/json' --data-binary '{"ping":true}' 2>/dev/null; then
        ready=1
        break
    fi
    sleep 0.1
done
[[ "$ready" -eq 1 ]] || fail "nginx did not become ready on port ${PORT}"

valid_body="$(curl -sS -w '\n%{http_code}' "http://127.0.0.1:${PORT}/json" \
    -H 'Content-Type: application/json' --data-binary '{"a":1}')"
valid_status="${valid_body##*$'\n'}"
valid_json="${valid_body%$'\n'*}"
[[ "$valid_status" == "200" ]] || fail "valid JSON returned HTTP ${valid_status}"
printf '%s\n' "$valid_json" | grep -q '"a": 1' || fail "valid JSON was not pretty-printed"

invalid_status="$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/json" \
    -H 'Content-Type: application/json' --data-binary '{"broken":')"
[[ "$invalid_status" == "400" ]] || fail "invalid JSON returned HTTP ${invalid_status}, expected 400"

get_status="$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/json")"
[[ "$get_status" == "405" ]] || fail "GET returned HTTP ${get_status}, expected 405"

wrong_type_status="$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/json" --data '{"a":1}')"
[[ "$wrong_type_status" == "415" ]] || fail "form-urlencoded POST returned HTTP ${wrong_type_status}, expected 415"

{
    printf '%s' '{"x":"'
    dd if=/dev/zero bs=1024 count=1025 status=none | tr '\0' 'a'
    printf '%s' '"}'
} > "${WORKDIR}/too-big.json"
too_big_status="$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/json" \
    -H 'Content-Type: application/json' --data-binary @"${WORKDIR}/too-big.json")"
[[ "$too_big_status" == "413" ]] || fail "oversized POST returned HTTP ${too_big_status}, expected 413"

grep -q "json_handler loaded" "${WORKDIR}/daemon.log" \
    || grep -q "json_handler loaded" "${WORKDIR}/daemon.out" \
    || fail "handler onLoad did not log through the FastCGI logger"

# Cover the missing-logger failure path in onLoad.
if [[ -f "$NGINX_PIDFILE" ]]; then
    sudo kill "$(sudo cat "$NGINX_PIDFILE")" >/dev/null 2>&1 || true
fi
if [[ -f "$DAEMON_PIDFILE" ]]; then
    sudo kill "$(sudo cat "$DAEMON_PIDFILE")" >/dev/null 2>&1 || true
fi
rm -f "$SOCKET" "$DAEMON_PIDFILE" "$NGINX_PIDFILE"

sed "s|<logger>daemon-logger</logger>|<logger>missing-logger</logger>|" \
    "${WORKDIR}/fastcgi.conf" > "${WORKDIR}/fastcgi-missing-logger.conf"
set +e
sudo LD_LIBRARY_PATH=/usr/app/lib /usr/app/sbin/fastcgi-daemon2 \
    --config="${WORKDIR}/fastcgi-missing-logger.conf" \
    2>&1 | tee "${WORKDIR}/daemon-missing-logger.out" >/dev/null
missing_status=${PIPESTATUS[0]}
set -e
[[ "$missing_status" -ne 0 ]] || fail "daemon started even though the handler logger component was missing"
grep -q "cannot get component missing-logger" "${WORKDIR}/daemon-missing-logger.out" \
    || fail "missing logger component was not reported"

echo "Handler tests passed"
