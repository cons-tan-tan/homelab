# Home network wiring

The ONU and UniFi Cloud Gateway Max (UCG Max) sit above the bathroom ceiling,
where the apartment's Ethernet runs terminate. The living room and the homelab
room each have a TP-Link AXE5400 in access point mode on household VLAN 1.

![UCG port 5 connects to the ONU, port 1 to the living-room AP, and port 4 to the homelab room. Both rooms have an AP on household VLAN 1.](home-network-wiring.svg)

## Ethernet ports

| Port | Connected to | Traffic on the cable |
| --- | --- | --- |
| UCG 5 | ONU | PPPoE WAN |
| UCG 1 | Living-room AP via the wall jack | Untagged VLAN 1 |
| UCG 4 | NETGEAR GS308E port 1 via the homelab room wall jack | Untagged VLAN 1, tagged VLAN 10 |
| GS308E 2 | NETGEAR GS108Tv3, with separate links to `pve01` and `pve02` | Untagged VLAN 10 |
| GS308E 3–8 | Wired household devices | Untagged VLAN 1 |

Each GS308E port uses its untagged VLAN as its PVID. The living-room AP has
its own cable to the UCG, so it retains internet access if the GS308E or the
homelab room uplink fails.

The spare room cables are unplugged above the bathroom. To bring more rooms
onto the household LAN, plug them into an unmanaged switch connected to an
untagged VLAN 1 port on the UCG.

## Addressing and access

The UCG provides the default gateway and DHCP for both VLANs.

| Network | Subnet | Gateway | DHCP pool |
| --- | --- | --- | --- |
| Household (VLAN 1) | `192.168.1.0/24` | `192.168.1.1` | `192.168.1.100–192.168.1.199` |
| Homelab (VLAN 10) | `192.168.10.0/24` | `192.168.10.1` | `192.168.10.100–192.168.10.199` |

The UCG routes household traffic to published service IPs on VLAN 10 according
to its firewall rules. Kubernetes nodes communicate over separate Proxmox SDN
subnets. [Proxmox and Kubernetes network design](../proxmox-hosts-and-cluster-network/README.md)

## Split DNS

The UCG forwards `gtnh.constantan.dev` and `ntfy.constantan.dev` to
[CoreDNS](../../../kubernetes/apps/k8s-gateway/helmrelease.yaml). Other names
use the UCG's usual resolvers, even when the cluster is offline.

On either VLAN, GTNH resolves to the [proxy Service](../../../kubernetes/apps/wireguard/gtnh-lan.yaml).
Minecraft uses port 25565. [Admin SSH](../../manual/gtnh-admin/README.md#ssh)
uses port 2222 and stays available while the game is stopped. Outside the home,
Linode forwards both ports over WireGuard. CoreDNS publishes ntfy's Ingress
address on the LAN. Cert-manager uses public DNS-01 TXT records for its certificate.
