# NOTE: see 'docker-bake.override.hcl' for common configuration

variable "atlantis_tag" {
  default = "v0.50.0"
}

target "default" {
  inherits = ["_template"]
  args = {
    atlantis_tag = atlantis_tag
    caddy_tag    = "2-alpine"
  }
  tags = concat(
    formatlist("%s/atlantis-terraform-mirror:%s", registries, replace(atlantis_tag, "/^v/", "")),
    formatlist("%s/atlantis-terraform-mirror:latest", registries),
  )
  platforms = [
    "linux/amd64",
    "linux/arm64",
  ]
}
