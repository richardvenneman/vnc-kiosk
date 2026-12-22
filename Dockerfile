# A browser kiosk over VNC: one TigerVNC X server, one full-screen Chromium.
FROM debian:stable-slim@sha256:09afc6087a444deec19abd798c3329eb75ced50e45e37455e4fe638ef4bc84db

RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
        chromium \
        fonts-dejavu-core \
        fonts-noto-color-emoji \
        fonts-noto-core \
        tigervnc-standalone-server \
        tigervnc-tools \
        tini \
        tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --uid 1000 --create-home kiosk

COPY entrypoint.sh healthcheck.sh /usr/local/bin/

LABEL org.opencontainers.image.source=https://github.com/richardvenneman/vnc-kiosk

ENV VNC_RESOLUTION=1024x768 \
    START_URL=about:blank

EXPOSE 5900
VOLUME /profile
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s CMD ["healthcheck.sh"]
ENTRYPOINT ["tini", "-g", "--", "entrypoint.sh"]
