FROM ubuntu:26.04

ARG open_terminal_version=undefined
ARG mise_version=""
ARG DEBIAN_FRONTEND=noninteractive

# APT packages: the upstream Dockerfile.slim set (minus the egress firewall
# packages iptables, ipset, dnsmasq and libcap2-bin) plus the extra CLI tools
# this image adds, and Python to install Open Terminal from PyPI.
RUN set -ex \
 && apt-get update \
 && apt-get install -q -y --no-install-recommends \
        bzip2 \
        ca-certificates \
        curl \
        dnsutils \
        dos2unix \
        file \
        fontconfig \
        fonts-crosextra-caladea \
        fonts-crosextra-carlito \
        fonts-dejavu-core \
        fonts-dejavu-extra \
        fonts-dejavu-mono \
        fonts-liberation \
        fonts-noto-color-emoji \
        git \
        gnupg \
        gosu \
        imagemagick \
        iproute2 \
        iputils-ping \
        jq \
        less \
        lsof \
        moreutils \
        mtr-tiny \
        netcat-openbsd \
        openssh-client \
        patch \
        procps \
        python3 \
        python3-venv \
        qpdf \
        ripgrep \
        rsync \
        sqlite3 \
        sshpass \
        strace \
        tesseract-ocr \
        tesseract-ocr-eng \
        tesseract-ocr-por \
        tini \
        tree \
        tzdata \
        unzip \
        vim \
        whois \
        xz-utils \
        zip \
        zstd \
 && rm -rf /var/lib/apt/lists/*

# The base image ships its UID 1000 account as "ubuntu". The entrypoint drops
# privileges to "user", so rename it rather than competing for UID 1000.
RUN set -ex \
 && groupmod --new-name user ubuntu \
 && usermod --login user --home /home/user --move-home --shell /bin/bash ubuntu

# Ubuntu's Python is externally managed, so install the app into a virtualenv.
RUN set -ex \
 && python3 -m venv /opt/venv \
 && /opt/venv/bin/pip install --no-cache-dir "open-terminal==${open_terminal_version}"

# hadolint ignore=DL4006
RUN set -ex \
 && curl -fsSL https://mise.run | MISE_VERSION="$mise_version" MISE_INSTALL_PATH="/usr/bin/mise" sh

# https://mise.jdx.dev/directories.html#directories
ENV MISE_CACHE_DIR="/mise/cache" \
    MISE_DATA_DIR="/mise/data" \
    MISE_STATE_DIR="/mise/state"

# https://mise.jdx.dev/dev-tools/shims.html#path-activation
ENV PATH="/opt/venv/bin:${MISE_DATA_DIR}/shims:/home/user/.local/bin:${PATH}"

RUN set -ex \
 && mkdir -p "$MISE_CACHE_DIR" "$MISE_DATA_DIR" "$MISE_STATE_DIR" \
 && chown -R user:user "$MISE_CACHE_DIR" "$MISE_DATA_DIR" "$MISE_STATE_DIR"

WORKDIR /home/user

ENV SHELL="/bin/bash" \
    OPEN_TERMINAL_BROWSER_NO_SANDBOX="true"

EXPOSE 8000

# Starting as root is only for gosu, which drops privileges to "user".
ENTRYPOINT ["/usr/sbin/gosu", "user", "open-terminal"]
CMD ["run"]
