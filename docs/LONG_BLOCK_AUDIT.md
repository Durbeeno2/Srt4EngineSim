# SRT-4 long block geometry check

Dimensions below are in millimetres in the engine's build frame. The timing end is −X. Nominals selected inside a service range describe the simulated engine. They are unsuitable for machining or parts ordering.

## Castings

- **Block and bedplate.** The outer shape, machined faces, bores and threads follow measurements of a real SRT-4 block. The five main bearings sit at −192, −96, 0, 96 and 192. The deck is 238.14 above the crank and the head gasket is 0.71 thick. Water jacket and oil galleries inside are estimates.
- **Cylinder head.** Casting, screw holes and end faces follow measurements of a real head. The camshafts are 130.3 apart. Versions up to v0.80 had them 6 mm closer together and 15 mm too high. The cover outline follows PL 9-122 Fig. 39 on the same holes. Heights are good to about 2 mm.
- **Oil pump.** Its bolt pattern comes from the block. PL 9-150 and the pan rail set the rest.

## Bearing and ring pack

The [2005 PL/SRT-4 engine tables](https://zinref.ru/avtomobili/Dodge/150_Dodge_Neon_Neon_SRT-4_2005_manual_english/252.htm) give the piston, crank and rod limits. The [bearing installation figures](https://zinref.ru/avtomobili/Dodge/150_Dodge_Neon_Neon_SRT-4_2005_manual_english/259.htm) show oil grooves and a plain lower thrust shell. The modeled No. 3 thrust faces give 0.20 total endplay. The rod side lands give 0.24 clearance. The end saddles remain locally narrow to clear the drive and sensor hardware.

- Sections through the block locate the upper main feeds about 32° from +Y toward +Z. Crank sections locate the cross-drilled holes near −55° on mains 1, 2, 4 and 5. Visible pin openings are near −52° on throws 1 and 4 and +124° on 2 and 3. The model represents the external openings and their bore walls. The interior oil drill paths, second shell hole angles and groove profiles need direct measurements.
- The ring grooves are 3.80, 4.21 and 2.89 deep from the land. The compression rings have 0.30 installed gaps. The two oil rails have 0.40 gaps. The second ring has a lower scraper relief. Gap locations follow [Group 9 Figs. 84–86](https://zinref.ru/avtomobili/Dodge/150_Dodge_Neon_Neon_SRT-4_2005_manual_english/261.htm) as assembled. Rail sections, expander folds and edge relief are estimates. Ring movement in service is outside the model.

## Valvetrain

The [turbo engine tables](https://zinref.ru/avtomobili/Dodge/150_Dodge_Neon_Neon_SRT-4_2005_manual_english/253.htm) were used for the cam journals and valve springs. A shared mesh blends from 38.0 installed height to 29.75 at full intake lift and 31.40 at full exhaust lift. The active wire retains its 3.61 section. Closed poppets meet the angled seats. Split locks follow the stem groove. Ground-end transitions and keeper details are fitted approximations.

PL 9-120 Figs. 32–33 show the L1/R1 bridge and wider intake thrust bearing. Six end screws use M8 seats and eighteen use M6 seats. The model has a timing-end bridge, wider caps on those six M8 axes, separate bored pads and clearance between the screw flanges and arches. The bridge section, ear outlines and exact cap widths are fitted. Small casting details and individual oil slots remain unverified.

## Thermostat

The [2004 Neon cooling catalog](https://www.moparpartsgiant.com/parts-list/2004-dodge-neon/cooling/radiator_related_parts.html) identifies the outlet pair as 6101939 M6 × 1 × 30. It lists three 6504171 M8 × 1.25 × 32 screws without a corresponding leader. The lower assignment follows the [EDV parts plate](https://www.moparpartsgiant.com/parts-list/2007-chrysler-pt_cruiser/cooling/thermostat_related_parts.html) with the same 4884220AA outlet and 4792637AA gasket. Hole spacing and seats were measured on the housing.

The seal captures the 45.85 outside diameter of an [equivalent Stant 14209](https://www.autopartsprime.com/p/2005-dodge-stratus-thermostat). The replacement envelope and Group 7 Fig. 16 guide the cold poppet and bridge. Internal spring proportions and exact seal cross section remain illustrative.

## Intermediate shaft bracket at the rear of the block

The support uses the staggered pair of machined pads on the back of the block. The timing-end pad is higher than the inner pad. The mounting assignment follows the sight lines in [PL 3-8 Fig. 17](https://www.todomecanica.com/component/k2/download/2799_bd5abce6300c24a699f1907efc6e3cf5.html#page=101) and the installed and removed views in [PL 3-21 Figs. 1–2](https://www.todomecanica.com/component/k2/download/2799_bd5abce6300c24a699f1907efc6e3cf5.html#page=114). The pad centers measure (−112.7, 56.7, 103.1) and (−8.6, 15.0, 125.7). The manual gives no dimensioned bracket drawing.

Two M10 × 1.5 × 25 screws fix the bracket to the block. Two M8 × 1.25 × 20 screws pass through the slotted steel sleeves into the foot along the axle axis. See [Modern Performance's hardware guide](https://blog.modernperformance.com/bolts-that-secure-the-intermediate-shaft-on-2003-2005-dodge-srt-4-to-engine), the [Mopar parts plate](https://www.moparpartsgiant.com/parts-list/2004-dodge-neon/front_suspension_drive/shaft_front_drive.html) and the [bearing housing](https://www.modernperformance.com/products/oem-style-intermediate-shaft-bearing). The bracket profile, flange heights, 11 mm upper grip and clearance bores are fitted.

Run `tests/test_axles.gd` to check both mounting pairs on the installed geometry. Probes sample seat contacts, shank clearance, depth and removal clearance.

**Inspect → Axles & CV → Carrier bearing** shows the bearing coming off as a shop would do it: bracket, retaining ring and slinger, housing with the bearing, then the bearing out of the housing. The last step opens the bearing to show its balls, cage and seals. The manual replaces shaft and bearing as one unit, so that step has no service procedure behind it.

## Rechecking

Run `tests/test_long_block.gd` with Godot in headless mode. It probes triangles for journal openings, clearances, ring gaps, valve seat contact, bolt seats and thermostat registration. It also drives the live spring meshes at five crank positions. These tests verify the modeled geometry against selected dimensions. The measurements and reference photos behind the castings are private comparison material and are not part of this repository.
