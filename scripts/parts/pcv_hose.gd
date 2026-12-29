## Crankcase vent hose 4884702AB, one moulded piece from the PCV valve
## 4884479AB to the steel nipple on the intake neck. One 6502017 spring clip
## holds the lower end, the upper end grips the barbs of the valve.
## Route: both edges of the hose in a stock engine bay photo, within 1 mm at
## the oil cap, between the runners and at the neck, plus FSM 9-121 Fig. 37 and
## 9-155 Fig. 125. The last bend is one smooth curve that fits that car and 20/02 (2-3 mm).
## Beside the coolant housing it is hidden. There it follows
## the only gap wide enough for it. Bore and wall are estimates.
const I = preload("res://scripts/parts/induction.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
## The hose is pushed down to the collar of the nipple (20/02).
const INSERT := 25.3
const OD_RADIUS := 7.7
const ID_RADIUS := 4.2
const SEAT := 8.2                          # cut end over the valve's shoulder
const VALVE := BlockHead.Head.PCV + Vector3.UP * BlockHead.PCV_OUTLET
const ROUTE := [Vector3(-219.6,472.6,-26),Vector3(-221.8,476,-41),Vector3(-224.3,476,-57.4),Vector3(-224.6,471.3,-73.8),
	Vector3(-224.4,463.6,-90.3),Vector3(-225.6,454,-107),Vector3(-224,440.8,-122),Vector3(-217.8,422.6,-135),
	Vector3(-208.2,398.7,-146.4),Vector3(-195.6,366,-155.2),Vector3(-187.4,343.5,-159.2),Vector3(-183,329.6,-166.8),
	Vector3(-182.6,320,-174.2),Vector3(-182.4,309,-177),Vector3(-180.7,295.9,-172),Vector3(-178.7,276,-179.2),
	Vector3(-177.4,259,-184),Vector3(-165,251.3,-184.4),Vector3(-142.6,254.5,-182),Vector3(-116.2,260.8,-175.9),
	Vector3(-87,245.6,-181.1),Vector3(-56.6,231.4,-187.4),Vector3(-20.6,227.3,-189.1),Vector3(19.1,229.8,-187.9),
	Vector3(58.2,233.3,-188.4),Vector3(98.7,238.1,-190.3),Vector3(140.5,245.3,-189),Vector3(169,247.4,-190.1),
	Vector3(190.9,248,-193.2),Vector3(209.4,246.2,-198.2),Vector3(224.8,242.3,-204.5),Vector3(237.5,236.8,-211.4),Vector3(247.6,229.9,-218.5),
	Vector3(255.4,222,-225.1),Vector3(261.2,213.5,-230.6),Vector3(265.8,204.9,-233.5)]


## The same 6502017 clip on the breather hose, over the nipple next to the end of the
## cover's boss as in the stock engine bay photo.
static func breather_clip() -> ArrayMesh:
	var out := []
	var line := preload("res://scripts/parts/loom_paths.gd").path("Breather")
	preload("res://scripts/parts/heater_hoses.gd").spring_band(out,line[0]+Vector3.LEFT*5.7,Vector3.RIGHT,Vector3(0,-.45,-.9),7.9)
	return MeshKit.merge(out)


## Centreline from the cut end on the valve to the cut end on the nipple.
static func path() -> PackedVector3Array:
	var axis := BlockHead.PCV_DIR
	var tap := I.pcv_tap()
	var up := I.pcv_axis()
	var points := PackedVector3Array([VALVE+axis*SEAT,VALVE+axis*14,VALVE+axis*20])
	points.append_array(PackedVector3Array(ROUTE))
	points.append_array(PackedVector3Array([tap+up*1.5,tap-up*6,tap-up*14,tap-up*INSERT]))
	return MeshKit.spline(points,5)


static func _lengths(p: PackedVector3Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0])
	for i in range(1,p.size()): out.append(out[-1]+p[i].distance_to(p[i-1]))
	return out


## Sweep concentric rings together so the bore and the annular ends share
## their seams through the bends.
static func _wall(p: PackedVector3Array) -> ArrayMesh:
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
		var lip := .5 if i in [0,p.size()-1] else 0.0
		for j in 22:
			var a := TAU*j/22
			var v := n*cos(a)+b*sin(a)
			inside.append(p[i]+v*(ID_RADIUS+lip*.5))
			outside.append(p[i]+v*(OD_RADIUS-lip))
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


## Exploded view: the hose stays behind the runners and travels with the
## manifold. First both ends come off, then the upper leg swings outboard
## while the head cover rises past it. Display poses, not a stiffness model.
const STAGES := [0.0,.02,.14,.33,.50]


static func hose() -> ArrayMesh:
	var rest := path()
	var run := _lengths(rest)
	var total := run[-1]
	var poses := []
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for stage in range(1,4):
		var p := rest.duplicate()
		for j in p.size():
			var top := 1-smoothstep(16,75,run[j])
			var leg := 1-smoothstep(120,250,run[j])
			var tail := smoothstep(total-110,total-36,run[j])
			p[j] += BlockHead.PCV_DIR*16*top+I.pcv_axis()*(INSERT+5)*tail
			if stage>1: p[j] += Vector3.LEFT*26*leg
			if stage>2: p[j] += Vector3(-6,0,-6)*leg
		var pose := _wall(p).surface_get_arrays(0)
		pose[Mesh.ARRAY_INDEX] = null
		mesh.add_blend_shape("Withdraw%d"%stage)
		poses.append(pose)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_wall(rest).surface_get_arrays(0),poses)
	return mesh


static func flex(pipe: MeshInstance3D, amount: float) -> void:
	for i in range(1,4):
		var weight := clampf(inverse_lerp(STAGES[i-1],STAGES[i],amount),0,1)
		if i<3: weight -= clampf(inverse_lerp(STAGES[i],STAGES[i+1],amount),0,1)
		pipe.set_blend_shape_value(i-1,weight)


## The 6502017 spring band has a forked tab overlapping a single tongue.
static func _clip(parts: Array, center: Vector3, axis: Vector3, clock: Vector3) -> void:
	var up := clock.slide(axis).normalized()
	var frame := Basis(up.cross(axis),up,axis)
	var r := OD_RADIUS
	var bridge := MeshKit.circle(r+.68,Vector2.ZERO,12,4.20,5.22)
	bridge.append_array(MeshKit.circle(r,Vector2.ZERO,12,5.22,4.20))
	parts.append(F.piece(MeshKit.extrude(bridge,6.65),center,frame))
	for side in range(-1,2):
		var single := side==0
		var lo := 5.22 if single else 1.28
		var hi := TAU+1.86 if single else 4.20
		var arc := MeshKit.circle(r+.68,Vector2.ZERO,32,lo,hi)
		arc.append_array(MeshKit.circle(r,Vector2.ZERO,32,hi,lo))
		parts.append(F.piece(MeshKit.extrude(arc,3.2 if single else 1.55),
			center+axis*side*2.55,frame))
		var turn := frame*Basis(Vector3.BACK,(hi if single else lo))
		var tab := F.plate(5.75,.82,.33,3.2 if single else 1.55,center+
			turn*Vector3(r+3,.32,side*2.55),turn)
		parts.append(tab)
		if not single and side>0:
			parts.append(F.plate(.96,.82,.25,5.0,center+turn*Vector3(r+5.4,.32,0),turn))


static func clips() -> ArrayMesh:
	var parts := []
	_clip(parts,I.pcv_tap()-I.pcv_axis()*5.0,I.pcv_axis(),Vector3(.5,0,-1))
	return MeshKit.merge(parts)
