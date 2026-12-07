# NOTE: see 'docker-bake.override.hcl' for common configuration
#
# Bumping: pick a new point release on <https://releases.ubuntu.com/resolute/>, then update all
# three variables below. The checksum is the `ubuntu-<version>-wsl-amd64.wsl` line in that
# directory's SHA256SUMS.

variable "wsl_ubuntu_url" {
  default = "https://releases.ubuntu.com/resolute/ubuntu-26.04.1-wsl-amd64.wsl"
}

variable "wsl_ubuntu_sha256" {
  default = "48d56724b5c8e60f24893e83e73bbb58c60b3ca22fba3da977075420acd54104"
}

variable "wsl_ubuntu_version" {
  default = "26.04.1"
}

target "default" {
  inherits = ["_template"]
  args = {
    wsl_ubuntu_url    = wsl_ubuntu_url
    wsl_ubuntu_sha256 = wsl_ubuntu_sha256
  }
  tags = concat(
    formatlist("%s/wsl-ubuntu:%s", registries, wsl_ubuntu_version),
    formatlist("%s/wsl-ubuntu:latest", registries),
  )
}
