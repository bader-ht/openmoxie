# Pin so broker log phrasing (connect/disconnect) doesn't drift under :latest.
# Hub tags for 2.1.x use the -alpine suffix (2.1.2 alone is not published).
FROM eclipse-mosquitto:2.1.2-alpine

USER root
RUN apk add --no-cache openssl
COPY ./scripts/start-mqtt.sh /usr/local/bin/openmoxie-mqtt

# Copy config from openmoxie
COPY ./site/data/openmoxie.conf /mosquitto/config/mosquitto.conf

CMD ["sh", "/usr/local/bin/openmoxie-mqtt", "mosquitto", "-c", "/mosquitto/config/mosquitto.conf"]