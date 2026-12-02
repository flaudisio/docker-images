# open-terminal

[Open Terminal](https://github.com/open-webui/open-terminal) built from scratch on Ubuntu: the
apt packages of the upstream slim image plus extra CLI tools for coding and sysadmin work (e.g.
`ripgrep`, `sqlite3`, `dig`, `ip`/`ss`, `lsof`, `strace`, `tesseract`, `tree`) and
[mise](https://mise.jdx.dev). The application itself comes from PyPI, installed in a virtualenv.

## Usage

```sh
docker run --rm -p 8000:8000 -e OPEN_TERMINAL_API_KEY=secret flaudisio/open-terminal:latest
```

Open <http://localhost:8000>. See the upstream README for the full API.

## Environment variables

| Variable | Default | Description |
| --- | --- | --- |
| `OPEN_TERMINAL_API_KEY` | auto-generated | API key; if unset, read it from the container logs. |

`PATH` is prefixed with `/opt/venv/bin`, `/mise/data/shims` and `/home/user/.local/bin`, so the
application and tools installed with `mise` are available. The image is built like the upstream slim
variant and ignores `OPEN_TERMINAL_PACKAGES` and `OPEN_TERMINAL_PIP_PACKAGES`; all other settings are
upstream. See the upstream README.

`OPEN_TERMINAL_ALLOWED_DOMAINS` has no effect: the egress firewall needs `iptables`, `ipset` and
`dnsmasq`, which this image does not install.

The container starts as root only so that `gosu` can drop privileges to the `user` account (UID
1000) and run `open-terminal`; there is no entrypoint script, so nothing repairs the ownership of a
bind-mounted `/home/user`. Mount a volume owned by UID 1000, or let Docker create it.

## Upstream images

- `ubuntu:26.04` — runtime base.

The Open Terminal application is installed from PyPI (`open-terminal==<version>`) and `mise` from
the `mise.run` script, not from an image.
