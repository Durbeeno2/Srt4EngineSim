# EDV manifold supports, TD04LR and fluid connections

This note separates catalog and manual dimensions from fits in the simulator.
Figure references use the PL/SRT-4 factory service manual. Coordinates are
millimeters from the middle of the crankshaft: toward the gearbox, up, and
toward the firewall, in the engine's own axes.

## Manifold stays

PL 9-155 Fig. 124 and 8F Figs. 25–26 place the intake support between
the lower intake casting and the middle starter attachment. The
[2004 EDV heat shield plate](https://www.moparpartsgiant.com/parts-list/2004-dodge-neon/engine/manifold_heat_shields.html)
identifies support 5045004AA and screw 6500399 (M10 × 1.5 × 20 mm).
Its lower eye shares the 57 mm starter screw. The lug of the later manifold
casting sits 9 mm nearer to the gearbox than the starter ear, so the strap
is set over by that much. That offset is an inference. PL 9-109 and 9-155
disagree on the torque of the upper screw, so its label gives none. The
separate [throttle plate, item 9](https://www.moparpartsgiant.com/parts-list/2004-dodge-neon/fuel/throttle_body.html)
lists 6501690, M8 × 1.25 × 90 mm. Both long screws cross the spacer.

The hot side has two stays, 4884272AB and 4884412AA in the
[2004 Neon manifolds plate](https://www.moparpartsgiant.com/parts-list/2004-dodge-neon/engine/manifolds.html).
Both are traced in 8W-91 Fig. 16 and PL 11-8 Fig. 11 at the same time,
within about 3 mm. The long one stands on the block and bolts to the inner
face of the turbine lug. The short one hangs on a stud that points down out
of the outlet elbow, crosses behind the long one and hooks round its outer
wall. **Both feet share one stud and one nut on the drilled block rail.**
Versions up to v0.80 showed a separate stud for each foot.

| Joint | Fastener | Evidence |
|---|---|---|
| Long stay at the turbine lug | 6501596, M10 × 1.5 × 45, nut 6101510 | 54 N·m, PL 11-9 |
| Short stay at the outlet elbow | Stud 6507562AA, M10 × 1.5, 52 mm overall, nut 6101510 | 54 N·m, PL 11-9 |
| Both stays at the block | Stud 6506343AA, M10 × 1.5, 57 mm overall, nut 6101510 | 54 N·m, PL 11-9. Block end 25 mm, fitted. |
| Oil cooler supply tube at the block | Stud 6506423AA, M8 × 1.25 × 49.9 | Assigned by its place below the turbo oil feed |

The gauge of 3 mm, the edge radii and the stud shoulders are estimates. The
[PT EDV plate 2.4LT-820](https://pt.cruiser.repair/downloads/2006.Chrysler.PT.Cruiser.Parts.Catalog.pdf#page=192)
served as a cross-check for shared part numbers only.

## Heat shields

Upper shield 4884273AC and lower shield 4884274AC. Seam, creases, beads,
pockets and screws are traced in the same two factory views and agree within
2 mm. The sheet between them, the skirt behind the head cover and the 0.9 mm
gauge are estimates. The parts book draws a few more tabs than these views
show. The lower tabs overlap the upper ones as PL 11-8 asks. The shields
start hidden so the manifold stays in view. **Parts → Engine → Heat shields**
turns them on.

## Exhaust fasteners and sensor seats

The manifold and turbine housing are one casting, 4884234. Its skin, machined
faces, bores, threads and throat are measured on the part. The passages behind
the openings and one strip of wall above the outlet flange are estimates.

PL 11-9 Fig. 13 shows ten M8 × 1.25 attachments at the head. The catalog
quantities and the [Modern Performance hardware set](https://www.modernperformance.com/products/mopar-oem-exhaust-manifold-bolts-03-05-neon-srt-4)
disagree on how many are screws and how many are studs. The model draws ten
equal heads. Exploded view pulls them back until they clear the head. A longer
straight pull would run into the casting.

Four M8 studs with flange nuts join the outlet elbow to the turbine housing,
28 N·m per PL 11-9. An [aftermarket note](https://blog.modernperformance.com/03-05-dodge-srt4-o2-housing-to-turbo-bolt-information-on-boltthread-pitchlength)
gives M8 × 1.25 × 20 screws as replacements for this joint.

PL 9-101 Fig. 8 and 11-7 Fig. 9 show the lower converter joint with
three nuts and one bolt retained by a flag nut. The [2004 Neon exhaust
plate](https://www.moparpartsgiant.com/parts-list/2004-dodge-neon/exhaust/exhaust_system.html)
lists 6100517 (three), 4682810AB and 6100307 at positions 5, 6 and 8.
The [same part numbers on the PT exhaust plate](https://www.moparpartsgiant.com/parts-list/2004-chrysler-pt_cruiser/exhaust/exhaust_system.html)
give M8 × 1.25 for the nuts and M8 × 1.25 × 40 for the through-bolt.
[Mopar 6101513](https://store.mopar.com/oem-parts/mopar-hex-head-screw-and-washer-mounting-6101513)
confirms the converter application, size and supersession of 6100307.
Total stud length, flag angle and gasket thickness are fits. Both oxygen
probes come out through their own threaded seats. The elbow between its
joints, the converter behind the flex joint (about 10 mm) and the inside of
both are estimates.

## Rear wall and lines

PL 9-148/149 Figs. 103–104 and 11-12 to 11-14 Figs. 19–26 identify the
connections. The manual does not dimension their centres. The coordinates
below were measured on a bare block.

| Connection | Position |
|---|---|
| Oil pressure switch | (163, 92, 82) |
| Turbo oil feed | (-24, 92.5, 81) |
| Turbo coolant supply | (144, 180.5, 73) |
| Oil cooler coolant supply | (-74, 112, 78) |
| Turbo oil return | (114, 48, 113.3), sloped rearward about 41.5° from vertical |

The center housing stands upright in the car although the engine leans back
about 10°, so the oil return drops plumb before it bends to the block. The
model follows the revised threaded oil feed shown in the
[Modern Performance OE component guide](https://www.modernperformance.com/products/oem-turbo-system-components-03-05-neon-srt-4-pt-cruiser-gt),
items 4–5. Original oil feeds can have a banjo at the block. The turbo end
of the feed is a banjo, 37 N·m. The two coolant banjos each have a
cross-drilled bolt and two sealing washers. The
[AGP adapter reference](https://agpturbo.com/oil-water-lines-fittings/?page=1&sort=alphadesc)
supports a 3/8 NPT oil tapping. The water adapter thread and exposed
fitting reaches are approximate.
[GryphonTek's application chart](https://www.gryphontek.com/pages/dodge-srt4-pt-cruiser-turbo-oil-water-line-guide)
identifies M12 × 1.25 at the two TD04LR water ports. The M14 × 1.5 row
applies to the TD05HR Stage 3 conversion. The coolant return runs along the
gearbox end of the head cover and is held by a nut on one of the cover studs,
PL 11-13 Fig. 22.

The oil cooler lines are 4884303AC (supply) and 4884297AE (return) with supply
hose 4884308AA, return hose 4884396AB and jumper 4884299AA. Hoses, clamps,
tubes and brackets are traced in 8W-91 Fig. 16 and 11-8 Fig. 11 together,
within about 3 mm. The supply takes the upper nipple of the cooler. The return
takes the lower one, passes between the block and the long stay and joins the
heater return tube. The top of the return tube is hidden in both views, about
10 mm. [PL 11-13, Fig. 24](https://zinref.ru/avtomobili/Dodge/150_Dodge_Neon_Neon_SRT-4_2005_manual_english/271.htm),
items 4–6, gives 41 N·m for the brass block fitting and 31 N·m for its flare
nut.

## TD04LR centre cartridge

PL 11-12 to 11-14 identifies the connections to the turbo. It does not
dimension the rotating core. The following cross-checks set the internal
geometry and explain where the model uses TD04-family reference sizes.

* [Mamba's OE-pattern 49377-00220 turbine](https://www.mambatek.com/en/products/turbo-turbine-shaft-wheel-for-mhi-49377-00220-td04lr-neon-srt-41247212b)
  lists 12 blades, 47.2 mm inducer and 41.2 mm exducer with 7.5 mm journals
  and a 5 mm nose. The [TD04-LR-16GK component table](https://megaturboss.com.mx/en/products/jr2061-016-545)
  agrees on reverse rotation and 12 blades, adding 49377-09110 for the core
  and 49177-80410 for the repair kit. The [49377-10810 application](https://www.invasionautoproducts.com/turbo-car-dodge-tc-49377-10810-d55neon.html)
  provides another cross-reference. These support changing the former
  nine-blade model.
* The same component table gives 43.38 / 56.05 mm and six main plus six
  splitter blades for the superback compressor. The model rounds to
  43.4 / 56 mm. [Kinugawa's SRT-4 replacement](https://www.kinugawaturbo.com/products/billet-turbo-compressor-wheel-chrysler-pt-cruiser-srt-4-td04lr-16gk-43-4-56-mm)
  corroborates the wheel envelope and 5 mm bore. Airfoil curvature and the
  transition to the hub are visual approximations.
* [Turbo International, 8-E-0371](https://www.vaglinks.com/Docs/Catalogues/TurboInternational_2012_Catalog.pdf#page=426)
  specifies 49177-21100 journals at 12.92–12.94 mm outside, 7.52–7.53 mm
  inside, 8 mm long with six oil holes. The [Melett journal table,
  p. 8](https://www.pukema.com/MitsubishiTD04.pdf#page=8) gives
  7.490–7.493 for the matching standard shaft on the TD04 family.
  The modeled shaft uses 7.492 as a family fit. This refines the nominal
  7.5 mm size without claiming an LR-specific production tolerance.
* The [Melett TD04 exploded drawing, pp. 6–7](https://www.pukema.com/MitsubishiTD04.pdf#page=6)
  puts ring 7 inboard of journal 6 on each side. The [TD04HL teardown](https://volvoforums.com/forum/volvo-850-16/td04hl-15g-turbo-rebuild-write-up-55357/)
  also removes both journals to expose the retaining rings. Despite two
  styles in some kit tables, [MHI kit 49177-80410](https://www.dencodiesel.com/products/49177-80410-turbo-repair-kit-overhaul-kit-td04)
  contains two 49183-22300 retainers. [Turbo International 8-E-4737](https://www.turbointernational.com/8-e-4737-retaining-ring)
  lists two on [1-E-5089, including 49377-09110](https://www.turbointernational.com/1-e-5089-cartridge).
  The model therefore shows one spring ring in each inner groove.
  Each bush slides out before its retainer compresses through the bore.
  The exact ring end shape and the spring motion remain illustrative.
* [Gasket 8-E-1243](https://www.vaglinks.com/Docs/Catalogues/TurboInternational_2012_Catalog.pdf#page=552)
  provides the model's 37.92 mm drain bolt spacing, 6.86 mm mounting
  holes and 15.04 mm port. [Melett 1900-000-042](https://www.melett.it/wp-content/uploads/literature/downloads/190115_Gasket_flyer_2019.pdf#page=6)
  lists 38 mm spacing and a different 16 mm centre. [GReddy](https://shopgreddy.com/products/1190020x)
  independently lists a two-bolt 38 mm pattern with M6 × 1 fasteners.
  The exact Neon gasket outline and port diameter remain uncertain.
* [Redat's Mitsubishi tables, pp. 11–12](https://www.redat.com/ZenCataloghi/Mitsubishi.pdf#page=12)
  and the [TD04 exploded drawing, pp. 6–7](https://pics.unlogic.se/3000gt/TD04.pdf#page=6)
  provide the family component order and dimensions. The model uses an
  8.3 / 39.9 × 2.7 mm thrust bearing, a 4.3 mm stepped spacer, a 9.7 mm
  collar, 15.8 × 1.6 mm and 10 × 1 mm split seals and an M5 × 0.8 nose
  thread. [Reverse-rotation thrust bearing](https://www.turbointernational.com/8-e-4139-thrust-bearing-td04-reverse-rot)
  and [SRT-4 rebuild inventory](https://turbobayperformance.com/products/td04lr-performance-rebuild-srt-4-pt-cruiser)
  corroborate the bearing type and the use of journal clips and seals.
  A rotating stepped spacer and flinger straddle the fixed thrust faces.
  Its broad lower scallop opens onto the return. Both shaft seals are
  split piston rings. The insert and compressor cover have separate
  elastomer O-rings sized to the modeled registers. Pad shape, hidden
  ring grooves, thread hand and precise axial stack remain unverified.

The welded turbine and shaft stay together. The nut, compressor, retaining
rings, sealing insert, deflector, thrust parts and journals separate along
the shaft. The rubber cuffs flex at their ends. Flare nuts stay on their
tubes, the brazed eyes move with those tubes and washers separate from the
eyes. The drain's insulation stays over the pipe. The sectioned passages
show separate coolant and oil paths, including both journal feeds and a
thrust feed. Their internal routing and clearances are fitted, as are the
motions of the loose parts. The model does not calculate journal precession,
bearing film thickness or balancing corrections. Intermediate display poses
are unsuitable as a workshop disassembly procedure.

## Checks

`tests/test_manifolds.gd` covers attachment, flow and stay clearances.
`tests/test_cartridge.gd` covers the cartridge inventory, diameters, oil
passages, coolant jacket, rotor relationships and the order of removal.
`tests/test_fasteners.gd` checks every label on this page against the model.
