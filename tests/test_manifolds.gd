extends SceneTree
## Check the actual runtime meshes in unmirrored builder coordinates (mm).
const Fuel = InductionParts.Fuel
const T = preload("res://scripts/parts/turbo.gd")
var mm := Transform3D(Basis().scaled(Vector3.ONE * 1000), Vector3.ZERO)
var failures := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		print("FAIL ", message)
		failures += 1


func _surface(mesh: ArrayMesh) -> TriangleMesh:
	var tree := TriangleMesh.new()
	tree.create_from_faces(mm * mesh.get_faces())
	return tree


func _rail() -> void:
	var intake := _surface(InductionParts.intake_manifold())
	var rail := _surface(Fuel.rail())
	var screws := _surface(Fuel.rail_screws())
	for c in 4:
		var tip := Fuel.tip(c)
		_check(intake.intersect_segment(tip, tip + Fuel.AXIS * 31).is_empty(), "injector %d" % c)
	for side in [-1, 1]:
		var p := Fuel.rail_seat(side)
		var start := p - Fuel.EAR_FRAME.z * 6
		var end := p + Fuel.EAR_FRAME.z * 16
		var offset := Fuel.EAR_FRAME.y * 6
		for surface in [intake, rail]:
			_check(surface.intersect_segment(start, end).is_empty(), "rail bore %d" % side)
			_check(not surface.intersect_segment(start + offset, end + offset).is_empty(), "rail land %d" % side)
		_check(not screws.intersect_segment(p - Vector3.RIGHT*5, p + Vector3.RIGHT*5).is_empty(), "rail screw %d" % side)
		_check(_land_clear(rail,p-Fuel.EAR_FRAME.z*Fuel.STRAP_GAUGE,-Fuel.EAR_FRAME.z,7.5),
				"rail washer clears strap fold %d" % side)
		# Follow the inboard cheek from the drilled ear to the toe. A flat strap misses the lower rays.
		for pt in [Vector2(122,309),Vector2(135,311),Vector2(152,311),Vector2(169,302),
				Vector2(185,291),Vector2(195,285),Vector2(204,279)]:
			var a := Vector3(side*104, pt.y, -pt.x)
			var b := Vector3(side*112, pt.y, -pt.x)
			_check(not intake.intersect_segment(a, b).is_empty(), "rail wall %d at %s" % [side,pt])


func _clear(tree: TriangleMesh, faces: PackedVector3Array) -> bool:
	for i in range(0, faces.size(), 3):
		for k in 3:
			if not tree.intersect_segment(faces[i+k], faces[i+(k+1)%3]).is_empty():
				return false
	return true


func _land_clear(surface:TriangleMesh, seat:Vector3, normal:Vector3, radius:float) -> bool:
	var frame := InductionParts._basis_along(normal)
	# Sample inside the washer and again at the hex. Avoid coplanar rays.
	for h in [.45,1.0,2.0,4.0]:
		var start:Vector3 = seat+normal*h
		for k in 32:
			var offset := frame*Vector3(cos(TAU*k/32),sin(TAU*k/32),0)*radius
			if not surface.intersect_segment(start,start+offset).is_empty(): return false
	return true


func _hardware() -> void:
	# Installed axes from the drilled lands, independent of threaded meshes.
	var head := _surface(BlockHead.head())
	for intake in [true,false]:
		var hardware := _surface(InductionParts.intake_manifold_bolts() if intake else T.exhaust_joint_hardware())
		var casting := _surface(InductionParts.intake_manifold() if intake else T.exhaust_manifold())
		var normal := Vector3.FORWARD if intake else Vector3.BACK
		var y := InductionParts.PORT_Y if intake else T.PORT_Y
		var z := InductionParts.HEAD_FACE_Z if intake else T.FLANGE_Z
		var pattern := BlockHead.mount_pattern(intake)
		_check(pattern.size()==(5 if intake else 10),"mount count")
		for pt:Vector2 in pattern:
			var base := Vector3(pt.x,pt.y+y,z)
			var end := base+normal*(18 if intake else 17)
			var contact := hardware.intersect_segment(end+normal,end-normal)
			_check(contact.get("position",Vector3.ZERO).distance_to(end)<.05,"hex height %s" % pt)
			_check(casting.intersect_segment(base,end).is_empty(),"casting bore %s" % pt)
			_check(_land_clear(casting,end-normal*6,normal,8.4 if intake else 8.6),"flange clearance %s" % pt)
			_check(not hardware.intersect_segment(base-Vector3.RIGHT*5,base+Vector3.RIGHT*5).is_empty(),"engaged %s" % pt)
			if intake: continue
			for i in 24:
				# The upper taps continue through the gallery footing and
				# the lower through the cast wall. No transverse shelf.
				var start := base+Vector3.RIGHT.rotated(normal,i*TAU/24)*4
				_check(head.intersect_segment(start+normal,start-normal*19.1).is_empty(),"M8 major clears tap "+str(pt))
				_check(not head.intersect_segment(start-normal*19.1,start-normal*26).is_empty(),"blind exhaust tap "+str(pt))
			var seat := base+normal*11
			var release:Vector3=preload("res://scripts/parts/air_separation.gd").PULL[&"ExhaustJointHardware"]*1000
			_check(release.z>19 and release.z<30,"shank clears head but stays guided")
			_check(_land_clear(casting,seat+release,normal,8.6),"runner clears withdrawn hex "+str(pt))
	var elbow := _surface(T.outlet_housing())
	var pipe := _surface(T.downpipe())
	var joints:=T.outlet_parts()
	_check(joints.size()==13 and T.OUTLET_KEYS.size()==12,"two four-position joints and gasket")
	for key:String in T.OUTLET_KEYS:
		var fasteners:=_surface(joints[key])
		var pin:=T.outlet_tips(key)
		_check(pin.size()==1,"one pin per elbow fastener")
		var tip:Vector3=pin[0]
		var spec:=T.outlet_hit(tip,key)
		_check(not spec.is_empty(),"elbow fastener callout "+key)
		var upper:bool=key.begins_with("ElbowBolt")
		if upper:
			_check("M8 × 1.25 × 20 mm" in spec.detail,"stock turbine outlet thread")
		elif key=="OutletBolt":
			_check("M8 × 1.25 × 40 mm" in spec.detail,"6100307 converter screw")
		else:
			_check("M8 × 1.25" in spec.detail,"converter nut pitch "+key)
		var frame:=T._outlet_frame(upper)
		var axis:=frame.basis.z
		var contact:=fasteners.intersect_segment(tip+axis,tip-axis)
		_check(contact.get("position",Vector3.ZERO).distance_to(tip)<.05,"tip "+key)
		var hole:=T._bolt_pattern(upper)[T._outlet_station(key)]
		var base:=frame*Vector3(hole.x,hole.y,0)
		var start:=base+axis*18
		var end:=base-axis*17
		_check(elbow.intersect_segment(start,end).is_empty(),"elbow bore "+key)
		if not upper:
			_check(pipe.intersect_segment(start,end).is_empty(),"converter bore "+key)
		if key=="OutletFlag":
			_check(_land_clear(elbow,base-axis*10,-axis,8.4),"flag nut clears elbow")
		if key=="OutletBolt":
			var tail:=base+axis*(T.PIPE_SEAT-40)
			var shank:=fasteners.intersect_segment(tail-axis,tail+axis)
			_check(shank.get("position",Vector3.ZERO).distance_to(tail)<.05,"converter bolt length")
		if key=="OutletFlag" or key.begins_with("OutletNut"):
			for j in 16:
				var offset:=frame.basis.x.rotated(axis,TAU*j/16)*4
				_check(fasteners.intersect_segment(start+offset+axis*8,end+offset-axis*8).is_empty(),"nut bore "+key)
		_check(T.outlet_offset(key,0).is_zero_approx() and not T.outlet_offset(key,1).is_zero_approx(),"outlet release "+key)
	_check(T.outlet_hit(T.DP_FLANGE+Vector3.RIGHT*30,"OutletGasket").is_empty(),"gasket is not a fastener")
	for upstream in [true,false]:
		var housing:TriangleMesh=elbow if upstream else pipe
		var axis:=T.oxygen_axis(upstream)
		var seat:=T.oxygen_seat(upstream)
		var radius:=InductionParts._basis_along(axis).x*9.
		for j in 24:
			var p:=seat+radius.rotated(axis,j*TAU/24)
			_check(housing.intersect_segment(p+axis,p-axis*26).is_empty(),"M18 oxygen probe through bung and pipe")
		_check(not housing.intersect_segment(seat-axis*26,seat-axis*105).is_empty(),"opposite pipe wall intact")
	for step in 101:
		var t:=step*.01
		var gasket:=T.outlet_offset("OutletGasket",t).dot(T.DP_NORMAL)
		var studs:=T.outlet_offset("OutletStudA",t).dot(T.DP_NORMAL)
		var pipe_z:=T.outlet_offset("Downpipe",t).dot(T.DP_NORMAL)
		var nuts:=T.outlet_offset("OutletNutA",t).dot(T.DP_NORMAL)
		_check(studs<=gasket+.00001 and gasket<=pipe_z+.00001 and pipe_z<=nuts+.00001,"converter separation order")
		for key in T.OUTLET_KEYS.slice(0,4):
			var delta:=T.outlet_offset(key,t)
			if t<=.166:
				_check(delta.cross(T.TURBINE_OUTLET_AXIS).length()<.00001,"straight pull on elbow "+key)
			else:
				_check(delta.dot(T.TURBINE_OUTLET_AXIS)>.02,"threads clear before spreading "+key)
	var cover := _surface(T.surge_valve())
	var bolts := _surface(T.surge_valve_bolts())
	for p in T._surge_bolt_centres():
		var base := T.SURGE_SEAT+InductionParts._basis_along(T.SURGE_NORMAL)*Vector3(p.x,p.y,0)
		_check(cover.intersect_segment(base-T.SURGE_NORMAL,base+T.SURGE_NORMAL*3).is_empty(),"surge bore")
		_check(_land_clear(cover,base+T.SURGE_NORMAL*2.8,T.SURGE_NORMAL,6.1),"dome clears surge head")
		_check(not bolts.intersect_segment(base-Vector3.RIGHT*4,base+Vector3.RIGHT*4).is_empty(),"surge stem")
	var lines:=T.plumbing()
	for s in [-1,1]:
		var key:="TurboSupply" if s<0 else "TurboReturn"
		var banjo:=_surface(lines[key+"Banjo"])
		var tube:=_surface(lines["TurboWaterSupply" if s<0 else "TurboWaterReturn"])
		var eye:=T.CENTER+Vector3(0,s*13,T.EYE_OFFSET)
		_check(banjo.intersect_segment(eye-Vector3.RIGHT*7,eye+Vector3.RIGHT*7).is_empty(),"radial water drilling")
		_check(banjo.intersect_segment(eye,eye+Vector3.FORWARD*20).is_empty(),"axial water drilling")
		_check(not banjo.intersect_segment(eye,eye+Vector3.BACK*14).is_empty(),"banjo head closes bore")
		_check(tube.intersect_segment(eye,eye+Vector3.UP*24*s).is_empty(),"pipe opens into drilled eye")
		for sign_z in [-1,1]:
			var rings:=_surface(lines[key+("InnerSeal" if sign_z<0 else "OuterSeal")])
			_check(rings.intersect_segment(eye-Vector3.BACK*10,eye+Vector3.BACK*10).is_empty(),"clear washer bore")
			var start:=eye+Vector3.RIGHT*8
			_check(not rings.intersect_segment(start,start+Vector3.BACK*8*sign_z).is_empty(),"washer each side")
	for side in [-1,1]:
		var drain:=_surface(lines["TurboDrainBoltA" if side<0 else "TurboDrainBoltB"])
		var end := T.DRAIN_LIP+Vector3(0,11,side*18.96)
		var hit := drain.intersect_segment(end+Vector3.UP,end+Vector3.DOWN)
		_check(hit.get("position",Vector3.ZERO).distance_to(end)<.05,"M6 x 16 oil return")
		for key in ["TurboDrainTube","TurboDrainGasket"]:
			var opening:=_surface(lines[key])
			_check(opening.intersect_segment(end,end-Vector3.UP*17).is_empty(),"drain flange drilled on 37.92 centres")


func _intake_support() -> void:
	const S = preload("res://scripts/parts/manifold_supports.gd")
	const Starter = preload("res://scripts/parts/starter.gd")
	var starter := Starter.build()
	var lower := _surface(starter.StarterHousing)
	var upper := _surface(InductionParts.intake_manifold())
	var stay := S.intake_stay()
	var link := _surface(stay)
	var under := S.LOWER+Vector3.LEFT*S.STRAP
	_check(is_equal_approx(under.x,Starter.FACE-Starter.seat_depth(Starter.MOUNTS[1])),
		"stay thickness included under the shared starter screw")
	var tips := [under+Vector3.LEFT*8.6,S.INTAKE_TIP]
	var anchors := [lower,upper]
	var bolts := [_surface(starter.StarterBolts),_surface(S.intake_screw())]
	for i in 2:
		var p: Vector3 = [S.LOWER,S.UPPER][i]
		var tip: Vector3 = tips[i]
		var cap: Dictionary = bolts[i].intersect_segment(tip+Vector3.LEFT,tip+Vector3.RIGHT)
		_check(cap.get("position",Vector3.ZERO).distance_to(tip)<.05,"support screw seating %s" % i)
		_check(link.intersect_segment(p+Vector3.LEFT*4,p+Vector3.RIGHT).is_empty(),"pierced eye %s" % i)
		_check(anchors[i].intersect_segment(p+Vector3.LEFT,p+Vector3.RIGHT*16).is_empty(),
			"support engagement bore %s" % i)
		for side in [-1,1]:
			var rim:Vector3 = p+Vector3.BACK*side*7
			var contact: Dictionary = anchors[i].intersect_segment(rim+Vector3.LEFT,rim+Vector3.RIGHT)
			_check(contact.get("position",Vector3.ZERO).distance_to(rim)<.05,"eye backing %s" % i)
			var seat: Dictionary = link.intersect_segment(rim+Vector3.LEFT*4,rim)
			_check(seat.get("position",Vector3.ZERO).distance_to(rim+Vector3.LEFT*S.STRAP)<.05,
				"eye thickness %s" % i)
	var free := Transform3D(Basis(),Vector3.LEFT*.05)*mm*stay.get_faces()
	_check(_clear(lower,free) and _clear(upper,free),"starter shoulder and plenum clear the link")
	var hardware := _surface(InductionParts.throttle_fittings().steel)
	var frame := Transform3D(InductionParts._basis_along(InductionParts.TB_DIR),InductionParts.TB_FACE)
	for pos:Vector2 in InductionParts.TB_BOLTS:
		var p := frame*Vector3(pos.x,pos.y,InductionParts.TB_BOLT_SEAT)
		for h in [6.7,-90.0]:
			var end:Vector3 = p+frame.basis.z*h
			var axis := frame.basis.z*signf(h)
			var face := hardware.intersect_segment(end+axis*.5,end-axis*.5)
			_check(face.get("position",Vector3.ZERO).distance_to(end)<.1,"6501690 reach %s" % pos)


func _hot_supports() -> void:
	const S = preload("res://scripts/parts/manifold_supports.gd")
	var hot := S.hot()
	_check(hot.size()==10,"two stays, four shanks and four detachable nuts")
	var cast := _surface(T.exhaust_manifold())
	var elbow := _surface(T.outlet_housing())
	var block := _surface(BlockHead.block())
	var brace := _surface(hot.TurboSupport)
	var strap := _surface(hot.ElbowSupport)
	var rows := [
		["TurboSupportUpper",S.TURBO,Vector3.RIGHT,cast,brace,0.0,11.0],
		["TurboSupportLower",S.TURBO_FOOT,Vector3.BACK,block,brace,S.TURBO_SHOULDER,13.0],
		["ElbowSupportUpper",S.ELBOW,Vector3.LEFT,elbow,strap,S.SHOULDER,14.0],
		["ElbowSupportLower",S.ELBOW_FOOT,Vector3.BACK,block,strap,S.ELBOW_SHOULDER,25.0]]
	for row in rows:
		var key:String = row[0]
		var p:Vector3 = row[1]
		var axis:Vector3 = row[2]
		var tip := S.hot_tip(key)
		var hardware := _surface(hot[key])
		var point := hardware.intersect_segment(tip+axis,tip-axis)
		_check(point.get("position",Vector3.ZERO).distance_to(tip)<.1,"support target "+key)
		var name_nut:=key+"Nut"
		var nut:=_surface(hot[name_nut])
		var direction:Vector3=-axis if key=="TurboSupportUpper" else axis
		var nut_tip:=S.hot_tip(name_nut)
		var face:=nut.intersect_segment(nut_tip+direction,nut_tip-direction)
		_check(face.get("position",Vector3.ZERO).distance_to(nut_tip)<.1,"annular nut target "+key)
		var radius:=4.0 if key=="ElbowSupportUpper" else 5.0
		for i in 24:
			var ray:=p+Vector3.UP.rotated(axis,TAU*i/24)*radius
			_check(nut.intersect_segment(ray-axis*50,ray+axis*50).is_empty(),"full diameter under nut "+key)
		for i in 101:
			var t:=.01*i
			var datum:Vector3=EngineModel.EXPLODE[&"exhaust"]*t
			var fastener:=S.pose(key,t,datum)
			var loose:=S.pose(name_nut,t,datum)
			var draw:=loose.origin-fastener.origin
			var clearance:=draw.dot(direction)
			if clearance<.055 or i==100:
				_check(draw.slide(direction).length()<.00001,"coaxial withdrawal "+key)
			_check(clearance>-.00001 and (i<100 or clearance>.024),"nut releases ahead of stud "+key)
			if i==0: _check(fastener==Transform3D.IDENTITY and loose==Transform3D.IDENTITY,"support seats "+key)
		var land:Vector3 = p+axis*row[5]
		var origin:Vector3 = p-axis*row[6]
		_check(row[3].intersect_segment(p+axis,origin).is_empty(),"clear anchor "+key)
		_check(row[4].intersect_segment(land-axis,land+axis*7).is_empty(),"clear eye "+key)
		# Require physical metal on both sides of the shank. Allow a
		# fraction of a mm for the decimated casting at the block.
		for sign_y in [-1,1]:
			var rim:Vector3 = p+Vector3.UP*sign_y*8
			var pad:Dictionary = row[3].intersect_segment(rim+axis,rim-axis)
			_check(pad.get("position",Vector3.ZERO).distance_to(rim)<.3,"block or lug pad "+key)
			rim+=axis*row[5]
			var eye:Dictionary = row[4].intersect_segment(rim-axis,rim+axis)
			_check(eye.get("position",Vector3.ZERO).distance_to(rim)<.11,"pierced metal "+key)
	# Full shank diameter, including the two holes previously blocked
	# within the hot casting behind the precision flange.
	var frame := T._outlet_frame(true)
	for pos in T._bolt_pattern(true):
		var center := frame*Vector3(pos.x,pos.y,0)
		for i in 12:
			var p := center+frame.basis.x.rotated(frame.basis.z,TAU*i/12)*4
			_check(cast.intersect_segment(p+frame.basis.z,p-frame.basis.z*10).is_empty(),
				"elbow thread clearance at %s" % pos)
	for key in ["TurboSupport","ElbowSupport"]:
		var faces:PackedVector3Array = mm*hot[key].get_faces()
		_check(_clear(cast,faces) and _clear(elbow,faces) and _clear(block,faces),
			"fitted stay clearance "+key)
		for hose in T.plumbing().values():
			_check(_clear(_surface(hose),faces),"plumbing clearance "+key)


func _air_mounts() -> void:
	const Air = preload("res://scripts/parts/air_cleaner.gd")
	var box := Air.build()
	var fittings := _surface(box.AirboxHardware)
	var screws := _surface(box.AirboxScrews)
	for tip in Air.mount_tips():
		_check(not Air.mount_hit(tip).is_empty(),"air cleaner mount identified")
		var hit := fittings.intersect_segment(tip+Vector3.UP,tip+Vector3.DOWN)
		_check(hit.get("position",Vector3.ZERO).distance_to(tip)<.05,"air cleaner seating")
	for point in Air.SCREWS:
		var seat := Air.C+Vector3(point.x,40,point.y)
		_check(not screws.intersect_segment(seat-Vector3.RIGHT*4,seat+Vector3.RIGHT*4).is_empty(),
				"lid screw reaches lower boss")
	var core := _surface(InductionParts.intercooler())
	var studs := _surface(InductionParts.intercooler_studs())
	var nuts := _surface(InductionParts.intercooler_nuts())
	var heads := InductionParts.intercooler_nut_tips()
	var tips := InductionParts.intercooler_stud_tips()
	_check(tips.size()==4 and heads.size()==4,"four coned nut and stud sets")
	for i in tips.size():
		var hit := studs.intersect_segment(tips[i]+Vector3.FORWARD,tips[i]+Vector3.BACK)
		_check(hit.get("position",Vector3.ZERO).distance_to(tips[i])<.05,"intercooler stud tip")
		hit=nuts.intersect_segment(heads[i]+Vector3.FORWARD,heads[i]+Vector3.BACK)
		_check(hit.get("position",Vector3.ZERO).distance_to(heads[i])<.05,"intercooler nut tip")
		_check(core.intersect_segment(tips[i],tips[i]+Vector3.BACK*18).is_empty(),"stud through slot")
		_check(nuts.intersect_segment(tips[i],tips[i]+Vector3.BACK*18).is_empty(),"nut through bore")
		var edge := heads[i]+Vector3.UP*6
		_check(not core.intersect_segment(edge,edge+Vector3.BACK*14).is_empty(),"washer on slot land")


func _cooler_lines() -> void:
	const Cooler = preload("res://scripts/parts/oil_cooler_lines.gd")
	var parts:=Cooler.build()
	_check(parts.size()==10,"cooler pipes, three hoses, three sets of clamps and two supply fittings")
	var block:=_surface(BlockHead.block())
	for key in parts:
		_check(Cooler.offset(key,0).is_zero_approx() and not Cooler.offset(key,1).is_zero_approx(),
			"cooler line travel "+key)
		if key!="OilCoolerUnion":
			_check(_clear(block,mm*parts[key].get_faces()),"cooler line clear of block "+key)
	for key in Cooler.KEYS:
		var mesh:=_surface(parts[key])
		var tip:Vector3=Cooler.tips(key)[0]
		var hit:=mesh.intersect_segment(tip+Vector3.UP,tip+Vector3.DOWN)
		_check(hit.get("position",Vector3.ZERO).distance_to(tip)<.06,"cooler fitting target "+key)
	for feed in [true,false]:
		var path:=Cooler.supply_flow() if feed else Cooler.return_flow()
		var neck:=Cooler._cooler_tip(feed)
		_check(path[0].is_equal_approx(Cooler.PORT if feed else neck),"cooler flow inlet")
		_check(path[-1].is_equal_approx(neck if feed else Cooler.Heater.OIL_ROOT),"cooler flow outlet")
		var prefix:="OilCoolerSupply" if feed else "OilCoolerReturn"
		var hose:=_surface(parts[prefix+"Hose"])
		var pipe:=_surface(parts[prefix])
		var bands:=_surface(parts[prefix+"Clamps"])
		for i in range(1,path.size()):
			for part in [pipe,hose,bands]:
				_check(part.intersect_segment(path[i-1],path[i]).is_empty(),"cooler passage "+prefix)
		var join:=Cooler.SUPPLY if feed else Cooler.RETURN
		for end in [neck-Vector3.RIGHT*15,join+Vector3.UP*15]:
			var edge:Vector3=end+Vector3.BACK*19
			_check(not hose.intersect_segment(end,edge).is_empty() and
					not bands.intersect_segment(end,edge).is_empty(),"clamped cooler overlap "+prefix)
	var jump:=_surface(parts.OilCoolerJumper)
	var route:=Cooler.return_flow()
	for i in range(1,route.size()):
		_check(jump.intersect_segment(route[i-1],route[i]).is_empty(),"jumper bore")


func _exhaust() -> void:
	var casting := _surface(T.exhaust_manifold())
	# Aligned bare casting reference sections, x and z followed by lower/upper y.
	# These envelopes catch a missing branch. They are not production tolerances.
	for section in [Vector4(105,140,263,304),Vector4(105,160,265,319),Vector4(105,180,269,328),
			Vector4(105,200,271,336),Vector4(135,140,260,303),Vector4(135,160,267,312),Vector4(135,180,279,319)]:
		var low := casting.intersect_ray(Vector3(section.x,225,section.y), Vector3.UP)
		var high := casting.intersect_ray(Vector3(section.x,420,section.y), Vector3.DOWN)
		_check(absf(low.get("position",Vector3.ZERO).y-section.z) < 9 and
				absf(high.get("position",Vector3.ZERO).y-section.w) < 9, "feed section %s %s %s" % [section,low,high])
	_check(casting.intersect_segment(Vector3(54,420,234), Vector3(54,225,234)).is_empty(), "arch gap")
	var paths := T.primary_paths()
	_check(paths.size() == 4, "four runner paths")
	paths.append(T.turbine_discharge_path())
	for path in paths:
		for i in range(1,path.size()):
			_check(casting.intersect_segment(path[i-1],path[i]).is_empty(), "blocked flow at %s" % path[i])
	var rod := T.wastegate_rod().get_faces()
	var lever := T.wastegate_lever().get_faces()
	var flapper := T.wastegate_flapper().get_faces()
	for i in 101:
		var step := float(i)/100
		var pivot := mm * Transform3D(T.gate_basis(step), T.WG_SHAFT * .001)
		_check(_clear(casting, mm * T.rod_pose(step) * rod), "rod contact %d%%" % i)
		_check(_clear(casting, pivot * lever), "lever contact %d%%" % i)
		if i > 0: # At zero opening the valve must touch the seat.
			_check(_clear(casting, pivot * flapper), "flapper contact %d%%" % i)


func _initialize() -> void:
	_rail()
	_hardware()
	_intake_support()
	_hot_supports()
	_air_mounts()
	_cooler_lines()
	_exhaust()
	print("ALL MANIFOLD TESTS PASSED" if failures == 0 else "%d MANIFOLD FAILURES" % failures)
	quit(0 if failures == 0 else 1)
