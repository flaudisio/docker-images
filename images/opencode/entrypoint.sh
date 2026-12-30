#!/usr/bin/env bash

set -o pipefail
set -u

: "${APP_USER:="user"}"

: "${OPENCODE_HOSTNAME:="0.0.0.0"}"
: "${OPENCODE_PORT:="4096"}"

USER_HOME="/home/user"

function _msg()
{
    echo "$( date -Iseconds ) [entrypoint] $*" >&2
}

function _run()
{
    _msg "+ $*"
    "$@"
}

function ensure_user_dir()
{
    local -r dir="$1"

    if gosu "$APP_USER" touch "${dir}/.docker-entrypoint-probe" 2> /dev/null ; then
        rm -f -- "${dir}/.docker-entrypoint-probe"
        return 0
    fi

    _msg "Fixing $dir permissions"

    if ! chown -R -h "${APP_USER}:${APP_USER}" -- "$dir" ; then
        _msg "Fatal: could not set ownership of $dir"
        return 1
    fi
}

function setup_home()
{
    if [[ ! -d "$USER_HOME" ]] ; then
        _msg "Creating $USER_HOME from /etc/skel"

        if ! cp -a /etc/skel "$USER_HOME" ; then
            _msg "Fatal: could not create $USER_HOME"
            return 1
        fi
    elif [[ -z "$( find "$USER_HOME" -mindepth 1 -maxdepth 1 -print -quit )" ]] ; then
        _msg "Populating empty $USER_HOME from /etc/skel"

        if ! cp -a /etc/skel/. "${USER_HOME}/" ; then
            _msg "Fatal: could not populate $USER_HOME"
            return 1
        fi
    fi

    ensure_user_dir "$USER_HOME"
}

function setup_mise_dirs()
{
    local mise_dir
    local error=0

    for mise_dir in "${MISE_CACHE_DIR:-}" "${MISE_DATA_DIR:-}" "${MISE_STATE_DIR:-}" ; do
        [[ -z "$mise_dir" ]]  && continue

        if [[ ! -d "$mise_dir" ]] ; then
            _msg "Creating $mise_dir"

            if ! mkdir -p -- "$mise_dir" ; then
                _msg "Fatal: could not create $mise_dir"
                error=1
                continue
            fi
        fi

        if ! ensure_user_dir "$mise_dir" ; then
            error=1
        fi
    done

    [[ $error -eq 0 ]]
}

function get_mise_shims_dir()
{
    local shims_dir

    shims_dir="$(
        HOME="$USER_HOME" gosu "$APP_USER" mise doctor --json 2> /dev/null \
            | jq -r '.dirs.shims // ""'
    )"

    if [[ -z "$shims_dir" ]] ; then
        _msg "Warning: could not resolve mise shims directory: '$shims_dir'"
        return 1
    fi

    echo "$shims_dir"
}

function main()
{
    local cmd
    local mise_shims_dir
    local path_prefix="${USER_HOME}/.local/bin"

    case "${1:-}" in
        opencode)
            setup_home || exit 1
            setup_mise_dirs || exit 1

            cmd=( "$@" )

            if [[ "${2:-}" == "serve" ]] ; then
                cmd+=( --hostname "$OPENCODE_HOSTNAME" --port "$OPENCODE_PORT" )
            fi

            if mise_shims_dir="$( get_mise_shims_dir )" ; then
                path_prefix="${mise_shims_dir}:${path_prefix}"
            fi

            _run export HOME="$USER_HOME"
            _run export PATH="${path_prefix}:$PATH"
            _run exec gosu "$APP_USER" "${cmd[@]}"
        ;;
    esac

    exec "$@"
}

main "$@"
