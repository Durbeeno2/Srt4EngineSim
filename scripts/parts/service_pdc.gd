## 2004 PL/SRT-4 2.4 turbo, US manual with ABS. PDC 4793903AD,
## 4793904AC / 5174502AA upper lid and 4794076AB bottom cover.
## Powertrain Diagnostics 365–367 depicts the housing looking down.
## The sheet's right is +Z and down is +X, locating the cutout beside
## the air cleaner and the B+ stud inboard at the rear. Pitch, overall
## scale and height are photo fits, not Chrysler dimensioned drawings.
## See installed refs/00-engine-bay/01,05,08 and PL power distribution
## description and service for the two retaining screws and index pin.
## The moulded cover legends and the underside circuit key are separate.
## See PDC_AUDIT.md for the lid photos and component data sheets.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Separation = preload("res://scripts/parts/air_separation.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
## PL owner's manual pp. 133,160 and installed refs/00-engine-bay/05,09.
## Ten lid corners are solved in three bay photos, within 3 mm. The lid is a
## shallow cap: its lip sits 22 mm below the top, the case carries the wall.
## The battery cable reaches the rear left corner just under that lip.
const BASE := Vector3(754,283.5,-114.5)
const FEED := BASE + Vector3(-61,84,41)
## The tray is deepest at the front, where the harness leaves (P05084501AC). In the car the
## air box stands right in front of it, so the collar points down. That turn is an estimate.
const OUTLET := BASE + Vector3(-4,2.0,-48)
const PULL := Vector3(.81,.29,.04)
const LIFT := PULL + Vector3.UP*.116
const FEED_TRAVEL := Vector3(-.18,.87,.16)
const AMPS := [0,0,0,40,40,30,30,0,40,30,40,0,0,20,20,15,0,0,15,0,0,20,10,15]
const COLORS := {10:"#c3352d",15:"#52a6d4",20:"#ebbf32",30:"#e6869b",40:"#278453"}
const LID_Y := 108.25
const LIP := 86.25
const STEP := 3.85
const WALL := 2.5
const RELEASE_X := -1.75
const FRONT_HOOK_X := 54.5
const MOUNT_Y := 41.
const MOUNT_Z := [-22.,46.]
const TITLE := "FUSE & RELAY CENTER"
const RELEASE := ["PUSH TAB","TO OPEN"]
const DOT_X := -68.2
const TYPE_X := -64.75
const LINK := FEED+Vector3.RIGHT*17.45
const CAUTION_Z := 2.3
const WARNING_Z := [-4.8,-14.3,-20.0,-29.6]
const WARNING := [
	["DISCONNECT BATTERY BEFORE SERVICING",133.5],
	["USE SPECIFIED FUSES & RELAYS ONLY",117.5],
	["OR VEHICLE DAMAGE COULD RESULT",114.5],
	["ALWAYS PROPERLY RE-INSTALL COVER",119.5],
]

# PL/SRT-4 8W-97-3, 24-11. The cover comes off before the B+ lead
# unseats. Keep its ring concentric with the stud until clear, then
# move the housing outboard. These are display paths, in metres.
static func release_shift(id:StringName,t:float) -> Vector3:
	var lead := (FEED_TRAVEL-PULL)*t+Separation.wiring_offset(&"BatteryFeeds",t)
	var delta := Vector3.ZERO
	delta.x=(lead.x+.040*smoothstep(.0085,.017,t))*(1.0-smoothstep(.04,.085,t))
	delta.y=(lead.y-.017*smoothstep(.003,.0085,t))*(1.0-smoothstep(.018,.03,t))
	delta.z=lead.z*(1.0-smoothstep(.018,.03,t))
	if id==&"PowerDistributionCenterLid":
		delta.y+=.045*smoothstep(0,.0025,t)*(1.0-t)
		# The long B+ lead follows the battery upward before swinging
		# inboard. Keep the skirt clear of the eye throughout that move.
		delta.y+=.046*smoothstep(.02,.06,t)*(1.0-smoothstep(.16,.52,t))
		# Roll past the hold-down's outboard corner once clear of the stud.
		delta.x+=.006*smoothstep(.0025,.005,t)*(1.0-smoothstep(.009,.016,t))
	elif id in [&"PowerDistributionCenterFeedNut",&"PowerDistributionCenterLinkNut"]:
		delta.y+=.026*smoothstep(.001,.003,t)*(1.0-t)
	elif id==&"PowerDistributionCenterMounts":
		delta.y+=.032*smoothstep(.005,.026,t)
	elif id==&"PowerDistributionCenterRelays":
		delta.y+=.058*smoothstep(.05,.55,t)
	elif id in [&"PowerDistributionCenterContacts",&"PowerDistributionCenterAmps"] or id.begins_with("PowerDistributionCenterFuse"):
		delta.y+=.040*smoothstep(.05,.48,t)
	return delta

static func _add(parent:Node3D,id:String,parts:Array,tint:Color,pull:=PULL,metal:=.02,rough:=.52) -> void:
	var mi := MeshInstance3D.new()
	mi.name="PowerDistributionCenter"+id
	mi.mesh=K.merge(parts)
	mi.material_override=EngineMaterial.make(tint,metal,rough,true,.06)
	mi.set_meta("opaque_mat",mi.material_override)
	mi.set_meta("explode",pull)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# Project the service drawing onto the horizontal mounting plane.
# Matching arc samples keep the concave corner in each lip concentric.
static func _outline(inset:float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for a in [[79,61,0],[-79,61,1],[-79,-61,2],[16,-61,3],[26,-44,1],[79,-34,3]]:
		var concave:bool = a[0]==26
		var r := 5+inset if concave else 5-inset
		for k in 6:
			var angle:float = (a[2]+(1-k*.2 if concave else k*.2))*PI*.5
			p.append(Vector2(a[0],a[1])+Vector2.from_angle(angle)*r)
	return p

static func _rim(start:float,end:float,low:float,high:float) -> Array:
	return F.piece(K.frame_plate(_outline(start),_outline(end),high-low),BASE+Y*(high+low)*.5,F.FLAT)

# The case wall is open behind the feed stud, so the battery eye lifts out.
static func _wall(start:float,end:float,low:float,high:float) -> Array:
	var ring := PackedVector2Array()
	for side in 2:
		var line := _outline(end if side else start)
		var run := PackedVector2Array([Vector2(FEED.x-BASE.x-8,line[5].y)])
		for i in line.size(): run.append(line[(i+6)%line.size()])
		run.append(Vector2(FEED.x-BASE.x+8,line[5].y))
		if side: run.reverse()
		ring.append_array(run)
	return F.piece(K.extrude(ring,high-low),BASE+Y*(high+low)*.5,F.FLAT)

static func _sheet(inset:float,y:float,h:float) -> Array:
	return F.piece(K.extrude(_outline(inset),h),BASE+Y*y,F.FLAT)

# P05084501AC side view. The lower tray deepens toward the wiring
# outlet. Keep its rim level, with a sloping floor of uniform thickness.
static func _floor(z:float) -> float:
	return .135*(z+66.)

static func _tray() -> Array:
	var outer:=_outline(2.)
	var inner:=_outline(4.)
	var a:=PackedVector3Array()
	var b:=PackedVector3Array()
	var c:=PackedVector3Array()
	var d:=PackedVector3Array()
	for i in outer.size():
		a.append(Vector3(outer[i].x,38.,outer[i].y))
		b.append(Vector3(outer[i].x,_floor(outer[i].y),outer[i].y))
		c.append(Vector3(inner[i].x,_floor(inner[i].y)+2.5,inner[i].y))
		d.append(Vector3(inner[i].x,38.,inner[i].y))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	BlockHead._strip(st,a,b)
	BlockHead._strip(st,c,d)
	BlockHead._strip(st,d,a)
	for i in Geometry2D.triangulate_polygon(outer): st.add_vertex(b[i]*K.MM)
	var floor_ids:=Geometry2D.triangulate_polygon(inner)
	floor_ids.reverse()
	for i in floor_ids: st.add_vertex(c[i]*K.MM)
	var shell:=F.port_shell(K._finish(st),[[Vector3(-4,3,-48),Y,8.5,-5,5]])
	return F.piece(shell,BASE)


static func _body(parent:Node3D) -> void:
	var lower := [_tray(),_rim(.5,3,35,38)]
	var body := [_rim(1,3.5,38,75),_sheet(3,62.6,1.3),_wall(1,3.5,75,LIP-.5),_wall(1.75,3.5,LIP-.5,LIP+4)]
	var metal := []
	# Entry of the integral headlamp/dash harness.
	lower.append(F.turn([[8.6,.05],[11,.05],[11,2],[10,3],[10,10],[8.6,10],[8.6,.05]],OUTLET,Basis(X,PI)))
	for x in [-73,-46,-20,14,36,65]:
		for side in [-1,1]:
			var z:float = side*(39 if x>20 and side<0 else 66)
			var pos := BASE+Vector3(x,0,z)
			var bottom:=maxf(6.5,_floor(z)+1.5)
			lower.append(F.plate(3,5,.6,35-bottom,pos+Y*(35.+bottom)*.5,F.FLAT))
			body.append(F.plate(3,6,.8,23,pos+Y*50,F.FLAT))
	for x in [-83,83]:
		for z in ([-5,20] if x>0 else [-24,13,50]):
			var p := BASE+Vector3(x,0,z)
			lower.append(F.plate(7,12,1.5,9,p+Y*32,F.FLAT))
			body.append(F.plate(8,6,1,13,p+Y*44.6,F.FLAT))
	# Front keeper in the notch and the rear release post are on the
	# socket carrier. They stay with the electrical connections on lift.
	var front := BASE+Vector3(FRONT_HOOK_X,75,-38)
	body.append(F.plate(11,11,1,9,front-Z*4,F.FLAT))
	body.append(F.plate(10,3,.8,14,front-Z*5+Y*2.8,F.FLAT))
	# Flat rib below the front catch, plain to see in all three bay photos.
	body.append(F.plate(12.5,3,.8,34,front+Vector3(-4,-22,-3),F.FLAT))
	var back := BASE+Vector3(RELEASE_X,54,64)
	body.append(F.plate(11,9,1,10,back+Z*4,F.FLAT))
	body.append(F.plate(10,2.8,.75,22,back+Z*7+Y*9,F.FLAT))
	# Both mounts on the vehicle-left side. The body panels are outside the model.
	var screws:=[]
	for z in MOUNT_Z:
		var seat := BASE+Vector3(94,MOUNT_Y,z)
		body.append(F.plate(8,17,2,5,seat-X*10,F.FLAT))
		body.append(F.turn([[4,-6],[10,-6],[10,3],[4,3],[4,-6]],seat))
		for side in [-1,1]:
			body.append(F.plate(10,2,.6,14,seat-X*11+Z*side*7+Y*6,F.FLAT))
		screws.append(F.turn([[0,-17],[3,-16],[3,3],[8,3],[8,4.6],[0,4.6]],seat))
		screws.append(F.turn([[0,4.6],[5.5,4.6],[5.5,9],[0,9]],seat,Basis(),6))
	lower.append(F.turn([[0,-17],[2,-17],[4,-13],[4,3],[0,3]],BASE+Vector3(73,_floor(25),25)))
	# B+ seats at the exact coupling plane shared with the battery eyelet.
	body.append(F.plate(37,25,2,19.4,FEED-Y*11.3+X*7.4,F.FLAT))
	metal.append(F.plate(36,21,1.7,1.6,FEED-Y*.8+X*7.4,F.FLAT))
	metal.append(F.turn([[0,-2],[3.95,-2],[3.95,12],[3.4,12.6],[0,12.6]],FEED))
	var clamp_parts := [F.turn([[4.25,2],[9,2],[9,3.6],[4.25,3.6],[4.25,2]],FEED),
		F.turn([[4.9,3.6],[7.5,3.6],[7.5,10],[4.9,10],[4.9,3.6]],FEED,Basis(),6)]
	# Both exposed posts and the bridge are visible on the bare carrier.
	# The cable lands only on the inboard stud. The second fastener
	# clamps the bus link; no extra vehicle feed or guessed thread pitch.
	metal.append(F.turn([[0,-2],[3.65,-2],[3.65,11.7],[3.15,12.35],[0,12.35]],LINK))
	var link_nut:=[F.turn([[4.05,0],[7.6,0],[7.6,1.35],[7.15,1.65],[4.05,1.65],[4.05,0]],LINK),
		F.turn([[4.45,1.65],[7.5,1.65],[7.5,7.6],[6.9,8.15],[4.45,8.15],[4.45,1.65]],LINK,Basis(),6)]
	_add(parent,"",body,Color("#23262a"))
	_add(parent,"LowerCover",lower,Color("#1c2025"),PULL-Y*.068)
	_add(parent,"Mounts",screws,Color("#9f9c95"),PULL,.72)
	_add(parent,"Feed",metal,Color("#9f9c95"),PULL,.72)
	_add(parent,"FeedNut",clamp_parts,Color("#9f9c95"),PULL+Y*.060,.72)
	_add(parent,"LinkNut",link_nut,Color("#9f9c95"),PULL+Y*.060,.72)

## Round the top edges in the actual six-corner outline. The raised rear
## shelf blends through both side walls. The underside follows the same
## profile so the label has a continuous backing and the edge is hollow.
static func _rise(z:float) -> float:
	return STEP*smoothstep(6.0,18.0,z)

static func _roll(inset:float, y:float, step:float) -> PackedVector3Array:
	var points := PackedVector3Array()
	var outline := _outline(inset)
	for i in outline.size():
		var q := outline[i]
		points.append(Vector3(q.x,y+step*_rise(q.y),q.y))
		var end := outline[(i+1)%outline.size()]
		if minf(q.y,end.y)>6 or maxf(q.y,end.y)<18: continue
		for j in 9:
			var z := (6.0+1.5*j) if q.y<end.y else (18.0-1.5*j)
			points.append(Vector3(q.x,y+step*_rise(z),z))
	return points

static func _roof() -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Trim the shell exactly where the vertical skirt ends. The two broad
	# planes stop at the tangent lines on each side of the shallow step.
	for inside in [false,true]:
		var edge := 1.5 if inside else -1.0
		var radius := 3.6-edge
		var height := LID_Y-(WALL if inside else 0.0)
		var side := _roll(edge,101.0,0)
		for j in 7:
			var a := PI*j/12.0
			var ring := _roll(3.6-radius*cos(a),height-radius*(1.0-sin(a)),1)
			if inside: BlockHead._strip(st,side,ring)
			else: BlockHead._strip(st,ring,side)
			side=ring
		var left := PackedVector3Array()
		var right := PackedVector3Array()
		for p in side:
			if p.z>=6 and p.z<=18:
				if p.x<0: left.append(p)
				else: right.append(p)
		left.reverse()
		if inside: BlockHead._strip(st,right,left,false)
		else: BlockHead._strip(st,left,right,false)
		for rear in [false,true]:
			var outline := PackedVector2Array()
			for p in side:
				if (rear and p.z>=18) or (not rear and p.z<=6):
					outline.append(Vector2(p.x,p.z))
			var triangles := Geometry2D.triangulate_polygon(outline)
			if inside: triangles.reverse()
			for index in triangles:
				var p := outline[index]
				st.add_vertex(Vector3(p.x,height+_rise(p.y),p.y)*K.MM)
	return F.piece(K._finish(st),BASE)

## Glyphs run toward +X in the build frame. The underside is turned
## around the long axis, no second X mirror. Keep flat faces flat.
# Batch text into one TextMesh per face. Its rows have a large leading so
# their contours can be separated even with overhanging slash/ampersand.
# This avoids a GPU mesh readback per cell in the live desktop builder.
static func _legends(rows:Array, underside:=false) -> Array:
	var raised:bool=rows[0].size()>4
	var text := TextMesh.new()
	text.font=ThemeDB.fallback_font
	text.font_size=22
	text.curve_step=1.9 if raised else 3.0
	text.line_spacing=74
	text.depth=.04 if raised else 0
	var words := PackedStringArray()
	var boxes:Array[AABB]=[]
	for row in rows:
		words.append(row[0])
		boxes.append(AABB())
	text.text="\n".join(words)
	var box := text.get_aabb()
	var faces := text.get_faces()
	var pitch := box.size.y/maxi(1,rows.size()-1)
	var ids := PackedInt32Array()
	var seen := PackedByteArray()
	seen.resize(rows.size())
	for pt in faces:
		var id := roundi((box.end.y-pt.y)/pitch)
		ids.append(id)
		boxes[id]=boxes[id].expand(pt) if seen[id] else AABB(pt,Vector3.ZERO)
		seen[id]=1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(0,faces.size(),3):
		if raised and maxf(faces[i].z,maxf(faces[i+1].z,faces[i+2].z))<box.get_center().z: continue
		var id := ids[i]
		var row:Array=rows[id]
		var bounds := boxes[id]
		var at:Vector3=row[3]
		for j in 3:
			var pt := faces[i+j]
			var x:float = (pt.x-bounds.get_center().x)*row[1]/bounds.size.x
			var z:float = (pt.y-bounds.get_center().y)*row[2]/bounds.size.y
			var y:float = (pt.z-box.position.z)*row[4]/box.size.z if raised else 0.0
			st.add_vertex((at+Vector3(x,y,-z if underside else z))*K.MM)
	return F.piece(K._finish(st),BASE)

## 2003–05 stepped cover (P05084501AC unit and the 2005 loose case).
## The smaller arrow is an outline, not filled in. Center the release text
## on its latch and keep the second line of the middle bullet indented.
static func _embossing() -> Array:
	var rear := LID_Y+STEP
	var rows := [
		[TITLE,148,6.75,Vector3(0,rear,26.5),.42],
		[RELEASE[0],25.8,3.45,Vector3(RELEASE_X,rear,47.0),.32],
		[RELEASE[1],23.2,3.45,Vector3(RELEASE_X,rear,42.0),.32],
		["CAUTION",41,4.45,Vector3(0,LID_Y,CAUTION_Z),.35],
	]
	var outer:=PackedVector2Array([Vector2(-5,0),Vector2(5,0),Vector2(0,7.35)])
	var inner:=PackedVector2Array([Vector2(-3.5,.81),Vector2(3.5,.81),Vector2(0,5.92)])
	var result:=[F.piece(K.frame_plate(outer,inner,.34),BASE+Vector3(RELEASE_X,rear+.17,51),F.FLAT)]
	for i in WARNING.size():
		var width:float=WARNING[i][1]
		var level:float=WARNING_Z[i]
		rows.append([WARNING[i][0],width,3.86,Vector3(TYPE_X+width*.5,LID_Y,level),.33])
		if i!=2:
			result.append(F.turn([[0,0],[1.23,0],[1.23,.24],[1.10,.33],[0,.33]],
				BASE+Vector3(DOT_X,LID_Y,level),Basis(),18))
	result.append(_legends(rows))
	return result

# PL/SRT-4 24-11 Fig. 8, 7-29 Fig. 23 (shared case), turbo layout
# from Powertrain Diagnostics p.365. Index the key using the live
# devices, including provisions for the other PL powertrains.
const KEY := ["","","SPARE","HEADLAMP","IGN RUN","ABS","RAD FAN","SPARE","ABS","STARTER",
	"EBL","SPARE","SPARE","INT/LMP","P/OUT","HZ/FLSH","MTV","EATX","HORN","SPARE","FOG","FP/ASD","A/C","STP LMP"]
const RELAY_KEY := ["RAD FAN LOW","RAD FAN HIGH","FAN CONTROL","START","A/C CL","ASD","HORN","EATX","","MTV","FUEL PUMP"]

static func _map_cell(lines:SurfaceTool,ink:Array,p:Vector3,w:float,h:float,rows:Array) -> void:
	var outer:=PackedVector3Array()
	var inner:=PackedVector3Array()
	for v in K.rounded_rect(w,h,1.25,3): outer.append(p+Vector3(v.x,0,v.y))
	for v in K.rounded_rect(w-.62,h-.62,.94,3): inner.append(p+Vector3(v.x,0,v.y))
	BlockHead._strip(lines,outer,inner)
	for i in rows.size():
		var line:String=rows[i]
		if line=="": continue
		var height := 2.45 if rows.size()==1 else 2.0
		var width := minf(w-1.75,height*.86*line.length())
		ink.append([line,width,height,p+Z*(i-(rows.size()-1)*.5)*3.75])

static func _cover_map() -> Array:
	var ink := []
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := LID_Y-WALL-.15
	for n in range(2,24):
		var x := fuse_position(n).x-BASE.x
		var p := Vector3(x,low,-8 if n%2 else -25)
		_map_cell(lines,ink,p,7.85 if n>=12 else 12.2,16.65,[str(n),KEY[n],"%dA"%AMPS[n] if AMPS[n] else ""])
	_map_cell(lines,ink,Vector3(-55,low,-16.5),37,33.65,["BATTERY","TERMINAL"])
	for x in [-41.,39.5]: _map_cell(lines,ink,Vector3(x,low,3.1),69.,5.2,[])
	for i in RELAYS.size():
		var r:Array=RELAYS[i]
		var p := Vector3(r[0],low+STEP,49 if i<3 else 29)
		_map_cell(lines,ink,p,r[2]+.95,16.8,[RELAY_KEY[i]])
	return [_legends(ink,true),F.piece(K._finish(lines),BASE)]

# Store the shell, its moulded lettering and the light underside
# print as one draw call. PDC open removes all three together.
static func _colored(parts:Array,tint:Color) -> Array:
	var a := K.merge(parts).surface_get_arrays(0)
	var colors := PackedColorArray()
	colors.resize(a[Mesh.ARRAY_VERTEX].size())
	colors.fill(tint.srgb_to_linear())
	a[Mesh.ARRAY_COLOR]=colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return F.piece(mesh)

static func _lid(parent:Node3D) -> void:
	var top := [_rim(-1,1.5,LIP,101),_rim(-2.2,-.5,LIP,LIP+3),_roof()]
	# Relieve the rear lip for the attached battery conductor.
	for i in 2:
		var center_y := (LIP+101)*.5 if i==0 else LIP+1.5
		top[i][0]=F.port_shell(top[i][0],[[Vector3(-61,66,BASE.y+center_y-FEED.y),Y,8,-5,5]])
	# Moulded arch over the feed. Leave the lower end open for lifting
	# the cover off a connected cable rather than closing a full circle.
	var arch := PackedVector2Array()
	for i in 25: arch.append(Vector2.from_angle(i*PI/24)*9.7)
	for i in range(24,-1,-1): arch.append(Vector2.from_angle(i*PI/24)*7.9)
	top.append(F.piece(K.extrude(arch,3.7),FEED+Z*25.4))
	# Rear release under its triangle. The forward catch bridges the
	# air-cleaner step, directly over the smaller slot on the base.
	var release := BASE+Vector3(RELEASE_X,70,67)
	for side in [-1,1]:
		top.append(F.plate(2,11,.6,22,release+X*side*8+Y*4+Z*4,F.FLAT))
	top.append(F.plate(14,3,.8,25,release+Y*7+Z*8,F.FLAT))
	top.append(F.plate(20,11,1.3,3,release+Y*20+Z*8,F.FLAT))
	for i in 3:
		top.append(F.plate(16,.9,.34,.9,release+Y*21.9+Z*(5+i*3),F.FLAT))
	var latch := BASE+Vector3(FRONT_HOOK_X,71,-40)
	for side in [-1,1]:
		top.append(F.plate(2.5,8,.9,34,latch+X*side*8+Y*17-Z*3,F.FLAT))
	top.append(F.plate(18.5,8,1.3,6,latch+Y*33-Z*3,F.FLAT))
	top.append(F.plate(16,5,1,4,latch-Z*5,F.FLAT))
	var lid := [_colored(top,Color("#252930")),_colored(_embossing(),Color("#121417")),
		_colored(_cover_map(),Color("#e2e1d9"))]
	_add(parent,"Lid",lid,Color.WHITE,LIFT,.015,.68)

# Separate keyed wells, blade contacts and colored fuse inserts. Leave
# transmission, manifold tuning and export-only circuits empty on this trim.
const RELAYS := [[-64,-46,22,true],[-30,-46,28,true],[3,-46,22,true],
			[-69,-18,14,true],[-50,-18,14,true],[-31,-18,14,true],[-12,-18,14,true],
			[6,-18,14,false],[27,-18,14,false],[50,-18,14,false],[71,-18,14,true]]
const RELAY_NAMES := ["Radiator fan low","Radiator fan high","Radiator fan control",
	"Starter","A/C clutch","Automatic shutdown","Horn","Transmission control",
	"Unused","Manifold tuning","Fuel pump"]
const CIRCUITS := ["","","Spare","Headlamps","Ignition run","ABS","Radiator fan","Spare","ABS",
	"Starter","Rear defogger","Spare","Spare","Interior lamps","Power outlet","Hazard flashers",
	"Manifold tuning","Automatic transmission","Horn","Spare","Export fog lamps","Fuel pump / ASD","A/C","Stop lamps"]

static func fuse_position(number:int) -> Vector3:
	# A 12 mm JCASE cap cannot fit the 11.3 mm pitch inferred from
	# the simplified PL diagnostic symbols. Retain the bank center.
	var x:float = 33+(int(number/2)-6)*8.1 if number>=12 else -28.2+(int(number/2)-1)*12.4
	return BASE+Vector3(x,63.25,28 if number%2 else 48)

## The printed diagram faces down. Re-index from each printed cell back
## to the actual socket so unpopulated options are identified as such.
static func identify_lid(point:Vector3) -> Array:
	var local:=point-BASE
	for n in range(2,24):
		var at:=fuse_position(n)
		if absf(point.x-at.x)<=(4.0 if n>=12 else 6.2) and absf(local.z-(-8. if n%2 else -25.))<=8.45:
			return identify(at)
	if absf(local.x+55)<18.5 and absf(local.z+16.5)<16.85:
		return ["Battery terminal","Two posts on the B+ bridge. The inboard post takes the battery lead."]
	for i in RELAYS.size():
		var r:Array=RELAYS[i]
		if absf(local.x-r[0])<=(r[2]+1.)*.5 and absf(local.z-(49. if i<3 else 29.))<=8.45:
			return identify(BASE+Vector3(r[0],0,r[1]))
	return ["PDC lid map","Tap a numbered fuse or a relay on the circuit map."]


static func fuse_at(point:Vector3) -> int:
	for n in range(2,24):
		var d := point-fuse_position(n)
		# Include the cavity number just outside its bank.
		var along := d.z if n%2==0 else -d.z
		if absf(d.x) <= (4.0 if n>=12 else 6.2) and along<=12.7 and along>=(-7.1 if n>=12 else -8.6): return n
	return -1


static func relay_position(i:int) -> Vector3:
	return BASE+Vector3(RELAYS[i][0],62,RELAYS[i][1])


static func relay_at(point:Vector3) -> int:
	var p := point-BASE
	for i in RELAYS.size():
		if absf(p.x-RELAYS[i][0]) <= RELAYS[i][2]*.5 and absf(p.z-RELAYS[i][1]) <= 12: return i
	return -1


# Identify a socket from the original mesh coordinates even when the PDC
# has been translated into an inspection slot.
static func identify(point:Vector3) -> Array:
	var n := fuse_at(point)
	if n>0:
		var state := "%d A" % AMPS[n] if AMPS[n] else "Unpopulated"
		return ["Fuse %d · %s" % [n,state],CIRCUITS[n]]
	var i := relay_at(point)
	if i>=0: return [RELAY_NAMES[i]+(" relay" if RELAYS[i][3] else " socket"),"Installed" if RELAYS[i][3] else "Unpopulated on this configuration"]
	return ["Fuse and relay carrier","2004 turbo · manual transmission · ABS"]

## PL 8W-97-2 distinguishes ten cartridge and twelve MINI positions.
## Mopar 4868007AA/4868008AA and ATM10/15/20. Envelope dimensions
## from Littelfuse JCASE 495 and MINI 297 page 2 (see PDC_AUDIT.md).
const CARTRIDGE_H := 27.0
const BLADE_H := 7.5+8.8

static func _devices(parent:Node3D) -> void:
	var sockets := []
	var relays := []
	var contacts := []
	var numbers := []
	var inserts := {}
	var socket_ids := []
	var relay_ink := []
	var blades:=[]
	for amp in COLORS: inserts[amp]=[]
	for number in range(2,24):
		var small := number>=12
		var p := fuse_position(number)
		var w := 7.7 if small else 12.2
		var d := 14.0 if small else 16.6
		var well_h := 7.5 if small else 18.7
		var hole := K.rounded_rect(4.25,11.4,.5,3) if small else K.rounded_rect(10.35,12.55,.65,3)
		var bed := K.frame_plate(K.rounded_rect(w,d,1.15,3),hole,well_h)
		sockets.append(F.piece(bed,p+Y*well_h*.5,F.FLAT))
		var shelf := p+Z*(-10.9 if number%2 else 10.9)
		sockets.append(F.plate(w,4.6,.5,well_h,shelf+Y*well_h*.5,F.FLAT))
		socket_ids.append([str(number),3.55 if number>=10 else 1.75,2.35,shelf-BASE+Y*(well_h+.11)])
		var amp:int = AMPS[number]
		if amp==0: continue # no invented terminals in spare cavities
		if small:
			# Two flat blades below the case. The two small exposed
			# pads sit at opposite ends of the top, beside the rating.
			for side in [-1,1]:
				var foot:Vector3 = p+Z*side*3.75
				contacts.append(F.plate(.8,2.8,.13,7.5,foot+Y*3.75,F.FLAT))
				contacts.append(F.plate(1.05,1.3,.18,.18,foot+Y*(BLADE_H+.09),F.FLAT))
			inserts[amp].append(F.plate(3.8,10.9,.44,8.8,p+Y*11.9,F.FLAT))
			numbers.append([str(amp),3.1,2.4,p-BASE+Y*(BLADE_H+.11)])
		else:
			# Stepped cartridge with the full overhanging cap. Show
			# the inset top window as an opaque recess in the same mesh.
			var base := F.plate(10,12.1,.8,24.4,p+Y*12.2,F.FLAT)
			var rim := K.frame_plate(K.rounded_rect(12,14.1,.85,3),K.rounded_rect(9.7,11.8,.6,3),2.6)
			var lip := F.piece(rim,p+Y*25.7,F.FLAT)
			var pane := F.plate(9.7,11.8,.6,2.3,p+Y*25.55,F.FLAT)
			inserts[amp].append(_colored([base,lip],Color.WHITE))
			inserts[amp].append(_colored([pane],Color(.76,.76,.76)))
			numbers.append([str(amp),6.4,3.8,p-BASE+Y*(CARTRIDGE_H-.19)])
	# PL 365 shows two long blank positions clear of both banks.
	for x in [-41,39.5]:
		var field := BASE+Vector3(x,63.25,5.5)
		var frame := K.frame_plate(K.rounded_rect(69,15,1.1,3),K.rounded_rect(66.2,12.2,.7,3),3.3)
		sockets.append(F.piece(frame,field+Y*1.65,F.FLAT))
		# Unpopulated terminal rows remain keyed below the relay bank.
		# No blades or circuit assignments inferred from these mouldings.
		for k in 10:
			var pos:=field+X*(k-4.5)*6.45
			for z in [-3.,3.]:
				var wall:=K.frame_plate(K.rounded_rect(5.96,5.8,.5,2),K.rounded_rect(2.9,3.9,.25,2),3.3)
				sockets.append(F.piece(wall,pos+Z*z+Y*1.65,F.FLAT))
	# Full ISO fan positions at the front. Starter, A/C, ASD, horn and
	# fuel pump occupy the second bank. Unused cavities stay socketed.
	for row in RELAYS:
		var p := BASE+Vector3(row[0],63.25,row[1])
		var w:float = row[2]
		var d := 24 if w>15 else 20
		if row[3]:
			relays.append(F.plate(w+.6,d+.6,1.5,2,p+Y*5,F.FLAT))
			relays.append(F.plate(w,d,1.4,19.5,p+Y*15.75,F.FLAT))
			relays.append(F.plate(w-.6,d-.6,1.2,.5,p+Y*25.75,F.FLAT))
			# Blades remain on the case when released from the carrier.
			# Only the four functional contacts of the NO mini are shown.
			var span:=4. if w<15 else 6.
			var holes:=[]
			for blade in [Vector2(-span,0),Vector2(span,0),Vector2(0,-span-1),Vector2(0,span+1)]:
				var inside:=Vector3(blade.x,0,blade.y)
				var across:bool=blade.x==0
				var sx:=4.1 if across else .72
				var sz:=.72 if across else 4.1
				blades.append(F.plate(sx,sz,.12,3.95,p+inside+Y*2.025,F.FLAT))
				var cut:=K.rounded_rect(sx+.36,sz+.36,.20,2)
				for j in cut.size(): cut[j]+=blade
				holes.append(cut)
			var base:=BlockHead._drilled(K.rounded_rect(w+1,d+1,1.2,3),holes,4.)
			sockets.append(F.piece(base,p+Y*2.,F.FLAT))
			# Original mini package and type. No invented batch codes.
			if w<15:
				relay_ink.append(["05269988AA",11.2,1.65,p-BASE+Y*26.12+Z*2])
				relay_ink.append(["21911C",7.2,1.65,p-BASE+Y*26.12-Z*1.25])
		else:
			sockets.append(F.plate(w+1,d+1,1.2,4,p+Y*2,F.FLAT))
			# Five-position miniature relay provisions. No contacts on
			# this trim for EATX, the unused socket or the 2.0 R/T MTV.
			for slot in [Vector2(-4,0),Vector2(4,0),Vector2(0,6),Vector2(0,0),Vector2(0,-6)]:
				var frame := K.frame_plate(K.rounded_rect(2.5,5.7,.55,2),K.rounded_rect(1.2,4.4,.22,2),1.75)
				sockets.append(F.piece(frame,p+Y*4.875+Vector3(slot.x,0,slot.y),F.FLAT))
	_add(parent,"Sockets",[_colored(sockets,Color("#191d23")),_colored([_legends(socket_ids)],Color("#bbbcb7"))],Color.WHITE)
	_add(parent,"Relays",[_colored(relays,Color("#27292a")),_colored(blades,Color("#b2a888")),_colored([_legends(relay_ink)],Color("#aead9e"))],Color.WHITE)
	_add(parent,"Contacts",contacts,Color("#a8a49b"),PULL,.61)
	_add(parent,"Amps",[_legends(numbers)],Color("#fcf8e5"))
	for amp in COLORS:
		_add(parent,"Fuse"+str(amp),inserts[amp],Color(COLORS[amp]))

static func build(parent:Node3D) -> void:
	_body(parent)
	_devices(parent)
	_lid(parent)
