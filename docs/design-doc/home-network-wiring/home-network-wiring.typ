#set document(title: "Home network wiring")
#set page(width: 810pt, height: 486pt, margin: 20pt, fill: white)
#set text(font: "Noto Sans CJK JP", lang: "en", size: 12pt, fill: rgb("243747"))

#let ink = rgb("243747")
#let household = rgb("166B60")
#let homelab = rgb("305F90")
#let trunk = rgb("695599")
#let wan = rgb("91501E")

#let at(x, y, body) = place(top + left, dx: x * 1pt, dy: y * 1pt, body)
#let device(x, y, width, height, title, detail, color: ink, fill: white) = at(x, y, block(
  width: width * 1pt, height: height * 1pt, fill: fill, stroke: 0.9pt + color,
  radius: 5pt, inset: 4pt,
  align(center + horizon)[
    #text(13pt, weight: "bold", fill: color, title) \
    #text(10pt, detail)
  ],
))
#let wire(points, color) = {
  let (start, ..rest) = points.map(point => point.map(value => value * 1pt))
  at(0, 0, curve(
    curve.move(start), ..rest.map(curve.line),
    stroke: 1.6pt + color,
  ))
}

#let area(x, y, width, height, name) = at(x, y, block(
  width: width * 1pt, height: height * 1pt, radius: 8pt,
  fill: rgb("F5F8FA"), stroke: 0.8pt + rgb("CAD5DD"), inset: (x: 14pt, y: 8pt),
  text(12pt, weight: "bold", name),
))

#block(width: 770pt, height: 446pt)[
  #at(0, 0, text(21pt, weight: "bold")[Home network wiring])

  #area(0, 38, 502, 99, [Above the bathroom ceiling])
  #at(245, 48, text(10pt, fill: rgb("536574"))[Other room cables terminate here, unplugged])
  #area(592, 38, 178, 99, [Living room])
  #area(0, 190, 770, 254, [Homelab room])

  #wire(((136, 99), (251, 99)), wan)
  #wire(((485, 99), (605, 99)), household)
  #wire(((368, 127), (368, 215)), trunk)
  #wire(((253, 243), (174, 243), (174, 292)), homelab)
  #wire(((483, 243), (615, 243), (615, 292)), household)
  #wire(((135, 340), (135, 363), (92, 363), (92, 383)), homelab)
  #wire(((213, 340), (213, 363), (256, 363), (256, 383)), homelab)

  #device(14, 74, 122, 50, [ONU], [Optical uplink], color: wan, fill: rgb("FFF3E8"))
  #device(251, 71, 234, 56, [UniFi Cloud Gateway Max], [Router and DHCP server])
  #device(605, 74, 152, 50, [TP-Link AXE5400], [AP mode · household Wi-Fi], color: household, fill: rgb("EAF6F3"))
  #at(155, 79, text(11pt, fill: wan)[Port 5 · WAN])
  #at(173, 103, text(10pt, fill: wan)[PPPoE])
  #at(510, 79, text(11pt, fill: household)[Port 1 · LAN])
  #at(516, 103, text(10pt, fill: household)[VLAN 1])

  #at(382, 145, text(12pt, weight: "bold", fill: trunk)[Port 4 · in-wall Ethernet])
  #at(382, 165, text(11pt)[VLAN 1 untagged · VLAN 10 tagged])

  #device(253, 215, 230, 56, [NETGEAR GS308E], [Port 1 to the wall jack])
  #at(48, 255, text(11pt, weight: "bold", fill: homelab)[Port 2 · VLAN 10])
  #at(500, 252, text(11pt, weight: "bold", fill: household)[Ports 3–8 · VLAN 1])

  #device(76, 292, 196, 48, [NETGEAR GS108Tv3], [Homelab switch · untagged uplink], color: homelab, fill: rgb("EBF2FA"))
  #device(508, 292, 214, 76, [Wired household devices], [
    e.g., everyday PC, \
    TP-Link AXE5400 (AP mode)
  ], color: household, fill: rgb("EAF6F3"))
  #device(23, 383, 138, 46, [pve01], [Proxmox host], color: homelab)
  #device(187, 383, 138, 46, [pve02], [Proxmox host], color: homelab)
]
