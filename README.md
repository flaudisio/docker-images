# Docker Images

Collection of Docker images published to [Docker Hub](https://hub.docker.com/u/flaudisio)
as `flaudisio/<name>`. Each image lives in its own directory under `images/`, with a
dedicated README covering configuration and environment variables. Published tags are the
image version plus `latest`; the Semaphore images are versioned only.

## Images

| Image | Description |
| --- | --- |
| [acme-oci](images/acme-oci) | Let's Encrypt certs via lego, imported into OCI Certificates |
| [atlantis-terraform-mirror](images/atlantis-terraform-mirror) | Atlantis with an authenticating proxy in front of a Terraform network mirror |
| [autobrr](images/autobrr) | autobrr with a qBittorrent free-disk-space checker |
| [routatic-proxy](images/routatic-proxy) | Extra authorization layer in front of routatic-proxy |
| [excalidraw](images/excalidraw) | Excalidraw web app served as static files via Caddy |
| [hashibackup](images/hashibackup) | Scheduled Consul and Nomad state snapshots |
| [keeweb](images/keeweb) | KeeWeb web app served as static files via Caddy |
| [open-terminal](images/open-terminal) | Open Terminal slim image with extra CLI tools and mise |
| [semaphore](images/semaphore) | Semaphore UI control plane plus Ansible task runner |
| [transfer.sh](images/transfer.sh) | transfer.sh file-sharing service |

The Docker Hub repo name matches the directory, except `semaphore`, which publishes
`flaudisio/semaphore-server` and `flaudisio/semaphore-runner`.

## Usage

```sh
docker pull flaudisio/<name>:<version>
```

Refer to each image's own README under `images/` for environment variables and usage.

## Building

Build from inside an image directory with `docker buildx bake` (add `--push` to publish). See
[AGENTS.md](AGENTS.md) for the full build and publishing workflow.

## License

[MIT](LICENSE).
