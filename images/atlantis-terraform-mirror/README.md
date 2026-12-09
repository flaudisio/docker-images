# atlantis-terraform-mirror

[Atlantis](https://www.runatlantis.io/) plus a local Caddy proxy that authenticates to a Terraform
provider network mirror with a custom header. Terraform only sends an `Authorization: Bearer` token
from a `credentials` block, and it does not send that token when it fetches provider archives, so a
mirror header such as `X-FTF-Token` cannot be expressed in `.terraformrc`. The proxy adds the header
to every request instead, and terminates TLS with a Caddy-internal certificate because Terraform
only accepts `https:` mirror URLs.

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

Atlantis listens on `4141` and is configured with its usual `ATLANTIS_*` variables or a server
config file (`ATLANTIS_CONFIG` maps to `--config`). The proxy listens on `8443`, bound to loopback
and therefore never reachable from outside the container: provider installs reach it through the
`provider_installation` block generated in `/home/atlantis/.terraformrc`, and `direct` is excluded
so a mirror miss fails instead of silently falling back to the public registry.

The proxy has no client authentication on purpose. It exists so that a client which cannot send the
mirror header does not have to, so the header is added on every proxied request; that is also why
the listener stays on loopback.

## TLS without ACME or certificates

The proxy certificate is issued by Caddy's own local CA, which Caddy creates on first start:

- Nothing is requested from ACME or Let's Encrypt, and no DNS name is needed.
- No certificate or key has to be mounted; deleting `/home/caddy` makes Caddy mint a fresh CA.
- The CA root is appended to `/home/atlantis/.terraformrc-trust.pem` on every start and exported as
  `SSL_CERT_FILE`, which both the Atlantis process and every `terraform` subprocess inherit.

`CADDY_HOST` is the only name in the certificate and defaults to `localhost`, which is what
Terraform dials for `https://localhost:8443/`. It is also what the generated `.terraformrc` points
at, so change it only if something reaches the proxy under another name.

## Environment variables

| Variable | Default | Description |
| --- | --- | --- |
| `TFRC_MIRROR_URL` | _required_ | Network mirror base URL; must use `https:` and end with a slash. |
| `TFRC_MIRROR_TOKEN` | _required_ | Value sent in the mirror authentication header. |
| `TFRC_MIRROR_HEADER` | `X-FTF-Token` | Header name used to send the token. |
| `TFRC_MIRROR_CA_FILE` | _unset_ | CA bundle used to verify the mirror's own certificate. |
| `TFRC_MIRROR_SERVER_NAME` | _unset_ | TLS server name for the mirror when it differs from the URL host. |
| `CADDY_HOST` | `localhost` | Host name (certificate SAN) Terraform dials for the proxy. |
| `CADDY_PORT` | `8443` | Port the proxy listens on. |
| `CADDY_BIND` | `127.0.0.1` | Address the proxy binds; expose it only deliberately. |
| `CADDY_LOG_LEVEL` | `info` | Caddy log level. |
| `CADDY_LOG_FORMAT` | `json` | Caddy log format. |
| `CADDY_LOG_FORMAT_LEVEL_FORMAT` | `upper` | Log level casing in the log format. |
| `CADDY_INTERNAL_ROOT` | `/home/caddy/.local/share/caddy/pki/authorities/local/root.crt` | Caddy internal CA root added to the trust bundle. |
| `CADDY_CA_WAIT` | `30` | Seconds to wait for the internal CA at startup before giving up. |
| `ATLANTIS_DATA_DIR` | `/home/atlantis/.atlantis` | Atlantis data directory. |
| `ATLANTIS_TF_DOWNLOAD` | `true` | Let Atlantis download Terraform releases. |

`TFRC_MIRROR_URL` and `TFRC_MIRROR_TOKEN` are required and only the proxy needs them: the token is
injected into proxied requests and never written to `.terraformrc`, which matters because Terraform
prints CLI configuration problems in plan output posted to pull requests. It is also removed from
the Atlantis environment, and the s6 environment files are root-only, so repository code cannot read
it. Set both through your orchestrator's secret mechanism. A base path in the URL is supported and
is stripped before the request reaches the mirror, which needs it only when the mirror is served
below a prefix.

Header names are case-insensitive in HTTP, but Caddy rewrites the configured spelling to its
canonical form, so `X-FTF-Token` is sent as `X-Ftf-Token`. Every server and proxy in the path must
compare header names case-insensitively, which HTTP requires; a mirror that compares the raw name
byte for byte will reject the request.

Set `TFRC_MIRROR_CA_FILE` when the mirror itself is served over TLS by a private CA: it becomes the
trust pool of the proxy's upstream, and `TFRC_MIRROR_SERVER_NAME` pins the name to verify when it
differs from the URL host. Neither is needed for a mirror with a publicly trusted certificate.

`SSL_CERT_FILE` and `TF_CLI_CONFIG_FILE` are honoured when set, so the trust bundle and the CLI
configuration can be redirected elsewhere. A `.terraformrc` mounted over
`/home/atlantis/.terraformrc` is replaced whenever it differs from the generated content, because
provider installs depend on it.

Both processes are supervised by s6-overlay: a failure while starting stops the container
(`S6_BEHAVIOUR_IF_STAGE2_FAILS=2`), and the generated proxy configuration is validated before
anything starts. A process that dies later is restarted, and the healthcheck probes both Atlantis
and the proxy, so a crash shows up as an unhealthy container. `ATLANTIS_TFE_TOKEN` must not be
combined with this image, because Atlantis would then write its own `~/.terraformrc` and refuse to
start when the file has different contents.

## Upstream images

- `ghcr.io/runatlantis/atlantis` — the Atlantis, conftest and git-lfs binaries, and the `atlantis`
  user (uid 100, gid 1000) that keeps existing volumes usable.
- `caddy` — the Caddy binary.
- `alpine:3.24` — runtime base.

`s6-overlay` is installed from its GitHub release artifact, not an image.
