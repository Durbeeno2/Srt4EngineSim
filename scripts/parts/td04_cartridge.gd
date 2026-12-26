## 49377-00220 / TD04LR. Bearings are TD04 family service dimensions,
## not an OEM tolerance drawing. See MANIFOLD_SUPPORTS.md for sources.
## Local X is the shaft line. All builders use mm about TurboParts.CENTER.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const FlangeBolt = preload("res://scripts/parts/flange_bolt.gd")
const X := Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK)
const YZ := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const ROTOR_KEYS := ["TurboShaft","TurboThrustSpacer","TurboThrustCollar","TurboShaftNut"]
const BRONZE_KEYS := ["TurboHotBearing","TurboColdBearing","TurboThrustBearing"]
# Melett TD04 pp. 6–8, standard journal shaft OD 7.490–7.493.
# This is a family fit for the nominal 7.5 mm TD04LR shaft.
const JOURNAL_SHAFT_R := 3.746
const HOT_CLIP_X := -4.46
const COLD_CLIP_X := 2.46


static func _turned(points: Array,seg:=48) -> ArrayMesh:
	return K.merge([[K.lathe(PackedVector2Array(points),seg),Transform3D(X,Vector3.ZERO)]])


static func _flat(outline: PackedVector2Array,holes: Array,x: float,t: float) -> ArrayMesh:
	return K.merge([[BlockHead._drilled(outline,holes,t),Transform3D(YZ,Vector3.RIGHT*x*K.MM)]])


static func _oring(x: float,r: float,w:float) -> ArrayMesh:
	var section:=K.circle(w,Vector2(r,x),12)
	section.append(section[0])
	return K.merge([[K.lathe(section,80),Transform3D(X,Vector3.ZERO)]])


static func _split(x:float,r:float,outer:float,t:float,gap:float,eyes:=false) -> ArrayMesh:
	var rim:=K.circle(outer,Vector2.ZERO,64,gap,TAU-gap)
	var inner:=K.circle(r,Vector2.ZERO,64,gap,TAU-gap)
	inner.reverse()
	rim.append_array(inner)
	var holes:=[]
	if eyes:
		for s in [-1,1]:
			var p:=Vector2(18.61,s*4.1)
			rim=Geometry2D.merge_polygons(rim,K.circle(2.47,p))[0]
			holes.append(K.circle(1.17,p,16))
	return _flat(rim,holes,x,t)


## Turbo International 8-E-0371 / MHI 49177-21100. Ø12.92–12.94 OD,
## Ø7.52–7.53 ID, 8 mm long, six cross-drillings. The windows actually
## break through both surfaces. Avoid an inscribed low-poly ID on a 7.5 shaft.
static func _journal() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in 6:
		var prior:=PackedVector3Array()
		var left:=PackedVector3Array()
		var right:=PackedVector3Array()
		for r in [6.465,3.763]:
			var front:=PackedVector3Array()
			var rear:=PackedVector3Array()
			var lower:=PackedVector3Array()
			var upper:=PackedVector3Array()
			var span:=asin(.86/r)
			for i in range(-7,24):
				var a:=PI*clampi(i,0,16)/16
				var phase:=asin(-.86*cos(a)/r)
				if i<0 or i>16:
					phase=signf(phase)*lerpf(span,PI/6,absf(i-clampi(i,0,16))/7)
				var b:=TAU*n/6+phase
				var p:=Vector3(0,cos(b)*r,sin(b)*r)
				front.append(p-Vector3.RIGHT*3.76)
				rear.append(p+Vector3.RIGHT*3.76)
				lower.append(p-Vector3.RIGHT*.86*sin(a))
				upper.append(p+Vector3.RIGHT*.86*sin(a))
			if r>5:
				BlockHead._strip(st,front,lower,false)
				BlockHead._strip(st,upper,rear,false)
			else:
				BlockHead._strip(st,lower,front,false)
				BlockHead._strip(st,rear,upper,false)
			# Sharp, concentric end chamfers, including the ID.
			var lf:=PackedVector3Array()
			var rt:=PackedVector3Array()
			for i in front.size():
				var end:=(front[i]+Vector3.RIGHT*3.76).normalized()*(6.21 if r>5 else 3.96)
				lf.append(end-Vector3.RIGHT*4)
				rt.append(end+Vector3.RIGHT*4)
			st.set_smooth_group(-1)
			if r>5:
				BlockHead._strip(st,lf,front,false)
				BlockHead._strip(st,rear,rt,false)
				left=lf
				right=rt
			else:
				BlockHead._strip(st,front,lf,false)
				BlockHead._strip(st,rt,rear,false)
				BlockHead._strip(st,lf,left,false)
				BlockHead._strip(st,right,rt,false)
			st.set_smooth_group(0)
			var loop:=upper.slice(7,24)
			var other:=lower.slice(8,23)
			other.reverse()
			loop.append_array(other)
			if not prior.is_empty(): BlockHead._strip(st,prior,loop)
			prior=loop
	return K._finish(st)


## Redat TD04 49177-80410 plate, confirmed by Melett TD04 item 9.
## Single broad scallop across the lower edge opens onto the drain.
## Reverse-rotation pad ramp angles and feed clocking are estimates.
static func _thrust() -> ArrayMesh:
	var rim:=K.circle(19.95,Vector2.ZERO,80)
	var scallop:=BlockHead._flange_boundary(K.rounded_rect(22,24,3.9))
	for i in scallop.size():
		scallop[i].x-=19.2+3.0*exp(-scallop[i].y*scallop[i].y/29.)
	rim=Geometry2D.clip_polygons(rim,scallop)[0]
	var face:=_flat(rim,[K.circle(4.15,Vector2.ZERO,40),K.circle(1.25,Vector2(16,4),16)],14.85,2.42)
	var parts:=[[face]]
	for i in 4:
		var a:=TAU*i/4
		var sector:=K.circle(7.25,Vector2.ZERO,10,a+.09,a+PI/2-.09)
		var inner:=K.circle(4.15,Vector2.ZERO,10,a+.09,a+PI/2-.09)
		inner.reverse()
		sector.append_array(inner)
		for s in [-1,1]:
			parts.append([_flat(sector,[],14.85+s*1.28,.14)])
	return K.merge(parts)


## 49377-00220 reverse-rotation shaft. Wheel and shaft stay welded.
## The M5 nose passes through the superback wheel. No separate tip cap.
static func _shaft() -> ArrayMesh:
	var shaft:=_turned([Vector2(0,-20),Vector2(7.66,-20),Vector2(7.76,-19.84),
		Vector2(7.76,-18.04),Vector2(6.93,-18.04),Vector2(6.93,-16.36),
		Vector2(7.76,-16.36),Vector2(7.76,-15.82),Vector2(7.45,-15.52),
		Vector2(4.65,-15.52),Vector2(JOURNAL_SHAFT_R,-14.84),Vector2(JOURNAL_SHAFT_R,12),
		Vector2(2.5,12),Vector2(2.5,55.8),Vector2(2.068,56),Vector2(0,56)],48)
	var tip:=_turned([Vector2(0,62),Vector2(2.068,62),Vector2(1.83,62.3),Vector2(0,62.3)],24)
	return K.merge([[shaft],[FlangeBolt.thread(2.5,.8,56,62,24),Transform3D(X,Vector3.ZERO)],[tip]])


static func _nut() -> ArrayMesh:
	var flange:=_turned([Vector2(2.56,56.5),Vector2(4.84,56.5),Vector2(5.1,56.72),
		Vector2(5.1,57.1),Vector2(4.6,57.45),Vector2(2.56,57.45),Vector2(2.56,56.5)],32)
	var hex:=K.lathe(PackedVector2Array([Vector2(2.98,57.45),Vector2(4.62,57.45),
		Vector2(4.62,60.97),Vector2(4.0,61.45),Vector2(2.98,61.45),Vector2(2.98,57.45)]),6,false)
	return K.merge([[flange],[hex,Transform3D(X,Vector3.ZERO)]])


# Each journal withdraws before its ring. The annular register bridges
# the drain cavity and captures the small internal retainer on both sides.
static func _journal_seat(x:float) -> ArrayMesh:
	return _turned([Vector2(6.57,x-1.2),Vector2(7.65,x-1.2),Vector2(7.65,x+1.2),
		Vector2(6.57,x+1.2),Vector2(6.57,x+.51),Vector2(6.9,x+.51),
		Vector2(6.9,x-.51),Vector2(6.57,x-.51),Vector2(6.57,x-1.2)])


## Use a distinct bearing bore, grooved seal insert and external seal land.
## CHRA casting in tools/cast_cartridge.py opens directly into both profiles.
static func registers() -> ArrayMesh:
	var hot:=_turned([Vector2(7.96,-18.98),Vector2(9.18,-18.98),Vector2(9.6,-18.54),
		Vector2(23,-18.54),Vector2(24.76,-20.47),Vector2(24.98,-22),
		Vector2(42,-22),Vector2(42,-21),Vector2(38,-18),Vector2(30,-15),
		Vector2(7.96,-15),Vector2(7.96,-18.98)],80)
	var cold:=_turned([Vector2(20.48,16),Vector2(32,16),Vector2(37,19),
		Vector2(41,21.7),Vector2(48.9,21.7),Vector2(49.1,22.1),Vector2(49.1,22.4),
		Vector2(46.44,22.4),Vector2(46.44,25.19),Vector2(49.1,25.19),Vector2(49.1,25.6),
		Vector2(48,26),Vector2(30,26),Vector2(29.6,25.6),Vector2(20.48,25.6),
		Vector2(20.48,25.2),Vector2(22.24,25.2),Vector2(22.24,23.49),
		Vector2(20.48,23.49),Vector2(20.48,16)],80)
	# Pierced seat behind the thrust bearing, aligned to the oil takeoff.
	var seat:=_flat(K.circle(19.95,Vector2.ZERO,72),[K.circle(7.55),K.circle(1.25,Vector2(16,4)),
		K.circle(2.5,Vector2(-16,0))],12.865,1.55)
	return K.merge([[hot],[cold],[seat],[_journal_seat(HOT_CLIP_X)],[_journal_seat(COLD_CLIP_X)]])


static func parts() -> Dictionary:
	var journal:=_journal()
	var deflector:=_turned([Vector2(8.12,18.9),Vector2(8.55,18.9),Vector2(8.86,17.15),
		Vector2(9.55,16.71),Vector2(13.75,16.71),Vector2(13.75,16.31),
		Vector2(9.44,16.31),Vector2(8.53,16.88),Vector2(8.12,18.9)])
	var tab:=K.extrude(K.rounded_rect(6,5,1),.4)
	return {
		"TurboShaft":_shaft(),
		"TurboHeatShield":_turned([Vector2(9.26,-19.76),Vector2(23.72,-19.76),
			Vector2(24.38,-21.18),Vector2(24.67,-21.18),Vector2(24.46,-20.45),
			Vector2(23.35,-19.37),Vector2(23,-18.93),Vector2(9.43,-18.93),Vector2(9.26,-19.35),Vector2(9.26,-19.76)],64),
		"TurboTurbineSeal":_split(-17.2,7.05,7.9,1.6,.039),
		"TurboHotClip":_split(HOT_CLIP_X,5.75,6.85,.9,.14),
		"TurboHotBearing":K.merge([[journal,Transform3D(Basis.IDENTITY,Vector3.LEFT*.009)]]),
		"TurboColdBearing":K.merge([[journal,Transform3D(Basis.IDENTITY,Vector3.RIGHT*.007)]]),
		"TurboColdClip":_split(COLD_CLIP_X,5.75,6.85,.9,.14),
		"TurboThrustSpacer":_turned([Vector2(2.55,12),Vector2(5.77,12),Vector2(5.95,12.2),
			Vector2(5.95,13.45),Vector2(4.05,13.45),Vector2(4.05,16.3),Vector2(2.55,16.3),Vector2(2.55,12)]),
		"TurboThrustBearing":_thrust(),
		"TurboOilDeflector":K.merge([[deflector],[tab,Transform3D(YZ,Vector3(16.51,-16,0)*K.MM)]]),
		"TurboThrustCollar":_turned([Vector2(2.55,16.3),Vector2(7,16.3),Vector2(7,17.47),
			Vector2(6.65,17.7),Vector2(5.75,17.7),Vector2(5.75,18.35),Vector2(7,18.55),
			Vector2(7,19.3),Vector2(4.87,19.3),Vector2(4.87,21.56),Vector2(4.18,21.56),
			Vector2(4.18,22.65),Vector2(4.87,22.65),Vector2(4.87,25.68),Vector2(4.49,26),
			Vector2(2.55,26),Vector2(2.55,16.3)]),
		"TurboCompressorSeal":_split(22.1,4.35,5,1,.05),
		"TurboPlateOSeal":_oring(19.25,18.87,1.54),
		"TurboSealPlate":_turned([Vector2(5.07,19.58),Vector2(9.8,19.58),Vector2(10.52,17.07),
			Vector2(20.24,17.07),Vector2(20.24,17.61),Vector2(17.25,17.61),Vector2(17.25,20.9),
			Vector2(20.24,20.9),Vector2(20.24,23.49),Vector2(14,23.49),Vector2(10.25,25.51),
			Vector2(5.42,25.51),Vector2(5.07,25.24),Vector2(5.07,19.58)],72),
		"TurboPlateClip":_split(24.34,18.49,22.1,1.6,.13,true),
		"TurboCoverOSeal":_oring(23.8,47.86,1.34),
		"TurboShaftNut":_nut()
	}
