extends SceneTree
## Check TD04LR service geometry in local mm. Read the indexed surfaces,
## because rounding to 0.1 mm would erase the oil clearance of the journals.
const T = preload("res://scripts/parts/turbo.gd")
const S = preload("res://scripts/engine_specs.gd")
var failures:=0
const C = preload("res://scripts/parts/td04_cartridge.gd")
const PORT := -3.2 # oil and water ports beside the datum, along the shaft


func _check(ok:bool,detail:String) -> void:
	if ok: return
	failures+=1
	printerr("FAIL ",detail)


func _surface(mesh:ArrayMesh,offset:=Vector3.ZERO) -> TriangleMesh:
	var points:=PackedVector3Array()
	for i in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(i)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		if arrays[Mesh.ARRAY_INDEX]==null:
			points.append_array(vertices)
		else:
			for idx in arrays[Mesh.ARRAY_INDEX]: points.append(vertices[idx])
	var tri:=TriangleMesh.new()
	tri.create_from_faces(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1000),offset)*points)
	return tri


func _clear(tree:TriangleMesh,pts:Array,label:String) -> void:
	for i in range(1,pts.size()):
		_check(tree.intersect_segment(pts[i-1],pts[i]).is_empty(),label+" segment "+str(i))


## A point of the centre housing: along the shaft, up and rearward in the car.
## The housing stands upright while the engine leans back.
func _at(x:float,up:=0.,back:=0.) -> Vector3:
	return Vector3.RIGHT*x+T.PLUMB*up+T.REARWARD*back


func _check_oil(parts:Dictionary) -> void:
	var centre:=_surface(T.center_housing(),-T.CENTER)
	_clear(centre,[Vector3.LEFT*27,Vector3.RIGHT*30],"shaft tunnel")
	_clear(centre,[_at(PORT,-42),_at(PORT,-4)],"return drilling")
	_clear(centre,[_at(PORT,-13,36),_at(PORT,-13,17.8),_at(PORT,13,17.8),
		_at(PORT,13,36)],"coolant jacket")
	_check(not centre.intersect_segment(_at(PORT,0,17.8),_at(PORT)).is_empty(),"coolant isolated from oil")
	_clear(centre,[_at(PORT,45),_at(PORT,21),_at(6,21),
		_at(6,16,4),_at(14,16,4)],"thrust feed")
	var shaft:=_surface(parts.TurboShaft)
	for hot in [true,false]:
		var x:float=C.HOT_JOURNAL_X if hot else 7.0
		var axis:=Vector3.RIGHT*x
		var bearing:=_surface(parts.TurboHotBearing if hot else parts.TurboColdBearing)
		_clear(centre,[_at(PORT,45),_at(PORT,21),_at(x,21),axis],"journal feed")
		for i in 6:
			var v:=Vector3.UP.rotated(Vector3.RIGHT,TAU*i/6)
			_clear(bearing,[axis,axis+v*8],"journal cross-drilling %d"%i)
			v=v.rotated(Vector3.RIGHT,TAU/12)
			var od:=bearing.intersect_segment(axis+v*8,axis)
			var id:=bearing.intersect_segment(axis,axis+v*8)
			var spindle:=shaft.intersect_segment(axis+v*5,axis)
			var r0:float=od.get("position",Vector3.ZERO).distance_to(axis)
			var r1:float=id.get("position",Vector3.ZERO).distance_to(axis)
			var r2:float=spindle.get("position",Vector3.ZERO).distance_to(axis)
			_check(absf(r0-6.465)<.005 and absf(r1-3.763)<.005,"journal dimensions")
			_check(r2<r1 and 2*r2>=7.490 and 2*r2<=7.493,"journal clears standard TD04 shaft")
		var clip_key:="TurboHotClip" if hot else "TurboColdClip"
		var bearing_key:="TurboHotBearing" if hot else "TurboColdBearing"
		var box:AABB=parts[clip_key].get_aabb()
		var clip_x:=box.get_center().x*1000
		var side:=-1. if hot else 1.
		_check(clip_x*side>0 and (x-clip_x)*side>4.45,"retainer inboard of "+bearing_key)
		_check(absf(box.size.x*1000-.9)<.002,"journal clip thickness")
		for i in 24:
			var radial:=Vector3.UP.rotated(Vector3.RIGHT,TAU*i/24)*6.465
			_clear(centre,[axis+radial,axis+radial+Vector3.RIGHT*(-14 if hot else 22)],"journal withdrawal")
			var seat:=Vector3.RIGHT*clip_x+radial.normalized()*6.8
			_clear(centre,[seat-Vector3.RIGHT*.44,seat+Vector3.RIGHT*.44],"clip groove")
			for sign_x in [-1,1]:
				_check(not centre.intersect_segment(seat,seat+Vector3.RIGHT*sign_x).is_empty(),"both lands capture clip")
		for i in 201:
			var t:=i*.005
			var clip:=T.cartridge_offset(clip_key,t).x*side*1000
			var bearing_draw:=T.cartridge_offset(bearing_key,t).x*side*1000
			_check(bearing_draw>=clip,"journal releases before inner retainer")
			if clip>.08 and clip<11:
				_check(T.cartridge_scale(clip_key,t).y*6.85<6.57,"retainer compresses through journal bore")


func _check_rotor(parts:Dictionary) -> void:
	_check(S.TURBINE_BLADES==12 and S.COMPRESSOR_BLADES==12,"OE reverse-rotation blade counts")
	var compressor:=_surface(T.compressor_wheel())
	var nut:=_surface(parts.TurboShaftNut)
	for i in 24:
		var v:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/24)*2.5
		_clear(compressor,[v-Vector3.UP*3,v+Vector3.UP*31],"compressor bore")
		v=Vector3.UP.rotated(Vector3.RIGHT,TAU*i/24)*2.5
		_clear(nut,[v+Vector3.RIGHT*55,v+Vector3.RIGHT*64],"M5 nut clearance")
	var turbine:=T.turbine_wheel()
	_check(absf(turbine.get_aabb().size.x*1000-S.TURBINE_WHEEL_INDUCER)<.05,"turbine inlet diameter")
	_check(absf(T.compressor_wheel().get_aabb().size.x*1000-S.COMPRESSOR_WHEEL_EXDUCER)<.05,"compressor discharge diameter")


func _check_thrust(parts:Dictionary) -> void:
	var spacer:AABB=parts.TurboThrustSpacer.get_aabb()
	var collar:AABB=parts.TurboThrustCollar.get_aabb()
	var bearing:AABB=parts.TurboThrustBearing.get_aabb()
	_check(absf(spacer.end.x-collar.position.x)<.000001,"stepped thrust spacer meets rotating collar")
	_check(absf(bearing.size.x*1000-2.7)<.005 and bearing.end.x<collar.position.x,"thrust faces clear collar")
	var pads:=_surface(parts.TurboThrustBearing)
	_clear(pads,[_at(12,16,4),_at(18,16,4)],"open thrust oil feed")
	_clear(pads,[_at(12,-16),_at(18,-16)],"open thrust drain window")
	for row in [["TurboTurbineSeal",15.8,1.6],["TurboCompressorSeal",10.,1.]]:
		var seal:AABB=parts[row[0]].get_aabb()
		_check(absf(seal.size.z*1000-row[1])<.025 and absf(seal.size.x*1000-row[2])<.005,"piston ring "+row[0])
		var slot:=_surface(parts[row[0]])
		_clear(slot,[seal.get_center()*1000,seal.get_center()*1000+Vector3.UP*10],"split ring gap")


func _check_travel(parts:Dictionary) -> void:
	var stack:=["TurboHotClip","TurboHotBearing","TurboHeatShield","TurboTurbineSeal","TurboShaft",
		"TurboColdClip","TurboColdBearing","TurboThrustSpacer","TurboThrustBearing","TurboOilDeflector",
		"TurboThrustCollar","TurboCompressorSeal","TurboPlateOSeal","TurboSealPlate","TurboPlateClip",
		"TurboCoverOSeal","TurboShaftNut"]
	_check(parts.size()==stack.size(),"cartridge inventory")
	var hot:=[ "TurboHotBearing","TurboHotClip","TurboHeatShield","TurboTurbineSeal","TurboShaft" ]
	var prev:=Vector2(-.022,.026)
	for k in stack:
		var travel:=T.cartridge_offset(k,1).x
		var box:AABB=parts[k].get_aabb()
		_check(T.cartridge_offset(k,0).is_zero_approx() and T.cartridge_scale(k,0).is_equal_approx(Vector3.ONE),"assembly "+k)
		if k in hot:
			_check(box.end.x+travel<prev.x-.003,"hot order "+k)
			prev.x=box.position.x+travel
		else:
			_check(box.position.x+travel>prev.y+.003,"cold order "+k)
			prev.y=box.end.x+travel
	for i in 101:
		var t:=i*.01
		var shaft:=T.cartridge_offset("TurboShaft",t)
		_check(shaft==T.cartridge_offset("TurbineWheel",t),"welded rotor at %d%%"%i)
		_check(T.cartridge_offset("CompressorWheel",t).x<=T.cartridge_offset("TurboShaftNut",t).x,"nut releases first")
		_check(T.cartridge_offset("TurboHeatShield",t).x>=shaft.x,"heat shield clears wheel")
		if t<=.7: _check(shaft.is_zero_approx(),"turbine stays on axis during initial draw")
		for key in ["TurboSupply","TurboReturn"]:
			var eye:=T.plumbing_offset("TurboWater"+key.trim_prefix("Turbo"),t).z
			var outer:=T.plumbing_offset(key+"OuterSeal",t).z
			var inner:=T.plumbing_offset(key+"InnerSeal",t).z
			_check(inner<=eye and eye<=outer and outer<=T.plumbing_offset(key+"Banjo",t).z,"banjo order "+key)
	var lines:=T.plumbing()
	for key in T.LINE_KEYS:
		var pin:=T.line_tips(key)
		_check(lines.has(key) and pin.size()==1 and not T.line_hint(key,pin[0]).is_empty(),"pickable "+key)
		_check(T.plumbing_offset(key,0).is_zero_approx() and not T.plumbing_offset(key,1).is_zero_approx(),"line travel "+key)


func _check_plumbing() -> void:
	var lines:=T.plumbing()
	_check(lines.size()==31,"oil, drain and both water circuits, %d pieces"%lines.size())
	var gasket:=_surface(lines.TurboDrainGasket)
	for row in [[0.,7.52],[-18.96,3.43],[18.96,3.43]]:
		var center:Vector3=T.DRAIN_LIP-T.PLUMB*.35+T.REARWARD*row[0]
		var wall:=gasket.intersect_segment(center,center+Vector3.RIGHT*12)
		_check(absf(wall.get("position",Vector3.ZERO).distance_to(center)-row[1])<.025,"drain gasket opening")
	var nodes:={}
	for key in lines:
		var part:=MeshInstance3D.new()
		part.mesh=lines[key]
		part.name=key
		nodes[key]=part
	for key in ["TurboOilUnion","TurboWaterUnion"]:
		var port:Vector3=T.OIL_PORT if key=="TurboOilUnion" else T.WATER_PORT
		var axis:=Vector3.BACK
		_clear(_surface(lines[key]),[port-axis*13,port+axis*13],"through union "+key)
	var pipe:=T.oil_path()
	var head:=Vector3(178,250.5,T.FLANGE_Z+11)
	head+=preload("res://scripts/parts/air_separation.gd").PULL[&"ExhaustJointHardware"]*1000.
	for i in range(200,-1,-1):
		var t:=.005*i
		var delta:Vector3=EngineModel.EXPLODE[&"turbo"]-EngineModel.EXPLODE[&"exhaust"]
		var datum:Vector3=EngineModel.EXPLODE[&"exhaust"]*t+Vector3.RIGHT*delta.x*smoothstep(0,.38,t) \
			+Vector3(0,delta.y,delta.z)*smoothstep(.38,1,t)
		for key in nodes:
			var part:MeshInstance3D=nodes[key]
			part.position=T.plumbing_offset(key,t,datum)-datum
			T.flex(part,t,datum)
			if i==0: _check(part.transform.is_equal_approx(Transform3D.IDENTITY),"return to seat "+key)
			var total:=0.0
			for j in part.get_blend_shape_count():
				total+=part.get_blend_shape_value(j)
			_check(total<=1.0001 and (i!=0 or total==0.0),"cuff weights "+key)
		var hose:Transform3D=nodes.TurboOilSupply.transform
		if t>=.005 and t<=.21:
			# The long diagonal can cross the screw without either
			# control point touching it. Test complete centreline segments.
			var move:=(datum-EngineModel.EXPLODE[&"exhaust"]*t+hose.origin)*1000.
			var previous:=hose.basis*pipe[0]+move
			for j in range(1,pipe.size()):
				var current:=hose.basis*pipe[j]+move
				# Bound the washer and hex only between their two faces.
				var near:=minf(previous.z,current.z)
				var far:=maxf(previous.z,current.z)
				if far>head.z-3.5 and near<head.z+9.5:
					var points:=Geometry3D.get_closest_points_between_segments(previous,current,head,head+Vector3.BACK*6.)
					_check(points[0].distance_to(points[1])>12.1,"oil line clears lower No. 4 hex "+str(t))
				previous=current
		for key in ["TurboOilFlare"]:
			var relative:Transform3D=hose.affine_inverse()*nodes[key].transform
			var axis:=Vector3.BACK
			_check(relative.origin.slide(axis).length()<.00001 and relative.origin.dot(axis)>=-.00001 \
				and relative.origin.length()<.0051,"captive flare on its axis "+key)
		for key in ["TurboOilUnion","TurboWaterUnion","TurboDrainNipple"]:
			var axis:=T.DRAIN_AXIS if key=="TurboDrainNipple" else Vector3.BACK
			var pull:Vector3=nodes[key].position+datum
			_check(pull.slide(axis).length()<.00001,"block fitting stays on axis "+key)
	for part in nodes.values(): part.free()


func _initialize() -> void:
	var parts:=T.cartridge_parts()
	_check_oil(parts)
	_check_rotor(parts)
	_check_thrust(parts)
	_check_travel(parts)
	_check_plumbing()
	print("ALL TD04LR TESTS PASSED" if failures==0 else "%d TD04LR FAILURES"%failures)
	quit(1 if failures else 0)
