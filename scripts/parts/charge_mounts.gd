## PL/SRT-4 9-140 Fig. 87, T850 Figs. 17–19, 19-46/47 Figs. 23–24.
## The two routing clamps are captured by the collar studs. Their M8
## extensions carry the separate hot pipe and 6100050 nut/washer units.
## refs/30-charge-pipes/00 for installed orientation, 02 and 06 for the
## 05290252AE slotted feet, PL 11-10 Fig. 15 for the legs under them.
## Plates and slots about 3 mm, gauges, radii and bends estimated.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Collar = preload("res://scripts/parts/flywheel_shield.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const Hoses = preload("res://scripts/parts/charge_hoses.gd")
const PRESSURE_X := Collar.STUD_X+52.2
const RETURN_X := Collar.STUD_X+75.1
# Both runs hang from the two studs and fall with the collar toward the front.
const LINE_Y := -174.5
const LINE_R := 5.0
## Clamp band: lobe radius of the rubber, gauge, width, place behind the stud, rivet.
const BLOCK_R := 8.6
const BAND := 1.5
const BAND_WIDTH := 25.0
const BAND_AFT := 11.0
const RIVET_X := Collar.STUD_X+37.0
const FOOT_GAUGE := 2.2
const FOOT_LENGTH := 52.5
const LEG_WIDTH := 30.0


## Height of the two steering lines at Z.
static func line_y(z:float) -> float:
	return LINE_Y+Collar.SLOPE*z


## Turns a strap or band square to the sloping tube, about its own centre.
static func _along() -> Basis:
	return Basis(Vector3.RIGHT,-atan(Collar.SLOPE))


## Routing clamp of PL 21-81 Fig. 24 and 19-47 Fig. 23. The pad lies between collar and stud
## head, the arm steps 31 down to the lines, and a band riveted to it goes once round a
## double rubber block. refs/30-charge-pipes/00 puts both bands 11 mm behind their studs.
static func _strap(side:int, metal:Array, inserts:Array) -> void:
	var z:float = Collar.STUD_Z*side
	var x := Collar.STUD_X
	var y := Collar.stud_seat(side)-.03
	var mid := z+BAND_AFT
	var run := line_y(mid)
	var gauge := Collar.CLAMP_THICKNESS
	var pad := Case._fillet([Vector2(-15,-7),Vector2(-9,-12.5),Vector2(11,-12.5),Vector2(14.2,-10),Vector2(14.2,12.5),Vector2(-10,12.5),Vector2(-15,8)],3)
	metal.append(F.piece(BlockHead._drilled(pad,[K.circle(5.38,Vector2.ZERO,28)],gauge),Vector3(x,y-gauge*.5,z),F.FLAT))
	var r := BLOCK_R
	var floor := run-r-BAND
	# The arm: down beside the pad, then level on top of the band's riveted end.
	var arm := Case._fillet([Vector2(x+13,y),Vector2(x+16.6,y),Vector2(x+24.6,floor+BAND+gauge),Vector2(PRESSURE_X-r-.6,floor+BAND+gauge),
		Vector2(PRESSURE_X-r-.6,floor+BAND+.02),Vector2(x+22.6,floor+BAND+.02),Vector2(x+14.6,y-gauge),Vector2(x+13,y-gauge)],1.6)
	metal.append(F.piece(K.extrude(arm,25),Vector3.BACK*(z+BAND_AFT*.5)))
	# Pressed beads stiffen both bends.
	for bead:Vector2 in [Vector2(x+15.2,y-gauge-.2),Vector2(x+22.6,floor+BAND+gauge+.6)]:
		metal.append(F.turn([[0,-4],[1.6,-3],[2.6,-1],[2.6,1],[1.6,3],[0,4]],Vector3(bead.x,bead.y,z+BAND_AFT*.5),Basis(Vector3.BACK,PI*.2),12))
	# Band: once round both lobes, its ends one above and one below the arm.
	var outer := PackedVector2Array([Vector2(RIVET_X-6,floor),Vector2(RETURN_X,floor)])
	outer.append_array(K.circle(r+BAND,Vector2(RETURN_X,run),20,-PI*.5,PI*.5))
	outer.append_array(K.circle(r+BAND,Vector2(PRESSURE_X,run),16,PI*.5,PI*1.12))
	var inner := K.circle(r+.03,Vector2(PRESSURE_X,run),16,PI*1.12,PI*.5)
	inner.append_array(K.circle(r+.03,Vector2(RETURN_X,run),20,PI*.5,-PI*.5))
	inner.append(Vector2(RIVET_X-6,floor+BAND))
	outer.append_array([Vector2(PRESSURE_X-r-2.2,floor+BAND+gauge+BAND+.4),Vector2(RIVET_X-5,floor+BAND+gauge+BAND+.4),
		Vector2(RIVET_X-5,floor+BAND+gauge+.4),Vector2(PRESSURE_X-r-.6,floor+BAND+gauge+.4)])
	outer.append_array(inner)
	metal.append(F.piece(K.extrude(outer,BAND_WIDTH),Vector3.BACK*mid))
	metal.append(F.turn([[0,-1.4],[3.1,-1.4],[4.4,-.4],[4.4,0],[2.4,0],[2.4,2*BAND+gauge+.4],[4,2*BAND+gauge+.5],[3,2*BAND+gauge+1.5],[0,2*BAND+gauge+1.5]],Vector3(RIVET_X,floor,mid),Basis.IDENTITY,16))
	# Rubber block with both bores. It stands out a little on either side of the band.
	var edge := K.circle(r,Vector2(RETURN_X-PRESSURE_X,0)*.5,18,-PI*.5,PI*.5)
	edge.append_array(K.circle(r,Vector2(PRESSURE_X-RETURN_X,0)*.5,18,PI*.5,PI*1.5))
	var bores := [K.circle(LINE_R+.06,Vector2(PRESSURE_X-RETURN_X,0)*.5,20),K.circle(LINE_R+.06,Vector2(RETURN_X-PRESSURE_X,0)*.5,20)]
	var middle := Vector3((PRESSURE_X+RETURN_X)*.5,run,mid)
	inserts.append(F.piece(BlockHead._drilled(edge,bores,BAND_WIDTH+5),middle,_along()))


## The slot sits at the outer end of each plate. Nearer to the middle of the tube a leg turns
## down from the plate's inner edge and lies round the side of the tube, where it is welded.
static func _foot(side:int, tabs:Array, nuts:Array) -> void:
	var z := Collar.STUD_Z*side
	var cz := z-side*14.6
	var leg_z := z-side*21.5
	var top := Collar.pipe_seat(side)-.04
	var bottom := top-FOOT_GAUGE
	var c := Vector2(Hoses.RUN_X,Hoses.run_y(leg_z))
	var inner := Collar.STUD_X-11.0
	var end := Collar.STUD_X+8.0
	var slot := Transform2D(0,Vector2(Collar.STUD_X,z-cz))*K.rounded_rect(9.6,15.6,4.7)
	var edge := Transform2D(0,Vector2((inner+end)*.5,0))*K.rounded_rect(end-inner,FOOT_LENGTH,4.5)
	var tab := BlockHead._drilled(Case._dense(edge),[slot],FOOT_GAUGE)
	tabs.append(F.piece(tab,Vector3(0,(top+bottom)*.5,cz),F.FLAT))
	# Middle of the leg's strip: out of the plate, round the bend, down to the tube and round it.
	var r := Hoses.TUBE_R+FOOT_GAUGE*.5+.03
	var knee := Vector2(inner-1.5,(top+bottom)*.5)-c
	var touch := knee.angle()-acos(r/knee.length())
	var down := knee.direction_to(Vector2.from_angle(touch)*r)
	var strip := PackedVector2Array([knee+Vector2(7,0),knee+Vector2(4,0)])
	for i in range(1,6): strip.append(knee.lerp(knee+Vector2(4,0),pow(1-i/6.0,2))+down*4*pow(i/6.0,2))
	strip.append(knee+down*4)
	for i in 13: strip.append(Vector2.from_angle(lerpf(touch,deg_to_rad(-58),i/12.0))*r)
	var one := PackedVector2Array()
	var two := PackedVector2Array()
	for i in strip.size():
		var along := strip[maxi(i-1,0)].direction_to(strip[mini(i+1,strip.size()-1)])
		one.append(strip[i]+along.orthogonal()*FOOT_GAUGE*.5)
		two.append(strip[i]-along.orthogonal()*FOOT_GAUGE*.5)
	two.reverse()
	one.append_array(two)
	tabs.append(F.piece(K.extrude(one,LEG_WIDTH),Vector3(c.x,c.y,leg_z)))
	# Pressed gusset in the middle of the bend.
	tabs.append(F.turn([[0,-3.2],[1.5,-2.6],[2.5,-.8],[2.5,.8],[1.5,2.6],[0,3.2]],Vector3(c.x+knee.x-.8,c.y+knee.y+1.2,leg_z),Basis(Vector3.BACK,-PI*.25),12))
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


## White two-line stencil, on the side of the tube that faces up to the engine when it is
## fitted (refs/30-charge-pipes/02 and 06). Reads from the front foot to the rear one.
static func _mark() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius := Hoses.TUBE_R+.18
	for row in [["05290252AE",48,6.0,3.6],["ASSY",18,4.4,-3.4]]:
		for p in K.arc_text(row[0],row[1],row[2],row[3]).get_faces():
			var a:float = deg_to_rad(107)+p.z/K.MM/radius
			var z:float = p.x/K.MM-8
			st.add_vertex(Vector3(Hoses.RUN_X+cos(a)*radius,Hoses.run_y(z)+sin(a)*radius,z)*K.MM)
	return K._finish(st)


static func build() -> Dictionary:
	var straps := []
	var inserts := []
	var tabs := []
	var nuts := []
	for side in [-1,1]:
		_strap(side,straps,inserts)
		_foot(side,tabs,nuts)
	return {
		"PSRoutingClamps":[K.merge(straps),Color("#5f5d57"),.61],
		"PSClampInserts":[K.merge(inserts),Color("#29292b"),.08],
		"HotPipeMark":[_mark(),Color("#b9b8b1"),.08],
		"HotPipeTabs":[K.merge(tabs),Color("#313335"),.48],
		"HotPipeNuts":[K.merge(nuts),Color("#93928b"),.72],
	}
