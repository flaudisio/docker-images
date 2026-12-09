# syntax=docker/dockerfile:1

# NOTE: see 'docker-bake.override.hcl' for common configuration

ARG atlantis_tag=undefined
ARG caddy_tag=undefined

FROM caddy:${caddy_tag} AS caddy-base

FROM ghcr.io/runatlantis/atlantis:${atlantis_tag} AS atlantis-base

FROM alpine:3.24

ARG s6_overlay_version=3.2.3.2

# hadolint ignore=DL4006
RUN set -ex \
 && DL_ARCH="$( arch )" \
 && wget -q -O - "https://github.com/just-containers/s6-overlay/releases/download/v${s6_overlay_version}/s6-overlay-noarch.tar.xz" \
        | tar -C / -Jxp -f - \
 && wget -q -O - "https://github.com/just-containers/s6-overlay/releases/download/v${s6_overlay_version}/s6-overlay-${DL_ARCH}.tar.xz" \
        | tar -C / -Jxp -f -

# The mirror proxy needs almost nothing: certificates and time zones are all a
# TLS reverse proxy and a Terraform run require from the base image.
RUN set -ex \
 && apk add --no-cache \
        ca-certificates \
        curl \
        tzdata

# atlantis keeps the uid/gid from the upstream image (100/1000), so containers
# moved over from ghcr.io/runatlantis/atlantis keep working with the same
# volume ownership. caddy runs as a dedicated unprivileged user.
RUN set -ex \
 && addgroup -g 1000 atlantis \
 && adduser -D -u 100 -h /home/atlantis -G atlantis atlantis \
 && addgroup -g 800 caddy \
 && adduser -D -u 800 -G caddy caddy \
 && mkdir -p /home/caddy \
 && chown caddy:caddy /home/caddy /home/atlantis

COPY --from=caddy-base --chown=root:root --chmod=0755 /usr/bin/caddy /usr/bin/caddy
# conftest and git-lfs are used by Atlantis policy checks and LFS-backed repos;
# terraform itself is still downloaded at runtime by Atlantis.
COPY --from=atlantis-base --chown=root:root --chmod=0755 /usr/local/bin/atlantis /usr/local/bin/atlantis
COPY --from=atlantis-base --chown=root:root --chmod=0755 /usr/local/bin/conftest /usr/local/bin/conftest
COPY --from=atlantis-base --chown=root:root --chmod=0755 /usr/bin/git-lfs /usr/bin/git-lfs

COPY s6-overlay/ /etc/s6-overlay/
COPY --chown=root:caddy --chmod=u=rwX,g=rX,o= Caddyfile /etc/caddy/Caddyfile
COPY --chmod=0755 mirrorrc.sh /usr/local/bin/mirrorrc.sh

ENV CADDY_HOST="localhost" \
    CADDY_PORT="8443" \
    CADDY_LOG_LEVEL="info" \
    CADDY_LOG_FORMAT="json" \
    CADDY_LOG_FORMAT_LEVEL_FORMAT="upper"

ENV TFRC_MIRROR_HEADER="X-FTF-Token" \
    TFRC_MIRROR_UPSTREAM="" \
    TFRC_MIRROR_PORT="18443"

# Atlantis keeps its data in /home/atlantis/.atlantis, as in the upstream image,
# and its reproduced CLI configuration as ~/.terraformrc. The trust bundle
# Atlantis and Terraform read is the system store plus Caddy's local CA.
ENV ATLANTIS_DATA_DIR="/home/atlantis/.atlantis" \
    ATLANTIS_TF_DOWNLOAD="true" \
    SSL_CERT_FILE="/home/atlantis/.terraformrc-trust.pem"

VOLUME /home/atlantis/.atlantis

EXPOSE 4141 8443

HEALTHCHECK --interval=5m --timeout=3s \
    CMD curl -fsk "https://localhost:${CADDY_PORT}/healthz" || exit 1

ENTRYPOINT ["/init"]
CMD ["server"]
