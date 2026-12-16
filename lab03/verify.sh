#!/bin/sh
set -eu
host=lab03.localhost
ca=/var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt
log=/var/log/caddy/access.json
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

target="https://$host:18443/"
redirect=$(curl --noproxy '*' --resolve "$host:18080:127.0.0.1" \
    -sS -o /dev/null -w '%{http_code} %{redirect_url}' "http://$host:18080/")
printf 'HTTP: %s\n' "$redirect"
test "$redirect" = "308 $target"
status=$(curl --noproxy '*' --resolve "$host:18443:127.0.0.1" --cacert "$ca" \
    -sS -D "$work/headers" -o "$work/body" -w '%{http_code} %{ssl_verify_result}' "$target")
printf 'HTTPS (status, TLS verify result): %s\n' "$status"
test "$status" = '200 0'
tr -d '\r' < "$work/headers" | grep -ix 'X-Lab-Group: K3339'
grep -F 'Привет от Caddy!' "$work/body" > /dev/null
printf 'index.html: expected heading found\n'

openssl s_client -connect 127.0.0.1:18443 -servername "$host" \
    -CAfile "$ca" -verify_hostname "$host" -verify_return_error -showcerts \
    < /dev/null > "$work/peer" 2> "$work/tls.log"
openssl x509 -in "$work/peer" -noout -issuer -ext subjectAltName

python3 - "$log" "$host" <<'PY'
import json
import sys
from pathlib import Path
lines = Path(sys.argv[1]).read_text().splitlines()
for line in reversed(lines):
    entry = json.loads(line)
    request = entry["request"]
    if (request["host"] == sys.argv[2] + ":18443" and
            request["method"] == "GET" and request["uri"] == "/" and
            entry["status"] == 200 and "tls" in request):
        print(f'Access log: {request["method"]} {request["uri"]} {request["proto"]} -> {entry["status"]}')
        break
else:
    raise SystemExit("Matching HTTPS GET missing from access log")
PY
