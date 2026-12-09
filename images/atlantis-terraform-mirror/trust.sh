#!/command/with-contenv sh
# shellcheck shell=sh
#
# Runs before Atlantis: assembles the trust bundle Terraform reads through
# SSL_CERT_FILE so the locally served proxy certificate verifies.
#
# The bundle is the system store plus Caddy's local CA root. Caddy mints that
# root on its first start, so this waits for it rather than depending on startup
# order. Failing to find it is fatal: without it every provider install would
# fail with an opaque x509 error, and s6 stops the container on a failed oneshot
# because the image sets S6_BEHAVIOUR_IF_STAGE2_FAILS=2.

set -eu

HOME_DIR="${HOME:-/home/atlantis}"
TFRC_TRUST="${SSL_CERT_FILE:-${HOME_DIR}/.terraformrc-trust.pem}"
SYSTEM_BUNDLE="/etc/ssl/certs/ca-certificates.crt"
CADDY_ROOT="${CADDY_INTERNAL_ROOT:-/home/caddy/.local/share/caddy/pki/authorities/local/root.crt}"
CADDY_WAIT="${CADDY_CA_WAIT:-30}"

log() {
    printf 'atlantis-trust: %s\n' "$*" >&2
}

wait_for_local_ca() {
    waited=0
    while [ ! -f "${CADDY_ROOT}" ]; do
        if [ "${waited}" -ge "${CADDY_WAIT}" ]; then
            log "internal CA still missing at ${CADDY_ROOT} after ${CADDY_WAIT}s"
            return 1
        fi
        sleep 1
        waited=$(( waited + 1 ))
    done
}

install_trust_bundle() {
    [ -f "${SYSTEM_BUNDLE}" ] || { log "missing ${SYSTEM_BUNDLE}"; return 1; }
    tmp="$( mktemp )"
    cat "${SYSTEM_BUNDLE}" >"${tmp}"
    printf '\n' >>"${tmp}"
    cat "${CADDY_ROOT}" >>"${tmp}"
    if [ -f "${TFRC_TRUST}" ] && cmp -s "${tmp}" "${TFRC_TRUST}"; then
        rm -f "${tmp}"
        return 0
    fi
    install -D -m 0644 "${tmp}" "${TFRC_TRUST}"
    # This oneshot runs as root; Terraform reads the bundle as the atlantis user.
    # Best effort, because a container started with --user cannot chown.
    chown "${ATLANTIS_UID:-100}:${ATLANTIS_GID:-1000}" "${TFRC_TRUST}" 2>/dev/null \
        || log "left ${TFRC_TRUST} owned by $( id -un )"
    rm -f "${tmp}"
    log "wrote ${TFRC_TRUST}"
}

wait_for_local_ca
install_trust_bundle
