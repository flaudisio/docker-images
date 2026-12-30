# NOTE: see 'docker-bake.override.hcl' for common configuration

variable "opencode_version" {
  default = "2.7.0"
}

target "default" {
  inherits = ["_template"]
  args = {
    opencode_version = opencode_version
    mise_version     = "" # latest
  }
  tags = concat(
    formatlist("%s/opencode:%s", registries, opencode_version),
    formatlist("%s/opencode:latest", registries),
  )
}
