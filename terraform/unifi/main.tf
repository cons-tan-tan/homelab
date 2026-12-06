provider "unifi" {
  site = "default"
}

locals {
  dns_service = yamldecode(file("${path.module}/../../kubernetes/apps/k8s-gateway/helmrelease.yaml")).spec.values.service
}

resource "unifi_dns_record" "homelab" {
  for_each = toset(["gtnh.constantan.dev", "ntfy.constantan.dev"])

  name        = each.key
  record_type = "NS"
  value       = local.dns_service.annotations["lbipam.cilium.io/ips"]
  enabled     = true
}
