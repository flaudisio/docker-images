# wsl-ubuntu

Ubuntu 26.04 LTS (Resolute Raccoon) exactly as Canonical ships it for WSL, imported as a
container image: the unmodified filesystem from `ubuntu-26.04.1-wsl-amd64.wsl`.

It is a test fixture for scripts that must behave on a Windows WSL workstation — checking which
tools a default WSL install already carries, or trying a provisioning script against it before
running it on the real thing. It is not a service image and nothing runs in it by default.

## Usage

```sh
docker run --rm -it flaudisio/wsl-ubuntu:26.04.1 bash
```

Or as a base for a check, here replaying `local-setup.sh`'s package probe:

```sh
docker run --rm flaudisio/wsl-ubuntu:26.04.1 \
  bash -c 'dpkg -s make python3-pip python3-venv'
```

Everything from a WSL install is there (`bash`, `git`, `curl`, `sudo`, `python3`, `cloud-init`,
`systemd`), so a script can be run inside the container as it would be on the workstation.

## Environment variables

None. The image is the WSL rootfs unchanged, so it sets no variables of its own; Docker's default
`PATH` and the root user apply.

## Limits

- The WSL-only layers are absent, because they live outside the distro rootfs: Microsoft's kernel
  (`uname -r` reports your host), `/init` and Windows interop, the drvfs mounts of `/mnt/c`, and
  the first-boot `cloud-init` provisioning that creates the UNIX user. Code that detects WSL by
  reading `/proc/version` will see the host kernel and take its Linux branch.
- `linux/amd64` only: Canonical publishes the ARM64 WSL image only as a daily build under
  <https://cdimages.ubuntu.com/ubuntu-wsl/>.
- Kept byte-identical on purpose; packages added here would make it a modified Ubuntu derivative
  and stop it being a faithful WSL fixture.

## Upstream images

No upstream image ships in the result. The filesystem is Canonical's WSL image, attached to the
build as a URL; `alpine:3` is build-stage only, used to unpack it.
