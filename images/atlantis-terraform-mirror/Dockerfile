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

# A TLS proxy and a Terraform run need little from the base image: certificates
# to trust the proxy, time zones, and the git and shell command line Atlantis
# runs itself. Atlantis brings everything else with its own binaries and still
# downloads Terraform at runtime.
RUN set -ex \
 && apk add --no-cache \
        bash \
        ca-certificates \
        curl \
        git \
        openssh-client \
        tzdata

# atlantis keeps the uid/gid it has in the upstream image (100/1000), so a
# container moved over from ghcr.io/runatlantis/atlantis finds its volumes
# owned by the same user. caddy runs as a dedicated unprivileged user, and
# /init keeps the root it needs to hand each service its own identity.
RUN set -ex \
 && addgroup -g 1000 atlantis \
 && adduser -D -u 100 -h /home/atlantis -G atlantis atlantis \
 && addgroup -g 800 caddy \
 && adduser -D -u 800 -G caddy caddy \
 && mkdir -p /home/caddy \
 && chown caddy:caddy /home/caddy \
 && chown atlantis:atlantis /home/atlantis

COPY --from=caddy-base --chown=root:root --chmod=0755 /usr/bin/caddy /usr/bin/caddy
# conftest and git-lfs come from the upstream image because Atlantis needs them
# beside the binary; terraform itself is still downloaded at runtime.
COPY --from=atlantis-base --chown=root:root --chmod=0755 /usr/local/bin/atlantis /usr/local/bin/atlantis
COPY --from=atlantis-base --chown=root:root --chmod=0755 /usr/local/bin/conftest /usr/local/bin/conftest
COPY --from=atlantis-base --chown=root:root --chmod=0755 /usr/bin/git-lfs /usr/bin/git-lfs

COPY s6-overlay/ /etc/s6-overlay/
COPY --chmod=0755 mirrorrc.sh /usr/local/bin/mirrorrc.sh
COPY --chmod=0755 trust.sh /usr/local/bin/trust.sh

# The proxy listens on a loopback-only port with a certificate issued by Caddy's
# own local CA: no ACME account, no DNS name and no mounted certificate. Only
# $CADDY_PORT needs to leave the container if you want to reach the proxy
# directly; Atlantis itself talks to it in-process.
ENV CADDY_HOST="localhost" \
    CADDY_PORT="8443" \
    CADDY_CONFIG="/run/caddy/Caddyfile" \
    CADDY_INTERNAL_ROOT="/home/caddy/.local/share/caddy/pki/authorities/local/root.crt" \
    CADDY_CA_WAIT="30" \
    CADDY_LOG_LEVEL="info" \
    CADDY_LOG_FORMAT="json" \
    CADDY_LOG_FORMAT_LEVEL_FORMAT="upper"

# TFRC_MIRROR_URL and TFRC_MIRROR_TOKEN are required at runtime and are only
# read by Caddy: the token is injected into the proxied requests and never
# written into the CLI configuration. The atlantis service drops the token from
# its own environment before it starts.
ENV TFRC_MIRROR_HEADER="X-FTF-Token"

# Atlantis keeps its data in /home/atlantis/.atlantis, as in the upstream image,
# and reads the trust bundle and the CLI configuration that the mirrorrc oneshot
# generates on every start. Both sit next to it because Terraform needs the CA
# that signs the proxy certificate in order to reach the mirror.
ENV ATLANTIS_UID="100" \
    ATLANTIS_GID="1000" \
    ATLANTIS_DATA_DIR="/home/atlantis/.atlantis" \
    ATLANTIS_TF_DOWNLOAD="true" \
    SSL_CERT_FILE="/home/atlantis/.terraformrc-trust.pem" \
    S6_BEHAVIOUR_IF_STAGE2_FAILS="2"

EXPOSE 4141 8443

HEALTHCHECK --interval=5m --timeout=3s \
    CMD curl -fs "http://localhost:${ATLANTIS_PORT:-4141}/healthz" \
     && curl -fsk "https://localhost:${CADDY_PORT}/healthz" || exit 1

# Both long-running processes are supervised services, so there is no CMD: the
# container lives until it is stopped, and Atlantis is configured through its
# ATLANTIS_* variables (or ATLANTIS_CONFIG, which maps to --config).
ENTRYPOINT ["/init"]
