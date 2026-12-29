extends SceneTree
## Check the actual runtime meshes in unmirrored builder coordinates (mm).
const Fuel = InductionParts.Fuel
const T = preload("res://scripts/parts/turbo.gd")
const Case = preload("res://scripts/parts/crankcase.gd")
const Head = preload("res://scripts/parts/cylinder_head.gd")
const Outlet = preload("res://scripts/parts/exhaust.gd")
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


## Points of a ring of eight that find the casting level with a screw seat.
func _land(surface:TriangleMesh, seat:Vector3, normal:Vector3, radius:float, level:=.4) -> int:
	var frame := InductionParts._basis_along(normal)
	var good := 0
	for k in 8:
		var p := seat+frame*Vector3(cos(TAU*(k+.5)/8),sin(TAU*(k+.5)/8),0)*radius
		var hit := surface.intersect_segment(p+normal*4,p-normal*4)
		if hit and absf((hit.position-seat).dot(normal))<level: good += 1
	return good


func _hardware() -> void:
	# Installed axes from the drilled lands, independent of threaded meshes.
	var head := _surface(Head.HEAD)
	var cast := _surface(T.exhaust_manifold())
	for intake in [true,false]:
		var hardware := _surface(InductionParts.intake_manifold_bolts() if intake else T.exhaust_joint_hardware())
		var casting := _surface(InductionParts.intake_manifold() if intake else T.exhaust_manifold())
		var normal := Vector3.FORWARD if intake else Vector3.BACK
		var y := InductionParts.PORT_Y if intake else T.PORT_Y
		var z := InductionParts.HEAD_FACE_Z if intake else T.FLANGE_Z
		var pattern := BlockHead.mount_pattern(intake)
		_check(pattern.size()==(5 if intake else 10),"mount count")
		var studs := 0
		for pt:Vector2 in pattern:
			var base := Vector3(pt.x,pt.y+y,z)
			var seat := Vector3(base.x,base.y,InductionParts.intake_seat(pt) if intake else T.LAND)
			# PL 9-121: six studs with nuts along the top, four screws below.
			var stud:bool = not intake and pt.y>0
			studs += int(stud)
			var end := seat+normal*((36.0-absf(seat.z-z)) if stud else 6.0)
			var contact := hardware.intersect_segment(end+normal,end-normal)
			_check(contact.get("position",Vector3.ZERO).distance_to(end)<.15,"head of the fastener %s %s" % [pt,contact.get("position","none")])
			_check(casting.intersect_segment(base-normal,end+normal*(30 if intake else 10)).is_empty(),"casting bore %s" % pt)
			# The scanned exhaust casting has round edges close to some of its spot faces.
			_check(_land(casting,seat,normal,6.8)>=(7 if intake else 5),"spot face %s, %d of 8" % [pt,_land(casting,seat,normal,6.8)])
			_check(_land_clear(casting,seat,normal,8.7),"flange clearance %s" % pt)
			_check(not hardware.intersect_segment(base-normal*6-Vector3.RIGHT*5,base-normal*6+Vector3.RIGHT*5).is_empty(),"engaged %s" % pt)
			for i in 24:
				# Eight millimetre shank in the drilled head, 13 mm deep.
				var start := base+Vector3.RIGHT.rotated(normal,i*TAU/24)*3.35
				_check(head.intersect_segment(start+normal,start-normal*13).is_empty(),"M8 tap "+str(pt))
		if not intake: _check(studs==6,"six manifold studs")
	var elbow := _surface(T.outlet_housing())
	var pipe := _surface(T.downpipe())
	var joints:=T.outlet_parts()
	_check(joints.size()==17 and T.OUTLET_KEYS.size()==16,"two four-position joints and gasket")
	for key:String in T.OUTLET_KEYS:
		var fasteners:=_surface(joints[key])
		var pin:=T.outlet_tips(key)
		_check(pin.size()==1,"one pin per elbow fastener")
		var tip:Vector3=pin[0]
		var spec:=T.outlet_hit(tip,key)
		_check(not spec.is_empty(),"elbow fastener callout "+key)
		_check("M8 × 1.25" in spec.get("detail",""),"thread "+key)
		if key=="OutletBolt": _check("× 40 mm" in spec.detail,"6100307 converter screw")
		var upper:bool=key.begins_with("Elbow")
		var frame:Transform3D=Outlet.frame(upper)
		var axis:Vector3=frame.basis.z
		var contact:=fasteners.intersect_segment(tip+axis,tip-axis)
		_check(contact.get("position",Vector3.ZERO).distance_to(tip)<.12,"tip %s %s"%[key,contact.get("position","none")])
		var base:Vector3=Outlet.seat(key)
		var start:Vector3=base+axis*14
		var end:Vector3=base-axis*14
		if upper:
			_check(elbow.intersect_segment(start,base+axis*.2).is_empty(),"elbow bore "+key)
			_check(cast.intersect_segment(base-axis*.2,base-axis*10.5).is_empty(),"turbine housing tap "+key)
		else:
			_check(elbow.intersect_segment(base-axis*.2,end).is_empty(),"elbow bore "+key)
			_check(pipe.intersect_segment(start,base+axis*.2).is_empty(),"converter bore "+key)
		if key=="OutletFlag":
			_check(_land_clear(elbow,base-axis*(Outlet.FLANGE+3.05),-axis,8.4),"flag nut clears elbow")
		if key=="OutletBolt":
			var tail:Vector3=base+axis*(Outlet.PIPE_SEAT-40)
			var shank:=fasteners.intersect_segment(tail-axis,tail+axis)
			_check(shank.get("position",Vector3.ZERO).distance_to(tail)<.05,"converter bolt length")
		if key=="OutletFlag" or "Nut" in key:
			for j in 16:
				var offset:Vector3=frame.basis.x.rotated(axis,TAU*j/16)*4
				_check(fasteners.intersect_segment(start+offset+axis*12,end+offset-axis*8).is_empty(),"nut bore "+key)
		# The studs of the upper joint stay in the turbine housing.
		_check(T.outlet_offset(key,0).is_zero_approx(),"outlet at rest "+key)
		_check(T.outlet_offset(key,1).is_zero_approx()==key.begins_with("ElbowStud"),"outlet release "+key)
	_check(T.outlet_hit(T.DP_FLANGE+Vector3.RIGHT*30,"OutletGasket").is_empty(),"gasket is not a fastener")
	for upstream in [true,false]:
		var housing:TriangleMesh=elbow if upstream else pipe
		var axis:=T.oxygen_axis(upstream)
		var seat:=T.oxygen_seat(upstream)
		# Tap drill of the M18 thread in the cast elbow, 8.6 in the converter's shell.
		var radius:=InductionParts._basis_along(axis).x*8.2
		for j in 24:
			var p:=seat+radius.rotated(axis,j*TAU/24)
			_check(housing.intersect_segment(p+axis,p-axis*26).is_empty(),"M18 oxygen probe through bung and pipe")
		_check(not housing.intersect_segment(seat-axis*26,seat-axis*125).is_empty(),"opposite pipe wall intact")
	for step in 101:
		var t:=step*.01
		var along:=func(key:String)->float: return T.outlet_offset(key,t).dot(T.DP_NORMAL.normalized())
		var gasket:float=along.call("OutletGasket")
		var studs:float=along.call("OutletStudA")
		var pipe_z:float=along.call("Downpipe")
		var nuts:float=along.call("OutletNutA")
		_check(studs<=gasket+.00001 and gasket<=pipe_z+.00001 and pipe_z<=nuts+.00001,"converter separation order")
		var up:=T.TURBINE_OUTLET_AXIS.normalized()
		for key in ["ElbowNutA","ElbowNutB","ElbowNutC","ElbowNutD"]:
			var delta:=T.outlet_offset(key,t)
			if t<=.119:
				_check(delta.cross(up).length()<.00001,"straight pull on elbow "+key)
			else:
				_check(delta.dot(up)>.0143,"threads clear before spreading "+key)
	var cover := _surface(T.surge_valve())
	var bolts := _surface(T.surge_valve_bolts())
	for p in T._surge_bolt_centres():
		var base := T.SURGE_SEAT+T.surge_frame()*Vector3(p.x,p.y,0)
		_check(cover.intersect_segment(base-T.SURGE_NORMAL,base+T.SURGE_NORMAL*3).is_empty(),"surge bore")
		_check(_land_clear(cover,base+T.SURGE_NORMAL*2.8,T.SURGE_NORMAL,6.1),"dome clears surge head")
		_check(not bolts.intersect_segment(base-Vector3.RIGHT*4,base+Vector3.RIGHT*4).is_empty(),"surge stem")
	var lines:=T.plumbing()
	var up:=T.PLUMB
	var out:=T.REARWARD
	for s in [-1,1]:
		var key:="TurboSupply" if s<0 else "TurboReturn"
		var banjo:=_surface(lines[key+"Banjo"])
		var tube:=_surface(lines["TurboWaterSupply" if s<0 else "TurboWaterReturn"])
		var eye:Vector3=T.PORTS+up*s*13+out*T.EYE_OFFSET
		_check(banjo.intersect_segment(eye-Vector3.RIGHT*7,eye+Vector3.RIGHT*7).is_empty(),"radial water drilling")
		_check(banjo.intersect_segment(eye,eye-out*20).is_empty(),"axial water drilling")
		_check(not banjo.intersect_segment(eye,eye+out*15).is_empty(),"banjo head closes bore")
		_check(tube.intersect_segment(eye,eye+up*22*s).is_empty(),"pipe opens into drilled eye")
		for sign_z in [-1,1]:
			var rings:=_surface(lines[key+("InnerSeal" if sign_z<0 else "OuterSeal")])
			_check(rings.intersect_segment(eye-out*10,eye+out*10).is_empty(),"clear washer bore")
			var start:Vector3=eye+Vector3.RIGHT*8
			_check(not rings.intersect_segment(start,start+out*8*sign_z).is_empty(),"washer each side")
	# The oil feed of the 2004 car enters from the top through a banjo screw.
	var top:=T.OIL_TOP+up*7.4
	var top_bolt:=_surface(lines.TurboTopBanjo)
	_check(top_bolt.intersect_segment(top,top-up*18).is_empty(),"oil feed drilling")
	_check(not top_bolt.intersect_segment(top,top+up*15).is_empty(),"oil feed head closes bore")
	for side in [-1,1]:
		var drain:=_surface(lines["TurboDrainBoltA" if side<0 else "TurboDrainBoltB"])
		var seat:Vector3=T.DRAIN_LIP-up*5+out*side*T.DRAIN_PITCH*.5
		var end:=seat+up*16
		var hit := drain.intersect_segment(end+up,end-up)
		_check(hit.get("position",Vector3.ZERO).distance_to(end)<.05,"M6 x 16 oil return")
		for key in ["TurboDrainTube","TurboDrainGasket"]:
			var opening:=_surface(lines[key])
			_check(opening.intersect_segment(end,end-up*17).is_empty(),"drain flange drilled on 37.92 centres")


func _intake_support() -> void:
	const S = preload("res://scripts/parts/manifold_supports.gd")
	const Starter = preload("res://scripts/parts/starter.gd")
	var upper := _surface(InductionParts.intake_manifold())
	var stay := S.intake_stay()
	var link := _surface(stay)
	# The foot is clamped under the middle starter screw, front face of its ear.
	_check(is_equal_approx(Starter.seat_depth(1)-Starter.EARS[1],S.STRAP),"stay thickness included under the shared starter screw")
	_check(S.LOWER.distance_to(Starter.stay_seat())<.001,"foot on the starter ear")
	var screw := _surface(S.intake_screw())
	var cap := screw.intersect_segment(S.INTAKE_TIP+Vector3.LEFT,S.INTAKE_TIP+Vector3.RIGHT)
	_check(cap.get("position",Vector3.ZERO).distance_to(S.INTAKE_TIP)<.05,"support screw seating")
	_check(upper.intersect_segment(S.UPPER+Vector3.LEFT,S.UPPER+Vector3.RIGHT*15).is_empty(),"support engagement bore")
	_check(_land(upper,S.UPPER,Vector3.LEFT,7.0)>=7,"lug under the throttle flange, %d of 8"%_land(upper,S.UPPER,Vector3.LEFT,7.0))
	for p:Vector3 in [S.LOWER,S.UPPER]:
		_check(link.intersect_segment(p+Vector3.LEFT*4,p+Vector3.RIGHT).is_empty(),"pierced eye")
		_check(_land(link,p+Vector3.LEFT*S.STRAP,Vector3.LEFT,7.5)==8,"eye thickness")
	var free := Transform3D(Basis(),Vector3.LEFT*.05)*mm*stay.get_faces()
	_check(_clear(upper,free),"plenum clears the link")
	var hardware := _surface(InductionParts.Throttle.hardware())
	var frame := Transform3D(InductionParts.tb_frame(),InductionParts.TB_FACE)
	for pos:Vector2 in InductionParts.TB_BOLTS:
		var p := frame*Vector3(pos.x,pos.y,InductionParts.TB_BOLT_SEAT)
		for h in [0.0,-InductionParts.TB_BOLT_LENGTH]:
			var end:Vector3 = p+frame.basis.z*h
			# Under the head beside the shank, then the end of the shank.
			var axis := frame.basis.z*(1.0 if h==0.0 else -1.0)
			if h==0.0: end += frame.basis.x*6
			var face := hardware.intersect_segment(end-axis*.6,end+axis*.6) if h==0.0 else hardware.intersect_segment(end+axis*.6,end-axis*.6)
			_check(face.get("position",Vector3.ZERO).distance_to(end)<.12,"6501690 reach %s %s" % [pos,h])


func _hot_supports() -> void:
	const S = preload("res://scripts/parts/manifold_supports.gd")
	var hot := S.hot()
	_check(hot.size()==8,"two stays, a screw, two studs and three nuts")
	var cast := _surface(T.exhaust_manifold())
	var elbow := _surface(T.outlet_housing())
	var block := _surface(Case.BLOCK)
	var brace := _surface(hot.TurboSupport)
	var strap := _surface(hot.ElbowSupport)
	for key:String in hot:
		if key in ["TurboSupport","ElbowSupport"]: continue
		var axis:Vector3={"TurboSupportUpper":Vector3.RIGHT,"TurboSupportUpperNut":Vector3.LEFT,"TurboSupportLower":Vector3.BACK,
			"TurboSupportLowerNut":Vector3.BACK,"ElbowSupportUpper":Vector3.DOWN,"ElbowSupportUpperNut":Vector3.DOWN}[key]
		var tip := S.hot_tip(key)
		var hardware := _surface(hot[key])
		var point := hardware.intersect_segment(tip+axis,tip-axis)
		_check(point.get("position",Vector3.ZERO).distance_to(tip)<.1,"support target %s %s"%[key,point.get("position","none")])
		_check(S.pose(key,0,EngineModel.EXPLODE[&"exhaust"]*0.0)==Transform3D.IDENTITY,"support seats "+key)
	# [seat, axis out of the casting, casting, stay, height of its outer face, tap depth, stay face radius]
	for row in [[S.TURBO,Vector3.RIGHT,cast,null,0.0,S.TURBO.x-S.TURBO_REAR,0.0],
			[S.TURBO_FOOT,Vector3.BACK,block,brace,S.FOOT_STAY-S.TURBO_FOOT.z,13.0,7.0],
			[S.TURBO_FOOT,Vector3.BACK,block,strap,S.FOOT_STRAP-S.TURBO_FOOT.z,13.0,8.0],
			[S.ELBOW,Vector3.DOWN,elbow,strap,S.GAUGE,14.0,8.0]]:
		var p:Vector3=row[0]
		var axis:Vector3=row[1]
		var what:="%s %s"%[p,axis]
		_check(row[2].intersect_segment(p+axis,p-axis*row[5]).is_empty(),"clear anchor "+what)
		_check(_land(row[2],p,axis,7.6)>=5,"machined pad %s, %d of 8"%[what,_land(row[2],p,axis,7.6)])
		if row[3]:
			var land:Vector3=p+axis*row[4]
			_check(row[3].intersect_segment(land+axis*4,land-axis*4).is_empty(),"clear eye "+what)
			_check(_land(row[3],land,axis,row[6])>=7,"pierced metal %s, %d of 8"%[what,_land(row[3],land,axis,row[6])])
	# Rear side of the turbine lug: the stay lies between it and the nut.
	var rear:=Vector3(S.TURBO_REAR,S.TURBO.y,S.TURBO.z)
	# This side of the lug is as cast.
	_check(_land(cast,rear,Vector3.LEFT,7.6,1.6)>=5,"rear of the turbine lug, %d of 8"%_land(cast,rear,Vector3.LEFT,7.6,1.6))
	_check(_land(brace,rear-Vector3.RIGHT*S.GAUGE,Vector3.LEFT,8.0)>=7,"stay on the turbine lug")
	for key in ["TurboSupportUpperNut","TurboSupportLowerNut","ElbowSupportUpperNut"]:
		var nut:=_surface(hot[key])
		var axis:=Vector3.LEFT if key=="TurboSupportUpperNut" else (Vector3.DOWN if key=="ElbowSupportUpperNut" else Vector3.BACK)
		var p:=S.TURBO if key=="TurboSupportUpperNut" else (S.ELBOW if key=="ElbowSupportUpperNut" else S.TURBO_FOOT)
		for i in 24:
			var side:=InductionParts._basis_along(axis)*Vector3(cos(TAU*i/24),sin(TAU*i/24),0)
			_check(nut.intersect_segment(p+side*5-axis*60,p+side*5+axis*60).is_empty(),"M10 through nut "+key)
	for pair in [["TurboSupportUpper","TurboSupportUpperNut",Vector3.LEFT],["TurboSupportLower","TurboSupportLowerNut",Vector3.BACK],
			["ElbowSupportUpper","ElbowSupportUpperNut",Vector3.DOWN]]:
		for i in 101:
			var t:=.01*i
			var datum:Vector3=EngineModel.EXPLODE[&"exhaust"]*t
			var draw:=S.pose(pair[1],t,datum).origin-S.pose(pair[0],t,datum).origin
			var clearance:=draw.dot(pair[2])
			if clearance<.03: _check(draw.slide(pair[2]).length()<.00001,"coaxial withdrawal %s at %.2f"%[pair[1],t])
			_check(clearance>-.00001 and (i<100 or clearance>.024),"nut releases ahead of stud "+pair[1])
	for key in ["TurboSupport","ElbowSupport"]:
		# The stay touches the lug it is bolted to.
		var faces:PackedVector3Array = Transform3D(Basis(),Vector3(-.25,-.1,.1))*mm*hot[key].get_faces()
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
		var seat := Vector3(point.x,Air.SEAT-4,point.y)
		_check(not screws.intersect_segment(seat-Vector3.RIGHT*4,seat+Vector3.RIGHT*4).is_empty(),
				"lid screw reaches lower boss")
	const Cac = InductionParts.Cooler
	var core := _surface(Cac.tanks())
	var studs := _surface(Cac.studs())
	var nuts := _surface(Cac.nuts())
	var heads := Cac.nut_tips()
	var tips := Cac.stud_tips()
	_check(tips.size()==4 and heads.size()==4,"four coned nut and stud sets")
	for i in tips.size():
		var hit := studs.intersect_segment(tips[i]+Vector3.FORWARD,tips[i]+Vector3.BACK)
		_check(hit.get("position",Vector3.ZERO).distance_to(tips[i])<.05,"intercooler stud tip")
		hit=nuts.intersect_segment(heads[i]+Vector3.FORWARD,heads[i]+Vector3.BACK)
		_check(hit.get("position",Vector3.ZERO).distance_to(heads[i])<.05,"intercooler nut tip")
		_check(core.intersect_segment(tips[i],tips[i]+Vector3.BACK*18).is_empty(),"stud through slot")
		_check(nuts.intersect_segment(tips[i],tips[i]+Vector3.BACK*18).is_empty(),"nut through bore")
		# The plates are forked, so the washer bears on two sides of the stud.
		var bears := 0
		for k in 12:
			var edge:Vector3 = tips[i]+Vector3.UP.rotated(Vector3.BACK,TAU*(k+.25)/12)*10.4
			bears += int(not core.intersect_segment(edge,edge+Vector3.BACK*22).is_empty())
		_check(bears>=4,"washer on slot land, %d of 12"%bears)


func _cooler_lines() -> void:
	const Cooler = preload("res://scripts/parts/oil_cooler_lines.gd")
	var parts:=Cooler.build()
	_check(parts.size()==13,"cooler pipes, three hoses, three sets of clamps, supply fittings and the bracket's hardware")
	var block:=_surface(Case.BLOCK)
	for key in parts:
		_check(Cooler.offset(key,0).is_zero_approx() and not Cooler.offset(key,1).is_zero_approx(),
			"cooler line travel "+key)
		if not key in ["OilCoolerUnion","CoolerTubeStud"]:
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
		# Rubber and band both close round the ends of the hose.
		var way:PackedVector3Array=Cooler._hose(feed)
		for at in [[way[0],way[0].direction_to(way[1])],[way[-1],way[-1].direction_to(way[-2])]]:
			var closed:=0
			for d in range(2,24,2):
				var mid:Vector3=at[0]+at[1]*d
				var ray:Vector3=InductionParts._basis_along(at[1]).x*19
				closed+=int(not hose.intersect_segment(mid,mid+ray).is_empty() and not bands.intersect_segment(mid,mid+ray).is_empty())
			_check(closed>=2,"clamped cooler overlap %s, %d"%[prefix,closed])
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
