# Power distribution center

The displayed vehicle is a US 2004 SRT-4 with a manual transmission and ABS. Under **Inspect → Electrical**, choose **PDC** for the closed unit, **PDC lid map** for the underside or **PDC open** for the installed fuses and relays. Tap a fuse, a relay or an empty cavity to identify its circuit. The open tray and lid map have tap identification enabled automatically.

| Lid | Fuses and relays | Lid map |
| --- | --- | --- |
| ![Stepped lid with molded lettering](images/fuse-lid.png) | ![Open tray with cartridge fuses, blade fuses and relays](images/fuse-open.png) | ![Circuit key inside the lid](images/fuse-map.png) |

## Housing and lid

- PL/SRT-4 8W-97-2 and 8W-97-3 place the housing behind the air cleaner, outboard of the battery. The [2004 catalog](https://www.moparpartsgiant.com/parts-list/2004-dodge-neon/electrical/power_distribution_center_relays_fuses.html) lists housing 4793903AD, upper cover 4793904AC superseded by 5174502AA, and lower cover 4794076AB.
- Photographs of an installed engine bay establish the orientation, front notch, catch and raised rear field. The [face photograph](https://i.ebayimg.com/images/g/3ZMAAOSwIh5d~Mt2/s-l1200.jpg) and [close detail](https://i.ebayimg.com/images/g/F5gAAeSwYfhpOKvu/s-l1200.webp) show the hollow arrow, stacked release instruction, large title, caution and three bulleted warnings in four lines. The [side profile](https://i.ebayimg.com/images/g/emwAAOSw~MpkRryt/s-l1200.jpg) and [leading corner](https://i.ebayimg.com/images/g/OtYAAOSwVr9kRrys/s-l1200.jpg) show the change in height. The molded markings use the same plastic as the lid. The step and rounded edge continue through the outer and inner faces. The rear opening clears the battery cable. The typeface, relief, mould thickness, fastener details, catch dimensions and installed coordinates remain visual fits.
- PL/SRT-4 24-11 and 8F describe the label inside the cover. Figure 23 on 7-29 shows the shared housing on the 2.0 L. An [earlier Neon cover](https://i.ebayimg.com/images/g/JKEAAOSwkvhklByi/s-l1200.jpg) shows the light diagram on dark plastic. The model reconstructs the key using the [2004 turbo diagnostic layout and ratings, pages 365–367](https://dl.neonowners.de/srt4_electrical_service_manual.pdf#page=371). The abbreviation layout and spacing are reconstructed. An exact production print for this year and option package remains unverified.

## Carrier and devices

The diagnostic drawing shows ten cartridge positions, twelve MINI positions, three full-size fan relay positions and eight small relay positions. Fourteen fuses and eight relays are installed for this configuration. The two central fields remain blank. The holder pitch is an estimate constrained by the fuse envelopes.

| Component | Evidence and implementation |
| --- | --- |
| JCASE cartridge | [Mopar 30 A](https://store.mopar.com/oem-parts/mopar-j-case-fuse-4868007ab) uses pink and [40 A](https://parts.allmoparparts.com/oem-parts/mopar-mopar-fuse-j-case-4868008ab) uses green. [Littelfuse 495, page 2](https://www.littelfuse.com/assetdocs/littelfuse-datasheet-495-jcase?assetguid=1e66fd08-f042-41da-b75d-b6790f4ac232#page=2) gives a 14.1 × 12 mm cap and 27 mm height. The window is depicted as a tinted recess to keep the geometry opaque. |
| MINI blade | The 2004 catalog specifies red 10 A, light blue 15 A and yellow 20 A. [Littelfuse 297, page 2](https://www.littelfuse.com/assetdocs/littelfuse-datasheet-297-mini32v?assetguid=42C9DD21-A88E-4328-8E67-2F832444FAF1#page=2) gives a 10.9 × 3.8 mm case with 8.8 mm height above 7.5 mm blades. |
| Mini relay | The catalog identifies 5269988AA. The [Neon carrier](https://i.ebayimg.com/images/g/ke4AAeSwv~hoK1I0/s-l1200.webp) and [Omron relay](https://www.nextgearautoparts.com/products/oem-mopar-pair-2-omron-5-pin-blower-motor-relay-2001-2019-charger-05269988aa) support the package and 21911C markings. Manufacturer, batch and printing varied. |

## Checks

`tests/test_service.gd` probes the actual raised lettering, triangle, inside label, roof, notch and cable opening. It also checks fuse heights, the cavity assignments, both camera directions, the B+ nut and eye separating on axis, and return to the assembled pose. The cover lifts before the battery terminal eye releases. The two feed nuts, mounting screws, removable devices and lower tray follow distinct paths. The camera tips toward the edge of the assembly to keep the lid from hiding the tray. Both the underside legend and the fitted devices identify their circuits on a tap. Display travel represents inspection clearance. It does not prescribe a service operation. To measure at the relays and fuses, open **Engine Lab → Wiring → Power** or turn on **Tools → Meter & faults**.
