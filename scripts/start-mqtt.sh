#!/bin/sh
set -eu
umask 077

store=${MQTT_TLS_DIR:-/mosquitto/data/tls}
san="DNS:mqtt,DNS:localhost${MQTT_TLS_SAN:+,$MQTT_TLS_SAN}"
mkdir -p "$store"
chmod 700 "$store"
pem="$store/broker.pem"

# Keep the identity across container replacements. Rotate on startup only,
# before Mosquitto starts, and publish the cert/key pair as one atomic file.
if [ ! -s "$pem" ] || ! openssl x509 -in "$pem" -noout -checkend 2592000 >/dev/null 2>&1; then
    tmp=$(mktemp -d "$store/.new.XXXXXX")
    trap 'rm -rf "$tmp"' EXIT
    openssl req -new -x509 -newkey rsa:2048 -sha256 -nodes -days 1825 \
        -subj /CN=OpenMoxie-MQTT \
        -addext 'basicConstraints=critical,CA:FALSE' \
        -addext 'extendedKeyUsage=serverAuth' \
        -addext "subjectAltName=$san" \
        -keyout "$tmp/key.pem" -out "$tmp/cert.pem"
    cat "$tmp/cert.pem" "$tmp/key.pem" > "$tmp/broker.pem"
    mv -f "$tmp/broker.pem" "$pem"
    rm -rf "$tmp"
    trap - EXIT
fi
chmod 600 "$pem"
if [ "$(id -u)" = 0 ]; then
    chown mosquitto:mosquitto "$store" "$pem"
fi
exec "$@"
