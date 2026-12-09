#!/command/with-contenv bash
# shellcheck shell=bash
#
# Runs before Atlantis: assembles the trust bundle Terraform reads through
# SSL_CERT_FILE so the locally served proxy certificate verifies.
#
# The bundle is the system store plus Caddy's own CA root. Caddy mints that
# root on its first start, so this waits for it rather than depending on startup
# order. Failing to find it is fatal: without it every provider install would
# fail with an opaque x509 error.
#
# Requires bash and s6-overlay's with-contenv, which provides the environment.
# The shebang keeps with-contenv instead of env because the configuration comes
# from the container environment.

set -o pipefail
set -u

: "${ATLANTIS_GID:="1000"}"
: "${ATLANTIS_UID:="100"}"
: "${CADDY_CA_WAIT:="30"}"
: "${CADDY_INTERNAL_ROOT:="/home/caddy/.local/share/caddy/pki/authorities/local/root.crt"}"
: "${SSL_CERT_FILE:=""}"

readonly ATLANTIS_HOME="/home/atlantis"
readonly SYSTEM_BUNDLE="/etc/ssl/certs/ca-certificates.crt"
readonly DEFAULT_TRUST_BUNDLE="${ATLANTIS_HOME}/.terraformrc-trust.pem"

TMP_FILE=""
TRUST_BUNDLE=""

function cleanup()
{
    if [[ -n "$TMP_FILE" ]] ; then
        rm -f -- "$TMP_FILE"
    fi
}

trap cleanup EXIT

function log()
{
    printf 'atlantis-trust: %s\n' "$*" >&2
}

function configure_paths()
{
    if [[ -n "$SSL_CERT_FILE" ]] ; then
        TRUST_BUNDLE="$SSL_CERT_FILE"
    else
        TRUST_BUNDLE="$DEFAULT_TRUST_BUNDLE"
    fi
}

function wait_for_local_ca()
{
    local waited=0

    if [[ ! "$CADDY_CA_WAIT" =~ ^[0-9]+$ ]] ; then
        log "CADDY_CA_WAIT must be a number of seconds"
        return 1
    fi

    while [[ ! -f "$CADDY_INTERNAL_ROOT" ]] ; do
        if (( waited >= CADDY_CA_WAIT )) ; then
            log "internal CA still missing at ${CADDY_INTERNAL_ROOT} after ${CADDY_CA_WAIT}s"
            return 1
        fi

        sleep 1
        waited=$(( waited + 1 ))
    done
}

function install_trust_bundle()
{
    if [[ ! -f "$SYSTEM_BUNDLE" ]] ; then
        log "missing ${SYSTEM_BUNDLE}"
        return 1
    fi

    TMP_FILE="$( mktemp )" || return 1

    if ! cat "$SYSTEM_BUNDLE" >"$TMP_FILE" ; then
        log "could not read ${SYSTEM_BUNDLE}"
        return 1
    fi

    if ! printf '\n' >>"$TMP_FILE" ; then
        log "could not write ${TMP_FILE}"
        return 1
    fi

    if ! cat "$CADDY_INTERNAL_ROOT" >>"$TMP_FILE" ; then
        log "could not read ${CADDY_INTERNAL_ROOT}"
        return 1
    fi

    if [[ -f "$TRUST_BUNDLE" ]] && cmp -s "$TMP_FILE" "$TRUST_BUNDLE" ; then
        return 0
    fi

    if ! install -D -m 0644 -- "$TMP_FILE" "$TRUST_BUNDLE" ; then
        log "could not write ${TRUST_BUNDLE}"
        return 1
    fi

    # This oneshot runs as root; Terraform reads the bundle as the atlantis
    # user. Best effort, because a container started with --user cannot chown.
    if ! chown "${ATLANTIS_UID}:${ATLANTIS_GID}" "$TRUST_BUNDLE" 2>/dev/null ; then
        log "left ${TRUST_BUNDLE} owned by $( id -un )"
    fi

    log "wrote ${TRUST_BUNDLE}"
}

function main()
{
    configure_paths

    wait_for_local_ca || return 1
    install_trust_bundle || return 1
}

main "$@"
