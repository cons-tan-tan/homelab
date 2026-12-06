terraform {
  required_version = "1.14.4"

  required_providers {
    unifi = {
      source  = "ubiquiti-community/unifi"
      version = "0.70.1"
    }
  }

  backend "gcs" {
    bucket = "constantan-homelab-tfstate"
    prefix = "unifi"
  }
}
