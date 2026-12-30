# NOTE: see 'docker-bake.override.hcl' for common configuration

variable "opencode_version" {
  default = "2.7.0"
}

variable "release_suffix" {
  default = ""
}

target "default" {
  inherits = ["_template"]
  args = {
    opencode_version = opencode_version
    mise_version     = "" # latest
  }
  tags = concat(
    formatlist("%s/opencode:%s%s", registries, opencode_version, release_suffix),
    formatlist("%s/opencode:latest", registries),
  )
}
