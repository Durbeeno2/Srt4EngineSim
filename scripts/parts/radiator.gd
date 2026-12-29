## 2004 PL/SRT-4, cooling and EDV radiator plate, Mopar 5103022AB.
## CA Auto Parts OEM-RA-2794 photos 1, 5–8, Modern Performance 2758 views.
## Orient by the threaded fan bosses above the core, pockets and drain below.
## Replacement core and hose sizes, photo-fitted tank details. The upper neck, its
## block and the two mounting pins are solved from four engine bay photos (5 mm). The
## neck leans toward the passenger side, as the hose on it shows in all four.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const C = preload("res://scripts/parts/ac_cores.gd")
const CENTER := Vector3(0,115,-454)
const SIZE := Vector3(638,351,25.4)
const INLET := Vector3(163.7,325.9,-386.9)
const OUTLET := Vector3(-92,-84,-376)
const INLET_DIR := Vector3(-.3165,.2894,.9034)
const INLET_LENGTH := 58.0
const OUTLET_DIR := Vector3.BACK
const INLET_R := 15.875
const OUTLET_R := 17.4625
const FAN_BOLTS := [Vector3(-190,307,-401),Vector3(-55,307,-401),Vector3(86,307,-401)]
const FAN_SLOTS := [Vector3(-210,-73,-410),Vector3(165,-73,-410)]
const DRAIN := Vector3(-287,-77,-431)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK


static func build() -> Dictionary:
	var tubes := []
	var fins := C._matrix(tubes,CENTER,C.UPRIGHT,Vector3(SIZE.y,SIZE.x,SIZE.z),65,1.7)
	var tanks := [[],[]]
	var anchors := []
	var clips := []
	for upper in [true,false]:
		var s := 1. if upper else -1.
		var p := CENTER+Y*(178.4*s)
		tubes.append(F.plate(654,47,5,5.7,p,F.FLAT))
		# Crimp fingers along each face of the header. Share the pattern
		# between the opposing edges, including the folds over the gasket.
		var finger := K.box(Vector3(6.8,5.6,1.25))
		for face:float in [-1.,1.]:
			for j in 64:
				var x := (j-31.5)*10.
				if _notched(x,upper,face): continue
				tubes.append(F.piece(finger,p+Vector3(x,5.55*s,22.55*face)))
		_header(tanks[0 if upper else 1],p,upper)
		_neck(tanks[0 if upper else 1],INLET if upper else OUTLET,INLET_R if upper else OUTLET_R)
		tubes.append(F.plate(351,31,1.8,2.8,CENTER+X*(320.4*s),Basis(Y,Z,X)))
		_ends(tanks,anchors,clips,s)
	for at:Vector3 in FAN_BOLTS: _boss(anchors,clips,at)
	for at:Vector3 in FAN_SLOTS: _clip(anchors,at)
	return {
		"Radiator":[K.merge(tubes),Color("#acb0b2"),.72,Vector3.ZERO],
		"RadiatorFins":[fins,Color("#686d70"),.58,Vector3.ZERO],
		"RadiatorTanks":[K.merge(tanks[0]),Color("#252629"),.09,Vector3.ZERO],
		"RadiatorTankLower":[K.merge(tanks[1]),Color("#252629"),.09,Vector3.ZERO],
		"RadiatorMounts":[K.merge(anchors),Color("#27282c"),.08,Vector3.ZERO],
		"RadiatorClips":[K.merge(clips),Color("#8c8a85"),.65,Vector3.ZERO],
		"RadiatorDrain":[_drain(),Color("#15181b"),.19,Vector3.ZERO],
	}


## Omit rolled tabs where a molded seat interrupts the edge of the header.
static func _notched(x:float, upper:bool, face:float) -> bool:
	if face<0: return upper and absf(x)>295
	var p := INLET if upper else OUTLET
	if absf(x-p.x)<24: return true
	if not upper and absf(x-DRAIN.x)<13: return true
	for point:Vector3 in (FAN_BOLTS if upper else FAN_SLOTS):
		if absf(x-point.x)<22: return true
	return false


## The lower tank is shallow outside the downward bulge around the outlet.
static func _header(items:Array, p:Vector3, upper:bool) -> void:
	var s := 1. if upper else -1.
	var profile := [[-323,21],[-321,29],[-316,34],[-310,36],[-201,36],
		[-187,39],[278,39],[317,38],[322,33],[324,21]]
	if not upper:
		profile = [[-323,10],[-320,15],[-312,17],[-138,17],[-129,20],
			[-117,34],[-109,39],[-75,39],[-66,35],[-53,21],[-47,18],[318,18],[323,13]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for row in profile:
		var ring := PackedVector3Array()
		var h:float = row[1]
		var x:float = row[0]
		for v in K.rounded_rect(h,42,minf(h*0.43,14.),6):
			ring.append(Vector3(x,s*h*.5+v.x,v.y))
		if not prev.is_empty(): BlockHead._strip(st,prev,ring)
		if row==profile[0] or row==profile[-1]:
			var cap := Vector3(x,s*h*.5,0)
			var sign_x := -1 if row==profile[0] else 1
			for j in ring.size():
				st.add_vertex(cap*K.MM)
				st.add_vertex(ring[(j+sign_x)%ring.size()]*K.MM)
				st.add_vertex(ring[j]*K.MM)
		prev=ring
	var pos := p+Y*(s*2.97)
	var mouth := INLET if upper else OUTLET
	var bore := (INLET_R if upper else OUTLET_R)-2.4
	var cuts := [[mouth-pos,INLET_DIR if upper else Z,bore,-66 if upper else -76,-32 if upper else -40]]
	if not upper: cuts.append([DRAIN-pos,Z,4.35,-17,1])
	var mesh := F.port_shell(K._finish(st),cuts)
	items.append(F.piece(mesh,pos))
	# Narrow plastic bead under the folded aluminum lip.
	items.append(F.plate(645,43.5,4,2.2,pos+Y*(s*1.1),F.FLAT))
	if upper:
		for at:Vector3 in FAN_BOLTS:
			items.append(F.plate(22,16.6,3,12,at-Z*36.1))
	else:
		for at:Vector3 in FAN_SLOTS:
			items.append(F.plate(35,10,2,20,at-Y*4.8-Z*18.65))
			for side:float in [-1.,1.]:
				var web := PackedVector2Array([Vector2(-8.65,-5),Vector2(-25,-6),Vector2(-8.65,-19)])
				items.append(F.piece(K.extrude(web,2.25),at+X*(side*13),C.ALONG_X))
		items.append(F.turn([[4.5,-12],[7.8,-12],[7.8,-.12],[4.5,-.12],[4.5,-12]],DRAIN,F.aim(Z),28))


static func _neck(parts:Array, p:Vector3, r:float) -> void:
	var bore := r-2.4
	var root := -INLET_LENGTH if p==INLET else -68.0
	parts.append(F.turn([[bore,root],[r,root],[r,-55],[r+.85,-53],[r+.85,-48],[r,-47],[r,-8.5],[r+1.1,-7.2],
		[r+1.1,-5.3],[r,-4],[r,-1],[r-.65,0],[bore+.5,0],[bore,-.5],[bore,root]],
		p,F.aim(INLET_DIR if p==INLET else Z),48))
	if p==INLET:
		# Moulded block under the neck, in front of it on top of the tank.
		parts.append(F.plate(49,26,4,24,Vector3(168.6,316.7,-447.1),F.FLAT))
		return
	# Leave the straight hose lands free out to the indexing boss. Two
	# molded triangular webs support the thin neck where it meets the tank.
	var side := 1. if p==INLET else -1.
	parts.append(F.plate(6,12,2,2.8,p+Y*((r+.9)*side)-Z*38,F.FLAT))
	for handed:float in [-1.,1.]:
		var web := PackedVector2Array([Vector2((r-.4)*handed,-58),Vector2((r-.4)*handed,-37),
			Vector2((r+1.6)*handed,-37),Vector2((r+10)*handed,-55),Vector2((r+10)*handed,-58)])
		parts.append(F.piece(K.extrude(web,2.2),p,F.FLAT))


static func _ends(tanks:Array, items:Array, clips:Array, s:float) -> void:
	for upper in [true,false]:
		var y := 332.0 if upper else -80.0
		var foot := Vector3(s*255,y,CENTER.z)
		var rot := Basis.IDENTITY if upper else Basis(X,PI)
		var reach := 23 if upper else 31
		tanks[0 if upper else 1].append(F.turn([[0,-2],[11,-2],[11,6],[9,7],[5.5,7],[5.2,reach-1],
			[4,reach],[0,reach]],foot,rot,20))
	var top := Vector3(312*s,313,-481.8)
	var plate := BlockHead._drilled(K.rounded_rect(23,27,3),[K.circle(3.5)],5)
	items.append(F.piece(plate,top+Z*2.5))
	clips.append(F.turn([[3.2,0],[6,0],[6,1.35],[3.2,1.35],[3.2,0]],top+Z*5.1,F.aim(Z),6))
	for x:float in [-9.,9.]:
		tanks[0].append(F.plate(3.6,20,1,16,top+X*x+Z*13.1))


static func _boss(items:Array, clips:Array, at:Vector3) -> void:
	var seat := BlockHead._drilled(K.rounded_rect(22,17,2),[K.circle(4.2)],30)
	items.append(F.piece(seat,at-Z*15))
	clips.append(F.turn([[3.45,-17],[4,-17],[4,-.1],[3.45,-.1],[3.45,-17]],at,F.aim(Z),20))


static func _clip(items:Array, at:Vector3) -> void:
	var lip := K.frame_plate(K.rounded_rect(36,17,2),K.rounded_rect(28,9,1),23)
	items.append(F.piece(lip,at-Y*11.5,F.FLAT))
	items.append(F.plate(36,17,2,2.5,at-Y*24.75,F.FLAT))


static func _drain() -> ArrayMesh:
	var parts := [F.turn([[0,-9],[4,-9],[4,0],[7.65,0],[7.65,11],[6.25,12],
		[6.25,15],[7.5,16],[7.5,18],[5,19],[0,19]],DRAIN,F.aim(Z),24)]
	# Recess below the valve is left open for the drain hose.
	parts.append(F.turn([[2.75,5],[5,5],[5,16],[4.15,18],[4.15,21],[2.75,21],[2.75,5]],
		DRAIN+Z*6,Basis(X,PI),20))
	parts.append(F.plate(23,3.7,1.5,6,DRAIN+Z*21))
	return K.merge(parts)
