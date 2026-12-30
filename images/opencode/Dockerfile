FROM alpine:3.25 AS base

WORKDIR /tmp

ARG gosu_version=1.20
ARG tini_version=0.19.0

# hadolint ignore=DL4006
RUN set -ex \
 && DL_ARCH="amd64" \
 && if [ "$( arch )" = "aarch64" ] ; then DL_ARCH="arm64" ; fi \
 && wget -q -O /gosu "https://github.com/tianon/gosu/releases/download/${gosu_version}/gosu-${DL_ARCH}" \
 && wget -q -O /tini "https://github.com/krallin/tini/releases/download/v${tini_version}/tini-static-${DL_ARCH}"

FROM ubuntu:26.04

ENV APP_USER="opencode" \
    USER_HOME="/home/opencode"

RUN set -ex \
 && groupmod --new-name "$APP_USER" ubuntu \
 && usermod --login "$APP_USER" --home "$USER_HOME" --move-home --shell /bin/bash ubuntu

COPY --from=base --chown=root:root --chmod=0755 /gosu /usr/bin/gosu
COPY --from=base --chown=root:root --chmod=0755 /tini /usr/bin/tini

RUN set -ex \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
        7zip \
        atool \
        bash-completion \
        bind9-dnsutils \
        bzip2 \
        ca-certificates \
        curl \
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
        graphviz \
        htop \
        imagemagick \
        iotop \
        ipcalc-ng \
        iproute2 \
        iptraf-ng \
        iputils-ping \
        jq \
        less \
        lsof \
        makepasswd \
        moreutils \
        mtr-tiny \
        multitail \
        netcat-openbsd \
        nmap \
        openssh-client \
        openssl \
        patch \
        pbzip2 \
        pigz \
        procps \
        qpdf \
        rename \
        ripgrep \
        rsync \
        sqlite3 \
        sshpass \
        strace \
        tesseract-ocr \
        tesseract-ocr-eng \
        tesseract-ocr-por \
        tmux \
        traceroute \
        tree \
        tzdata \
        unzip \
        vim \
        whois \
        xz-utils \
        zip \
        zstd \
 && rm -rf /var/lib/apt/lists/*

ARG opencode_version=2.7.0

RUN set -ex \
 && DL_ARCH="x64" \
 && if [ "$( arch )" = "aarch64" ] ; then DL_ARCH="arm64" ; fi \
 && curl -fsSL -o /tmp/opencode.tgz \
        "https://registry.npmjs.org/@opencode/cli-linux-${DL_ARCH}/-/cli-linux-${DL_ARCH}-${opencode_version}.tgz" \
 && tar -xzf /tmp/opencode.tgz -C /tmp \
 && mv /tmp/package/bin/opencode /usr/bin/opencode \
 && chmod 755 /usr/bin/opencode \
 && rm -rf /tmp/opencode.tgz /tmp/package

ARG mise_version=""

# hadolint ignore=DL4006
RUN set -ex \
 && curl -fsSL https://mise.run | MISE_VERSION="$mise_version" MISE_INSTALL_PATH="/usr/bin/mise" sh

ENV OPENCODE_DISABLE_AUTOUPDATE="true"

COPY entrypoint.sh /usr/bin/entrypoint.sh

ENTRYPOINT ["tini", "--", "/usr/bin/entrypoint.sh"]

CMD ["opencode"]
