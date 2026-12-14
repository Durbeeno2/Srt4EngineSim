## PL 2004 VIN S, group 24 discharge/liquid line service and EDV plumbing diagram.
## Mopar 5103023AA condenser, late 5139813AA evaporator (from 13 Nov 2003).
## Active dimensions rounded from OSC 4969 and GPD 4711733.
## Headers, folds and tabs are visual fits to Neon replacement cores including
## EV939613PFC. Body coordinates and port spacing are assembly estimates in mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const COND_IN := Vector3(-372,27,-469)
const COND_OUT := Vector3(-372,115,-469)
const COND_IN_BOLT := COND_IN + Vector3.UP*18
const COND_OUT_BOLT := COND_OUT + Vector3.DOWN*18
const EVAP_IN := Vector3(-160,217,510)
const EVAP_OUT := Vector3(-160,243,510)
const EVAP_BOLTS := [EVAP_IN+Vector3(12,13,0),EVAP_IN+Vector3(-12,13,0)]

const COND := Vector3(0,112,-505)
const EVAP := Vector3(-306,80,578)
const STACK := 232.0 # between two 1.5 mm end sheets
const PLATES := 24
const STAMP := 3.2
const UPRIGHT := Basis(Vector3.UP,Vector3.LEFT,Vector3.BACK)
const ALONG_X := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
const FRONT_PULL := Vector3.FORWARD*0.265
const REAR_PULL := Vector3.BACK*0.230


static func build() -> Dictionary:
	var condenser := []
	var evaporator := []
	var mounts := []
	var seals := []
	var front_fins := _matrix(condenser,COND,Basis.IDENTITY,Vector3(630,332,16),31,2.2)
	var rear_fins := _matrix(evaporator,EVAP,UPRIGHT,Vector3(198,STACK,60),PLATES,STAMP)
	_condenser(condenser,mounts)
	_evaporator(evaporator,seals)
	return {
		"ACCondenser":[K.merge(condenser),Color("#b0b3b3"),0.72,FRONT_PULL],
		"ACCondenserFins":[front_fins,Color("#6e7172"),0.53,FRONT_PULL],
		"ACCondenserMounts":[K.merge(mounts),Color("#a2a4a3"),0.68,FRONT_PULL],
		"ACEvaporator":[K.merge(evaporator),Color("#b8bcbe"),0.71,REAR_PULL],
		"ACEvaporatorFins":[rear_fins,Color("#777b7e"),0.55,REAR_PULL],
		"ACEvaporatorSeal":[K.merge(seals),Color("#34373a"),0.03,REAR_PULL],
	}


## Each fold shares its two indexed triangles. Avoid instancing thousands of
## individual fins and leave the air channels genuinely open from front to back.
static func _matrix(parts:Array, c:Vector3, rot:Basis, size:Vector3, count:int, wall:float) -> ArrayMesh:
	var tube := K.extrude(K.rounded_rect(size.z,wall,wall*0.45,2),size.x+6)
	var span := size.y-wall
	var step := span/(count-1)
	for i in count:
		parts.append(F.piece(tube,c+rot.y*(step*i-span*0.5),rot*ALONG_X))
	var folds := roundi(size.x/2.4)
	var n := folds*(count-1)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	vertices.resize(n*4)
	normals.resize(n*4)
	indices.resize(n*6)
	var half_depth := rot.z*(size.z*0.5-0.7)
	var rise := rot.y*(step-wall-0.04)
	var dx := rot.x*((size.x-0.2)/folds)
	var normal_a := (dx+rise).cross(rot.z).normalized()
	var normal_b := (dx-rise).cross(rot.z).normalized()
	for row in count-1:
		var start := c-rot.x*(size.x*0.5-0.1)+rot.y*(row*step-span*0.5+wall*0.5+0.02)
		for j in folds:
			var index := row*folds+j
			var p := start+dx*j
			var q := start+dx*(j+1)
			if j%2: p += rise
			else: q += rise
			var v := index*4
			vertices[v] = (p-half_depth)*K.MM
			vertices[v+1] = (p+half_depth)*K.MM
			vertices[v+2] = (q+half_depth)*K.MM
			vertices[v+3] = (q-half_depth)*K.MM
			for k in 4: normals[v+k] = normal_b if j%2 else normal_a
			var t := index*6
			indices[t] = v
			indices[t+1] = v+1
			indices[t+2] = v+2
			indices[t+3] = v
			indices[t+4] = v+2
			indices[t+5] = v+3
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var fins := ArrayMesh.new()
	fins.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return fins


static func _condenser(parts:Array, mounts:Array) -> void:
	for sign_x:float in [-1.,1.]:
		var rail := COND+Vector3.RIGHT*(325*sign_x)
		parts.append(F.turn([[0,-167],[8,-167],[8,-168],[10,-168],[10.7,-167],
			[10.7,-165],[10,-165],[10,165],[10.7,165],[10.7,167],[10,168],
			[8,168],[8,167],[0,167]],rail,Basis.IDENTITY,20))
		_brackets(mounts,rail,sign_x)
	for inlet in [true,false]:
		var face := COND_IN if inlet else COND_OUT
		var bolt := COND_IN_BOLT if inlet else COND_OUT_BOLT
		var offset := Vector2(0,bolt.y-face.y)
		var bore := 7.5 if inlet else 5.7
		var outline := Geometry2D.convex_hull(K.circle(bore+5.5)+K.circle(8,offset,16))
		outline.resize(outline.size()-1)
		var plate := BlockHead._drilled(outline,[K.circle(bore+1.4),K.circle(3.4,offset,16)],16)
		parts.append(F.piece(plate,face+Vector3.FORWARD*8))
		_seat(parts,face,Vector3.FORWARD,bore)
		var stem := face+Vector3.FORWARD*16
		var elbow := Vector3(face.x+16,face.y,COND.z)
		var path := PackedVector3Array([Vector3(-325,face.y,COND.z),elbow])
		K.append_bend(path,elbow+Vector3.LEFT*8.84,stem+Vector3.FORWARD*12.84,stem+Vector3.FORWARD*4)
		path.append(stem)
		_neck(parts,path,bore)


## Stamped upper attachment ears, slotted for adjustment, and bent lower feet.
static func _brackets(parts:Array, rail:Vector3, s:float) -> void:
	var slot := K.rounded_rect(9,15,4.4,4)
	var hanger := BlockHead._drilled(K.rounded_rect(26,34,2,3),[slot],2)
	var foot := BlockHead._drilled(K.rounded_rect(38,24,3,3),[K.circle(4.6)],2)
	var upper := rail+Vector3(-s*13,166,0)
	parts.append(F.piece(hanger,upper+Vector3(0,35,22)))
	parts.append([K.box(Vector3(26,2,31),upper+Vector3(0,17,7.5))])
	parts.append([K.box(Vector3(16,16,2),upper+Vector3(-s*5,8.1,-7))])
	parts.append([K.box(Vector3(2,48,14),rail+Vector3(s*11.1,128,0))])
	var lower := rail+Vector3(s*11.1,-115,0)
	parts.append([K.box(Vector3(2,38,22),lower)])
	parts.append([K.box(Vector3(26,38,2),lower+Vector3(s*14,0,-10))])
	parts.append([K.box(Vector3(2,117,22),lower+Vector3(s*28,-39.5,0))])
	parts.append(F.piece(foot,lower+Vector3(s*10,-99,0),F.FLAT))


## Each stamped pair forms a flared chamber in both banks of the plate stack.
static func _evaporator(parts:Array, seals:Array) -> void:
	var profile := [[12,-STACK*0.5]]
	var pitch := (STACK-STAMP)/(PLATES-1)
	for i in PLATES-1:
		var station := (STAMP-STACK)*0.5+i*pitch
		profile.append_array([[12,station+1.2],[10,station+2.3],[10,station+pitch-2.3],[12,station+pitch-1.2]])
	profile.append([12,STACK*0.5])
	var header := F.turn(profile,Vector3.ZERO,Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK),12)
	for s:float in [-1.,1.]:
		for z:float in [-15.,15.]:
			parts.append(F.piece(header[0],EVAP+Vector3(0,110.5*s,z),header[1].basis))
		var ports := [K.circle(5.7,Vector2(110.5,-15)),K.circle(8.5,Vector2(110.5,15))] if s>0 else []
		var side := BlockHead._drilled(K.rounded_rect(244,59,5),ports,1.5)
		parts.append(F.piece(side,EVAP+Vector3(116.75*s,0,0),Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)))
		seals.append(F.plate(231,57,3,4,EVAP+Vector3(0,124.6*s,0),F.FLAT))
	var center := (EVAP_IN+EVAP_OUT)*0.5
	var holes := [K.circle(7.1,Vector2(0,-13)),K.circle(9.9,Vector2(0,13))]
	for pt:Vector3 in EVAP_BOLTS:
		holes.append(K.circle(3.4,Vector2(pt.x-center.x,0),16))
	var block := BlockHead._drilled(K.rounded_rect(39,58,4),holes,16)
	parts.append(F.piece(block,center+Vector3.BACK*8))
	for inlet in [true,false]:
		var face := EVAP_IN if inlet else EVAP_OUT
		var end := EVAP+Vector3(117.5,110.5,-15 if inlet else 15)
		var p := face+Vector3.BACK*16
		var bore := 5.7 if inlet else 8.5
		_seat(parts,face,Vector3.BACK,bore)
		var path := PackedVector3Array([p,p+Vector3.BACK*2])
		K.append_bend(path,path[-1]+Vector3.BACK*(21 if inlet else 42),
			end+Vector3.RIGHT*(26 if inlet else 40),end+Vector3.RIGHT)
		path.append(end)
		_neck(parts,path,bore)


## Recessed seats continue into the corresponding tube behind the drilled block.
static func _seat(parts:Array, face:Vector3, axis:Vector3, bore:float) -> void:
	parts.append(F.turn([[bore,16],[bore,2],[bore+0.5,1.5],[bore+1.4,1.5]],face,F.aim(axis),24))


static func _neck(parts:Array, path:PackedVector3Array, bore:float) -> void:
	parts.append([K.tube(path,bore+2.,18,false)])
	parts.append([K.tube(path,bore,24,false)])
