# atlantis-terraform-mirror

[Atlantis](https://www.runatlantis.io/) plus a local Caddy proxy that authenticates to a Terraform
provider network mirror. Terraform can only send an `Authorization: Bearer` token from a
`credentials` block, and it never sends that token when fetching provider archives, so a custom
mirror header such as `X-FTF-Token` cannot be configured in `.terraformrc`. The proxy adds the
header to every request instead, and terminates TLS with a Caddy-internal certificate because
Terraform only accepts `https:` mirror URLs.

## Usage

```sh
docker run --rm -p 4141:4141 \
  -e TFRC_MIRROR_URL=https://terraform-mirror.example.com/ \
  -e TFRC_MIRROR_TOKEN=xxxxxx \
  -e ATLANTIS_DEFAULT_TF_VERSION=v1.9.8 \
  -e ATLANTIS_GH_USER=atlantis \
  -e ATLANTIS_GH_TOKEN=ghp_xxx \
  -e ATLANTIS_GH_WEBHOOK_SECRET=xxx \
  -e ATLANTIS_REPO_ALLOWLIST=github.com/example/* \
  flaudisio/atlantis-terraform-mirror:latest
```

Atlantis listens on `4141` as usual and is configured with its standard `ATLANTIS_*` variables or a
server config file. The mirror proxy listens on `8443`, which stays inside the container: the image
writes `/home/atlantis/.terraformrc` with `provider_installation { network_mirror { url =
"https://$CADDY_HOST:$CADDY_PORT/" } }` plus `direct { exclude = ["*/*/*"] }`, so provider installs
go through the proxy and never silently fall back to the public registry.

The proxy certificate is issued by Caddy's local CA, and that root is appended to
`/home/atlantis/.terraformrc-trust.pem`, which is exported as `SSL_CERT_FILE`. Both the Atlantis
process and every `terraform` subprocess trust it, so no ACME account, DNS name or mounted
certificate is involved. The bundle only exists at runtime: it is rebuilt on each start, after
Caddy's CA is available.

`$CADDY_HOST` is the name Terraform dials and therefore the only SAN in the certificate. When
Atlantis itself talks to the proxy the default `localhost` is enough. Override it if anything else
in the container (a custom workflow, a helper binary) dials the proxy by another name.

## Environment variables

| Variable | Default | Description |
| --- | --- | --- |
| `TFRC_MIRROR_URL` | _required_ | Network mirror base URL; must end with a slash. |
| `TFRC_MIRROR_TOKEN` | _required_ | Value sent in the mirror authentication header. |
| `TFRC_MIRROR_HEADER` | `X-FTF-Token` | Header name used to send the token. |
| `CADDY_HOST` | `localhost` | Host name (certificate SAN) Terraform dials for the proxy. |
| `CADDY_PORT` | `8443` | Port the proxy listens on. |
| `CADDY_LOG_LEVEL` | `info` | Caddy log level. |
| `CADDY_LOG_FORMAT` | `json` | Caddy log format. |
| `CADDY_LOG_FORMAT_LEVEL_FORMAT` | `upper` | Log level casing in the log format. |
| `CADDY_INTERNAL_ROOT` | `/home/caddy/.local/share/caddy/pki/authorities/local/root.crt` | Caddy internal CA root added to the trust bundle. |
| `CADDY_CA_WAIT` | `30` | Seconds to wait for the internal CA at startup. |
| `ATLANTIS_DATA_DIR` | `/home/atlantis/.atlantis` | Atlantis data directory. |
| `ATLANTIS_TF_DOWNLOAD` | `true` | Let Atlantis download Terraform releases. |

`TFRC_MIRROR_URL` and `TFRC_MIRROR_TOKEN` are required and documented here only; they are consumed
by Caddy's `reverse_proxy`, not by Terraform. The token is never written to `.terraformrc`, which
matters because Terraform reports CLI configuration problems in plan output posted to pull
requests. Set both through your orchestrator's secret mechanism.

`SSL_CERT_FILE` and `TF_CLI_CONFIG_FILE` are honoured when set, so the generated trust bundle and
CLI configuration can be redirected elsewhere. A `.terraformrc` mounted over
`/home/atlantis/.terraformrc` is left untouched as long as it matches the generated content.

`ATLANTIS_TFE_TOKEN` must not be combined with this image: Atlantis then writes its own
`~/.terraformrc` and refuses to start when the file has different contents.

## Upstream images

- `ghcr.io/runatlantis/atlantis` — the Atlantis, conftest and git-lfs binaries.
- `caddy` — the Caddy binary.
- `alpine:3.24` — runtime base.

`s6-overlay` is installed from its GitHub release artifact, not an image.
