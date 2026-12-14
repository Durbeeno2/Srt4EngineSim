## PL/SRT-4 9-140 Fig. 87, T850 Figs. 17–19, 19-46/47 Figs. 23–24.
## The two routing clamps are captured by the collar studs. Their M8
## extensions carry the separate hot pipe and 6100050 nut/washer units.
## refs/30-charge-pipes/00 for installed orientation, 02 and 06 for
## 05290252AE slotted feet. Gauges, radii and bends are photo estimates.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Collar = preload("res://scripts/parts/flywheel_shield.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const PRESSURE_X := 248.0
const RETURN_X := 271.0
const LINE_Y := -171.0
const LINE_R := 5.0
const FOOT_GAUGE := 2.2
const FOOT_WIDTH := 38.5


## Twin steel saddle. The flange turns down just beyond the M10 head to
## pass below the lip of the bellhousing. The two lines run along Z.
static func _strap(z:float, metal:Array, inserts:Array) -> void:
	var x := Collar.STUD_X
	var y := Collar.STUD_SEAT-.03
	var gauge := Collar.CLAMP_THICKNESS
	var outline := Case._fillet([Vector2(-11,-6),Vector2(-7,-10),
		Vector2(6,-10),Vector2(10,-7),Vector2(10,7),Vector2(6,10),
		Vector2(-7,10),Vector2(-11,6)],3)
	var plate := BlockHead._drilled(outline,[K.circle(5.38,Vector2.ZERO,28)],gauge)
	metal.append(F.piece(plate,Vector3(x,y-gauge*.5,z),F.FLAT))
	var r := LINE_R+1.65
	var top := LINE_Y + r + .04
	var bend := Case._fillet([Vector2(x+9.8,y),Vector2(x+12.5,y),
		Vector2(x+14,top+gauge),Vector2(RETURN_X+r+2,top+gauge),
		Vector2(RETURN_X+r+2,top),Vector2(x+12.25,top),
		Vector2(x+10.7,y-gauge),Vector2(x+9.8,y-gauge)],1.7)
	metal.append(F.piece(K.extrude(bend,14),Vector3.BACK*z))
	for cx:float in [PRESSURE_X,RETURN_X]:
		# Rolled lips keep each isolator centred in the strap.
		inserts.append(F.turn([[LINE_R+.055,-9.3],[r+.7,-9.3],[r+1,-9.0],
			[r+1,-7.2],[r,-7.2],[r,7.2],[r+1,7.2],[r+1,9.0],[r+.7,9.3],
			[LINE_R+.055,9.3],[LINE_R+.055,-9.3]],Vector3(cx,LINE_Y,z),F.aim(Vector3.BACK)))
		var center := Vector2(cx,LINE_Y)
		var outer := K.circle(r+1.68,center,22,PI,TAU)
		var inner := K.circle(r+.04,center,22,PI,TAU)
		inner.reverse()
		outer.append_array([Vector2(cx+r+1.68,top+.4),Vector2(cx+r+.04,top+.4)])
		outer.append_array(inner)
		outer.append_array([Vector2(cx-r-.04,top+.4),Vector2(cx-r-1.68,top+.4)])
		metal.append(F.piece(K.extrude(outer,14),Vector3.BACK*z))


## The slot is offset toward the outside end of each welded tab. A rolled
## heel follows the upper quadrant of the tube instead of cutting through it.
static func _foot(side:int, tabs:Array, nuts:Array) -> void:
	var z := Collar.STUD_Z*side
	var cz := z-side*8.6
	var top := Collar.PIPE_SEAT-.04
	var bottom := top-FOOT_GAUGE
	var c := Vector2(InductionParts.HOT_RUN_X,InductionParts.HOT_RUN_Y)
	var radius := InductionParts.HOT_RADIUS+.035
	var angle := asin((bottom-c.y)/radius)
	var heel := c + Vector2.from_angle(angle)*radius
	var start := heel.x+2.8
	var end := Collar.STUD_X+10.5
	var slot := Transform2D(0,Vector2(Collar.STUD_X,z-cz))*K.rounded_rect(10.2,14,4.9)
	var edge := Transform2D(0,Vector2((start+end)*.5,0))*K.rounded_rect(end-start,FOOT_WIDTH,2.5)
	var tab := BlockHead._drilled(Case._dense(edge),[slot],FOOT_GAUGE)
	tabs.append(F.piece(tab,Vector3(0,(top+bottom)*.5,cz),F.FLAT))
	var band := K.circle(radius,c,10,angle,deg_to_rad(73))
	var back := K.circle(radius+FOOT_GAUGE,c,10,angle,deg_to_rad(73))
	back.reverse()
	band.append_array(back)
	band.append_array([Vector2(start+.15,top),Vector2(start+.15,bottom)])
	tabs.append(F.piece(K.extrude(band,FOOT_WIDTH-5),Vector3.BACK*cz))
	# Two hex nuts with captive washers, Mopar 6100050, M8 × 1.25.
	var at := Vector3(Collar.STUD_X,bottom-.035,z)
	nuts.append(F.turn([[4.2,0],[8.95,0],[9.35,-.3],[9.35,-1.15],
		[8.95,-1.45],[4.2,-1.45],[4.2,0]],at))
	# Keep the bore round even though the wrench flats have six sides.
	var hex := Case._dense(K.circle(7.5,Vector2.ZERO,6))
	var nut := BlockHead._drilled(hex,[K.circle(4.2,Vector2.ZERO,24)],5.6)
	nuts.append(F.piece(nut,at+Vector3.DOWN*4.25,F.FLAT))
	nuts.append(F.turn([[4.2,-7.05],[6.45,-7.05],[5.9,-7.42],
		[4.2,-7.42],[4.2,-7.05]],at))


## White two-line hot pipe stencil in refs/30-charge-pipes/06. Curve
## the lettering over the underside of the tube in the mirrored frame.
static func _mark() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius := InductionParts.HOT_RADIUS+.18
	for row in [["05290252AE",44,5.4,3.2],["ASSY",17,4.1,-3.1]]:
		for p in K.arc_text(row[0],row[1],row[2],row[3]).get_faces():
			var a:float = p.z/K.MM/radius
			st.add_vertex(Vector3(InductionParts.HOT_RUN_X+sin(a)*radius,
				InductionParts.HOT_RUN_Y-cos(a)*radius,p.x/K.MM)*K.MM)
	return K._finish(st)


static func build() -> Dictionary:
	var straps := []
	var inserts := []
	var tabs := []
	var nuts := []
	for side in [-1,1]:
		_strap(Collar.STUD_Z*side,straps,inserts)
		_foot(side,tabs,nuts)
	return {
		"PSRoutingClamps":[K.merge(straps),Color("#5f5d57"),.61],
		"PSClampInserts":[K.merge(inserts),Color("#29292b"),.08],
		"HotPipeMark":[_mark(),Color("#b9b8b1"),.08],
		"HotPipeTabs":[K.merge(tabs),Color("#313335"),.48],
		"HotPipeNuts":[K.merge(nuts),Color("#93928b"),.72],
	}
