# The upstream is Canonical's WSL release artifact, not an image: BuildKit does not unpack a
# remote tarball on ADD, so a scratch stage fetches it with its published checksum, a second stage
# unpacks it, and the third takes that rootfs as the whole filesystem.
ARG wsl_ubuntu_url=undefined
ARG wsl_ubuntu_sha256=undefined

FROM scratch AS rootfs
ARG wsl_ubuntu_url
ARG wsl_ubuntu_sha256
# COPY cannot fetch a URL, and hadolint does not see the URL behind the variable.
# hadolint ignore=DL3020
ADD --checksum=sha256:${wsl_ubuntu_sha256} ${wsl_ubuntu_url} /rootfs.wsl

FROM alpine:3 AS unpack
COPY --from=rootfs /rootfs.wsl /tmp/rootfs.wsl
RUN set -ex \
 && mkdir -p /rootfs \
 && tar -xzf /tmp/rootfs.wsl -C /rootfs \
 && rm /tmp/rootfs.wsl

FROM scratch
COPY --from=unpack /rootfs/ /
CMD ["/bin/bash"]
