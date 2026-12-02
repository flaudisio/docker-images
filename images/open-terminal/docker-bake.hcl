# NOTE: see 'docker-bake.override.hcl' for common configuration

variable "open_terminal_version" {
  default = "0.18.9"
}

target "default" {
  inherits = ["_template"]
  args = {
    open_terminal_version = open_terminal_version
    mise_version          = "" # latest
  }
  tags = concat(
    formatlist("%s/open-terminal:%s", registries, open_terminal_version),
    formatlist("%s/open-terminal:latest", registries),
  )
}
