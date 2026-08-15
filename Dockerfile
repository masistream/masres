FROM bluenviron/mediamtx:1.19.3

USER root
RUN apk add --no-cache ffmpeg bash

COPY mediamtx.yml.template /mediamtx.yml.template
COPY entrypoint.sh /entrypoint.sh
COPY relay.sh /relay.sh
RUN chmod +x /entrypoint.sh /relay.sh

ENTRYPOINT ["/entrypoint.sh"]
