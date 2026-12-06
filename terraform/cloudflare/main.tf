data "cloudflare_zone" "this" {
  filter = {
    name = local.domain
  }
}

# External access: Minecraft hostnames -> Linode gateway IP
resource "cloudflare_dns_record" "minecraft_external" {
  for_each = toset(["gtnh", "sb4"])

  zone_id = data.cloudflare_zone.this.zone_id
  name    = each.key
  type    = "A"
  content = local.minecraft_gateway_ip
  ttl     = 1 # automatic
  proxied = false
}
