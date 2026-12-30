# opencode

[OpenCode](https://opencode.ai) coding agent server image on Ubuntu with CLI tools, `mise`, and an
entrypoint that runs the server as an unprivileged user.

## Usage

Server:

```sh
docker run --rm -p 4096:4096 -v opencode-home:/home/opencode \
  flaudisio/opencode:latest opencode serve
```

Open <http://localhost:4096>.

CLI:

```sh
docker run --rm -it -v "$PWD":/workspace -w /workspace -v opencode-home:/home/opencode \
  flaudisio/opencode:latest opencode
```

The entrypoint creates or populates `/home/opencode`, fixes ownership of
the home and `mise` directories, then runs the command as `APP_USER`.

## Environment variables

| Variable | Default | Description |
| --- | --- | --- |
| `APP_USER` | `opencode` | Unprivileged user the server runs as. |
| `OPENCODE_HOSTNAME` | `0.0.0.0` | Listen address for `opencode serve`. |
| `OPENCODE_PORT` | `4096` | Listen port for `opencode serve`. |
| `MISE_CACHE_DIR` | unset | `mise` cache directory, owned by `APP_USER`. |
| `MISE_DATA_DIR` | unset | `mise` data directory, owned by `APP_USER`; shims go in `PATH`. |
| `MISE_STATE_DIR` | unset | `mise` state directory, owned by `APP_USER`. |

`PATH` is prefixed with the `mise` shims directory and `/home/opencode/.local/bin`. Other
environment variables, such as `OPENCODE_PASSWORD`, are passed through to `opencode`; see the
OpenCode docs.

## Upstream images

- `ubuntu:26.04` — runtime base.

`opencode`, `mise`, `gosu` and `tini` are downloaded from npm and GitHub releases, not images.
`alpine:3.25` is build-stage only, used to fetch `gosu` and `tini`.
