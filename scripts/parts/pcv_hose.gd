## PL 14 Fig. 27 and the EDV crankcase ventilation plate (5045007AB,
## 4884479AB, two 6502017 clips). The metered leg connects to the intake
## neck downstream of the blade. Its elbow is separate from the clean-air
## hose across the transmission end. See installed 00/09, the loose
## s-l1200 casting and BWoody catch-can removal step 1 for the original
## hard line with rubber ends. Bends and sizes are photo fits in mm.
const I = preload("res://scripts/parts/induction.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const INSERT := 16.5
const OD_RADIUS := 4.75
const ID_RADIUS := 3.45
const CUFF := 7.25
const VALVE := BlockHead.PCV_LIP + Vector3.UP * 16.4
static var _out := Vector3(.05,-.04,-1).normalized()


## Fit the moulded elbow between the oil cap and the inner timing guard.
## A circular bend starts just past the tip of the second retention barb.
static func _elbow() -> PackedVector3Array:
	var axis := BlockHead.PCV_DIR
	var p := PackedVector3Array()
	for d in [8.55,9.0,14.95,15.05,17.8,18.1,21.4,21.8]:
		p.append(VALVE+axis*d)
	var a := axis.angle_to(_out)
	var corner := p[-1]+axis*9.0*tan(a*.5)
	var end := corner+_out*9.0*tan(a*.5)
	var handle := 12.0*tan(a*.25)
	MeshKit.append_bend(p,p[-1]+axis*handle,end-_out*handle,end)
	for d in [2.0,4.0,4.25,12.0,19.5,20.0]: p.append(end+_out*d)
	return p


## The tube tucks between the cover and the rail, drops through the first
## runner gap and passes behind the plenum on the radiator side of the
## dipstick. Keep both socket inserts straight along their respective axes.
static func _pipe() -> PackedVector3Array:
	var elbow := _elbow()
	var p := PackedVector3Array([elbow[-4],elbow[-1],elbow[-1]+_out*4.0])
	MeshKit.append_bend(p,p[-1]+_out*52,Vector3(-196,407,-120),Vector3(-146,386,-120))
	MeshKit.append_bend(p,Vector3(-110,371,-120),Vector3(-94,363,-118),Vector3(-94,346,-127))
	MeshKit.append_bend(p,Vector3(-94,329,-136),Vector3(-94,319,-172),Vector3(-94,272,-174))
	MeshKit.append_bend(p,Vector3(-94,200,-177),Vector3(-77,180,-174),Vector3(-31,163,-175))
	MeshKit.append_bend(p,Vector3(15,146,-176),Vector3(86,126,-168),Vector3(124,86,-188))
	var tap := I.pcv_tap()
	var axis := I.pcv_axis()
	var turn := tap+axis*27
	MeshKit.append_bend(p,Vector3(148,61,-201),turn+axis*26,turn)
	p.append(tap+axis*22)
	p.append(tap+axis*5)
	return p


## Centreline between the two seated ends, without repeating the laps.
static func path() -> PackedVector3Array:
	var p := _elbow()
	p.append_array(_pipe().slice(2))
	p.append(I.pcv_tap())
	p.append(I.pcv_tap()-I.pcv_axis()*INSERT)
	return p


## Pivot beside the first runner gap as the lower cuff pulls off its
## spigot. Translating the entire assembly straight down would trap the
## hard line under the intake flange. The pipe and lower cuff move together.
static func withdrawal(amount: float) -> Transform3D:
	var tap := I.pcv_tap()
	var axis := I.pcv_axis()
	var arm := (tap-Vector3(-94,342,-130)).slide(axis)
	var travel := 42.0*amount
	var turn := Basis(arm.cross(axis).normalized(),travel/arm.length())
	return Transform3D(turn,(tap+axis*travel-turn*tap)*MeshKit.MM)


## Sweep concentric rings together so the bore and the annular ends share
## their seams through the bend. The cuff bore follows the cover barbs.
static func _wall(p: PackedVector3Array, inner: PackedFloat32Array,
		outer: PackedFloat32Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_in := PackedVector3Array()
	var prev_out := PackedVector3Array()
	var n := Vector3.UP
	for i in p.size():
		var t := (p[mini(i+1,p.size()-1)]-p[maxi(0,i-1)]).normalized()
		n = n.slide(t).normalized()
		var b := t.cross(n)
		var inside := PackedVector3Array()
		var outside := PackedVector3Array()
		for j in 20:
			var a := TAU*j/20
			var v := n*cos(a)+b*sin(a)
			inside.append(p[i]+v*inner[mini(i,inner.size()-1)])
			outside.append(p[i]+v*outer[mini(i,outer.size()-1)])
		if i == 0:
			st.set_smooth_group(1)
			BlockHead._strip(st,inside,outside)
			st.set_smooth_group(0)
		else:
			BlockHead._strip(st,prev_out,outside)
			BlockHead._strip(st,inside,prev_in)
		prev_in = inside
		prev_out = outside
	st.set_smooth_group(1)
	BlockHead._strip(st,prev_out,prev_in)
	return MeshKit._finish(st)


## The valve-side elbow stays on the rising cover. Ease the pipe out of
## that socket first, bow around the timing guard until the rail cover
## clears, then relax. These are display poses, not a stiffness model.
const STAGES := [0.0,.001,.14,.33,.50]


static func line() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var inner := PackedFloat32Array([ID_RADIUS])
	var outer := PackedFloat32Array([OD_RADIUS])
	var rest := _pipe()
	var poses := []
	for stage in range(1,4):
		var p := rest.duplicate()
		var local := withdrawal(STAGES[stage]).basis.inverse()
		for j in p.size():
			var end := smoothstep(421,446,p[j].y)
			var bend := smoothstep(390,432,p[j].y)
			var shoulder := smoothstep(366,398,p[j].y)*(1-bend)
			var delta := _out*18.0*end
			if stage>1:
				delta += Vector3.LEFT*26.0*bend
				if stage==2:
					delta += Vector3(-19,0,13)*shoulder+Vector3.UP*11.0*end
				else:
					delta += Vector3(-36,0,4)*shoulder
			p[j] += local*delta
		var pose := _wall(p,inner,outer).surface_get_arrays(0)
		pose[Mesh.ARRAY_INDEX] = null
		mesh.add_blend_shape("Withdraw%d"%stage)
		poses.append(pose)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_wall(rest,inner,outer).surface_get_arrays(0),poses)
	return mesh


static func flex(pipe: MeshInstance3D, amount: float) -> void:
	for i in range(1,4):
		var weight := clampf(inverse_lerp(STAGES[i-1],STAGES[i],amount),0,1)
		weight -= clampf(inverse_lerp(STAGES[i],STAGES[i+1],amount),0,1)
		pipe.set_blend_shape_value(i-1,weight)


static func elbow() -> ArrayMesh:
	var p := _elbow()
	var inner := PackedFloat32Array([4.33,4.05,4.05,4.6,4.0,4.5,3.85,ID_RADIUS])
	var outer := PackedFloat32Array([6.95,CUFF,CUFF,7.45,7.4,7.45,CUFF])
	inner.resize(p.size())
	outer.resize(p.size())
	for i in range(7,p.size()):
		inner[i] = OD_RADIUS if i>=p.size()-4 else ID_RADIUS
		outer[i] = CUFF
	outer[-1] -= .35
	return _wall(p,inner,outer)


static func hose() -> ArrayMesh:
	var socket := F.turn([[4.1,-INSERT],[6.95,-INSERT],[7.5,-16],[7.5,-4.5],
		[7.85,-2.5],[7.85,-.9],[7.55,2],[7.55,21.6],[7.15,22],[OD_RADIUS,22],
		[OD_RADIUS,5],[ID_RADIUS,5],[ID_RADIUS,0],[4.1,0],[4.9,-.9],[4.9,-2.5],
		[4.1,-3.5],[4.1,-INSERT]],I.pcv_tap(),Basis(Quaternion(Vector3.UP,I.pcv_axis())))
	return MeshKit.merge([socket])


## The 6502017 spring band has a forked tab overlapping a single tongue.
static func _clip(parts: Array, center: Vector3, axis: Vector3) -> void:
	var up := Vector3.UP.slide(axis).normalized()
	var frame := Basis(up.cross(axis),up,axis)
	var bridge := MeshKit.circle(CUFF+.68,Vector2.ZERO,12,4.20,5.22)
	bridge.append_array(MeshKit.circle(CUFF,Vector2.ZERO,12,5.22,4.20))
	parts.append(F.piece(MeshKit.extrude(bridge,6.65),center,frame))
	for side in range(-1,2):
		var single := side==0
		var lo := 5.22 if single else 1.28
		var hi := TAU+1.86 if single else 4.20
		var arc := MeshKit.circle(CUFF+.68,Vector2.ZERO,32,lo,hi)
		arc.append_array(MeshKit.circle(CUFF,Vector2.ZERO,32,hi,lo))
		parts.append(F.piece(MeshKit.extrude(arc,3.2 if single else 1.55),
			center+axis*side*2.55,frame))
		var turn := frame*Basis(Vector3.BACK,(hi if single else lo))
		var tab := F.plate(5.75,.82,.33,3.2 if single else 1.55,center+
			turn*Vector3(CUFF+3,.32,side*2.55),turn)
		parts.append(tab)
		if not single and side>0:
			parts.append(F.plate(.96,.82,.25,5.0,center+turn*Vector3(CUFF+5.4,.32,0),turn))


static func clips() -> ArrayMesh:
	var parts := []
	_clip(parts,VALVE+BlockHead.PCV_DIR*12.2,BlockHead.PCV_DIR)
	_clip(parts,_elbow()[-1]-_out*8.0,_out)
	return MeshKit.merge(parts)
