## 2004 PL turbo. refs/00-engine-bay/01,05,08,09 for battery and PDC;
## PL Powertrain Diagnostics §2.0 for NGC colors. The MTX uses C1–C3.
## Upright at the driver's side core support ahead of the intake, see
## service_pcm.gd for installed and donor references. PL 8F-14/15,32 for
## battery, starter, generator output and grounds. All coordinates in engine
## mm. Case profiles and branch bends are estimates, not pinout diagrams.
extends RefCounted
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const VSS = preload("res://scripts/parts/t850_vss.gd")
const REV = preload("res://scripts/parts/t850_reverse_switch.gd")
const Temperature = preload("res://scripts/parts/temperature_leads.gd")
const Sensors = preload("res://scripts/parts/service_sensors.gd")
const C101 = preload("res://scripts/parts/c101.gd")
const TMotion = preload("res://scripts/parts/t850_motion.gd")
const START = preload("res://scripts/parts/starter.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BLACK := Color("#1e2024")
const GRAY := Color("#35373a")
const STEEL := Color("#a7a6a1")
const RED := Color("#9e2720")
const Boost = preload("res://scripts/parts/boost_control.gd")
const BAT := Vector3(555,236,-55)
const POS := BAT+Vector3(-76,182,61)
const NEG := BAT+Vector3(76,182,61)
const PDCUnit = preload("res://scripts/parts/service_pdc.gd")
const Controller = preload("res://scripts/parts/service_pcm.gd")
const JUNCTION := Vector3(395,99,-209)
const ENGINE_PULL := Vector3(.11,1.12,-.12)
const GENERATOR_TRAVEL := Vector3(.057,-.139,.241)
const Separation = preload("res://scripts/parts/air_separation.gd")
const THROTTLE_TAP := Vector3(267,256,-204)
const UNLATCH := .015
const RELAX := .08
const INLET_CLEARANCE := Vector3.LEFT*.032


const MAIN_CABLES := ["BatteryFeeds","BatteryCableEyes","StarterFeed","StarterCableEye",
	"GeneratorFeed","GeneratorCableEye","EngineGround","BodyGround","BodyGroundEye",
	"StarterOutputNut","GeneratorOutputNut","GeneratorLink","FusibleLinkEye"]
const TRANS_LOOM := ["TransmissionHarness"]
const ENGINE_LOOM := ["EngineHarness","ControllerLoom","SolenoidBranch","TIPBranch","PDCBranch","MapWrap","IATLead",
	"LowerHarness","GeneratorField","DownstreamWrap","CoolantSensorLead","CoolantSensorWrap",
	"TIPLeads","InjectorLeads","OxygenLeads","ThrottleTPSPlug","ThrottleIACPlug","ThrottleBranch"]


## Unseat both ends, pass outboard of the rising cam branch, then
## follow the valve cover. These offsets are for display in metres.
static func breather_release(t:float) -> Vector3:
	var release:=Vector3(.013,.003,.016)
	var lift:=Vector3(.058,.015,-.016)
	var dip:=Vector3(.0556,.001,-.0192)
	var around:=Vector3(.046,0,-.032)
	var settle:=Vector3(.016,0,-.003)
	if t<.01:return release*t/.01
	if t<.06:return release.lerp(lift,inverse_lerp(.01,.06,t))
	# Duck under the rising filter housing.
	if t<.064:return lift.lerp(dip,inverse_lerp(.06,.064,t))
	if t<.08:return dip.lerp(around,inverse_lerp(.064,.08,t))
	if t<.10:return around.lerp(settle,inverse_lerp(.08,.10,t))
	return settle*(1-smoothstep(.10,.15,t))


## Slide terminals off their studs before the cable runs and their
## attached end fittings follow the separating component groups.
static func cable_shift(piece:Node3D,shift:Vector3,t:float) -> Vector3:
	match piece.name:
		&"EngineHarness":
			piece.set_blend_shape_value(0,smoothstep(0,.008,t)*(1-smoothstep(.06,.115,t)))
			piece.set_blend_shape_value(1,smoothstep(.36,.48,t)*(1-smoothstep(.84,.93,t)))
		&"ControllerLoom":
			piece.set_blend_shape_value(0,smoothstep(.023,.062,t)*(1-smoothstep(.085,.124,t)))
			return piece.get_node("../PCMPlugs").position
		&"SolenoidBranch",&"TIPLeads",&"TIPBranch":
			var bank:=piece.get_node("../../solenoids") as Node3D
			var box:=piece.get_node("../../airbox") as Node3D
			var end:Node3D=bank.get_node("SolenoidLoom" if piece.name==&"SolenoidBranch" else "TIPBoots")
			var delta:=bank.position+end.position-box.position
			var bow:=smoothstep(.05,.31,t)
			if piece.name==&"TIPLeads":
				piece.set_blend_shape_value(0,bow)
				return box.position+delta
			piece.set_blend_shape_value(0,-delta.x/.054)
			piece.set_blend_shape_value(1,delta.y/.21)
			if piece.name==&"TIPBranch":piece.set_blend_shape_value(2,bow)
			else:piece.set_blend_shape_value(2,.8*smoothstep(.18,.58,t))
			return box.position
		&"PDCBranch":
			piece.set_blend_shape_value(0,smoothstep(.037,.15,t))
			return piece.get_node("../../airbox").position
		&"IATLead":
			piece.set_blend_shape_value(0,smoothstep(0,.008,t)*(1-smoothstep(.082,.15,t)))
		&"MapWrap":
			var delta:=_map_socket(piece)-_map_lift(t)
			piece.set_blend_shape_value(0,delta.y/.14)
			piece.set_blend_shape_value(1,delta.z/-.3)
			piece.set_blend_shape_value(2,smoothstep(.56,.65,t)*(1-smoothstep(.82,.9,t)))
			return _map_lift(t)
		&"InjectorLeads":
			var offset:=_map_socket(piece)-shift
			piece.set_blend_shape_value(0,offset.x/-.16)
			piece.set_blend_shape_value(1,offset.y/-.85)
			piece.set_blend_shape_value(2,offset.z/-.2)
			return shift
		&"LowerHarness":
			var unplug:=Vector3(-.0075,0,-.002)*smoothstep(0,.028,t)
			var slide:=Vector3(-.013,0,-.004)
			var drop:=Vector3(-.017,-.006,-.026)
			piece.set_blend_shape_value(0,smoothstep(.009,.016,t)*(1-smoothstep(.04,.12,t)))
			piece.set_blend_shape_value(1,smoothstep(.46,.54,t))
			return unplug.lerp(slide,smoothstep(.07,.2,t)).lerp(drop,smoothstep(.24,.45,t))
		&"DownstreamWrap",&"OxygenLeads":
			piece.set_blend_shape_value(0,smoothstep(.018,.065,t)*(1-smoothstep(.12,.19,t)))
			piece.set_blend_shape_value(1,smoothstep(.12,.18,t)*(1-smoothstep(.47,.64,t)))
			if piece.name==&"DownstreamWrap":
				piece.set_blend_shape_value(2,smoothstep(.36,.48,t)*(1-smoothstep(.84,.93,t)))
				return shift+Separation.wiring_offset(&"EngineHarness",t)
			return shift
		&"GeneratorField":
			var clear:=smoothstep(.030,.066,t)*(1-smoothstep(.229,.32,t))
			piece.set_blend_shape_value(0,clear)
			piece.set_blend_shape_value(1,smoothstep(0,.01,t)*(1-smoothstep(.034,.065,t)))
			return shift+Separation.wiring_offset(&"EngineHarness",t)
		&"TransmissionHarness":
			var lift:=.038*smoothstep(0,.05,t)-.062*smoothstep(.75,1,t)
			var rear:=.043*minf(1,t/.05)+.06*smoothstep(.06,.16,t)-.08*smoothstep(.36,.69,t)
			return Vector3(.835,.518,.18)*t+Vector3(0,lift,rear)
		&"BatteryFeeds",&"BatteryCableEyes":
			# Let the PDC lid and clamp come clear before lifting the eye.
			var carry:=smoothstep(.018,.07,t)
			var tray:=_battery_travel(t)+Y*.35*t
			if piece.name==&"BatteryFeeds":
				piece.set_blend_shape_value(0,clampf((tray.y-shift.y)/.075,0,1)*(1-carry))
			return shift.lerp(tray,carry)-X*.016*smoothstep(.03,.065,t)*(1-smoothstep(.09,.18,t))
		&"BodyGround",&"BodyGroundEye":
			return _battery_travel(t)+Vector3(.26,.27,.19)*maxf(0,t-.18)+Y*.095*smoothstep(.01,.17,t)
		&"StarterFeed",&"EngineGround",&"StarterCableEye",&"StarterOutputNut":
			var starter:=piece.name!=&"EngineGround"
			var seat:=-X*.011*smoothstep(.003,.022,t)-Z*.026*smoothstep(.28,.62,t) if starter else \
				TMotion.mounting_offset("starter","StarterTerminals",X*.174,Vector3.ZERO,t)
			if piece.name in [&"StarterFeed",&"EngineGround"]:
				var final:=Vector3(.182,.337,-.04)
				var motion:=_battery_travel(t).lerp(final,smoothstep(.10,.50,t))+Y*.058*smoothstep(.135,.335,t)-seat
				piece.set_blend_shape_value(0,motion.x/.6)
				piece.set_blend_shape_value(1,motion.y/.55)
				piece.set_blend_shape_value(2,motion.z/.21)
			return seat
		&"GeneratorFeed",&"GeneratorLink",&"GeneratorCableEye",&"FusibleLinkEye":
			var back:=GENERATOR_TRAVEL*t+X*.008*smoothstep(.002,.009,t)
			var disconnect:=smoothstep(.003,.022,t)
			if piece.name==&"GeneratorFeed":
				piece.set_blend_shape_value(0,t)
				piece.set_blend_shape_value(1,disconnect)
				piece.set_blend_shape_value(2,smoothstep(0,.15,t))
				piece.set_blend_shape_value(3,smoothstep(.002,.009,t))
				piece.set_blend_shape_value(4,smoothstep(.28,.62,t))
			if piece.name in [&"FusibleLinkEye",&"GeneratorLink"]:
				return -X*.011*disconnect-Z*.026*smoothstep(.28,.62,t)
			return back
		&"GeneratorOutputNut":
			return X*.017*smoothstep(0,.003,t)+GENERATOR_TRAVEL*t
	return shift


# Display travel (slider, lift, depth in metres). Pass under the rising
# fuel-rail cover and around injector 2 before the crankcase pipe clears.
const MAP_PATH:=[Vector3(.18,.039,0),Vector3(.24,.104,0),Vector3(.32,.135,.004),
	Vector3(.43,.144,.004),Vector3(.54,.136,-.041),Vector3(.69,.158,-.013),Vector3(1,.318,-.013)]
static func _map_socket(piece:Node3D) -> Vector3:
	var plug:=piece.get_node("../../intake/MAPPlug") as Node3D
	return plug.get_parent().position+plug.position-Vector3(plug.get_meta("home"))


static func _map_lift(t:float) -> Vector3:
	var a:=Vector3.ZERO
	for b:Vector3 in MAP_PATH:
		if t<=b.x:
			var offset:=a.lerp(b,inverse_lerp(a.x,b.x,t))
			return Vector3(0,offset.y,offset.z)
		a=b
	return Vector3(0,a.y,a.z)


static func _battery_travel(t:float) -> Vector3:
	return Vector3(.54,.49,.04)*t+Vector3(.125*smoothstep(.025,.1,t)*(1-smoothstep(.5,1,t)),
		.160*smoothstep(0,.028,t)*(1-smoothstep(.6,1,t)),0)


# Precompute cable flex once. Only pose weights change during travel.
static func _flex(piece:MeshInstance3D,moves:Array) -> void:
	var mesh:=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
	var rest:=piece.mesh.surface_get_arrays(0)
	var poses: Array[Array]=[]
	for move:Callable in moves:
		var pose:=[]
		pose.resize(Mesh.ARRAY_MAX)
		var points:PackedVector3Array=rest[Mesh.ARRAY_VERTEX].duplicate()
		for i in points.size():
			points[i]=move.call(points[i]*1000)
		pose[Mesh.ARRAY_VERTEX]=points
		if rest[Mesh.ARRAY_TANGENT]!=null:
			pose[Mesh.ARRAY_TANGENT]=PackedFloat32Array()
			pose[Mesh.ARRAY_TANGENT].resize(points.size()*4)
		pose[Mesh.ARRAY_NORMAL]=PackedVector3Array()
		pose[Mesh.ARRAY_NORMAL].resize(points.size())
		mesh.add_blend_shape("Bend%d"%poses.size())
		poses.append(pose)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest,poses)
	piece.mesh=mesh


static func _add(parent:Node3D,id:String,parts:Array,tint:Color,pull:Vector3,metal:=.025) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name=id
	node.mesh=K.merge(parts)
	node.material_override=EngineMaterial.make(tint,metal,.49)
	node.set_meta("opaque_mat",node.material_override)
	node.set_meta("explode",pull)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func _bolt(p:Vector3,axis:=Y) -> Array:
	return F.turn([[0,0],[6,0],[6,4],[5.5,5],[0,5]],p,Basis(Quaternion(Y,axis)),6)

# Group 26R footprint. Installed refs 00/01,05,08 show the inboard
# positive boot and the transverse hold-down over the two vent strips.
static func _power_boxes(parent:Node3D) -> void:
	var pull := Vector3(.54,.49,.04)
	var shell := [F.plate(204,169,8,161,BAT+Y*80.5,F.FLAT),
		F.plate(208,173,7,5,BAT+Y*160,F.FLAT),
		F.plate(206,171,6,14,BAT+Y*169,F.FLAT)]
	var tray := [F.plate(216,181,8,6,BAT-Y*3,F.FLAT)]
	var metal := []
	var lid := []
	for side:float in [-1,1]:
		var station := BAT+X*side*108
		tray.append(F.plate(4,177,1,15,station+Y*6,F.FLAT))
		tray.append(F.plate(20,47,4,5,station+X*side*8+Y*12,F.FLAT))
		metal.append(_bolt(station+X*side*10+Y*14.5))
		lid.append(F.plate(87,44,4,6,BAT+Y*179+X*side*48-Z*12,F.FLAT))
		for j in 3:
			lid.append(F.turn([[0,0],[13,0],[12,2],[0,2]],BAT+Y*182+X*(side*48+j*27-27)-Z*12))
		for j in 5:
			shell.append(F.plate(4,4,1,137,station-X*side*6+Y*86+Z*(j*31-62),F.FLAT))
		var p := POS if side<0 else NEG
		metal.append(F.turn([[0,-6],[9.4,-6],[8.5,13],[0,13]],p))
		metal.append(F.turn([[9,-5],[14,-5],[14,8],[9,9],[9,-5]],p))
		metal.append(F.plate(15,12,2,19,p-Z*16))
		metal.append(_bolt(p-Z*20+X*8,X))
		tray.append(F.turn([[0,12],[3,12],[3,196],[0,196]],station+Z*2))
		metal.append(_bolt(station+Z*2+Y*189))
	var cover := [F.plate(42,52,8,24,POS+Y*5-Z*8,F.FLAT)]
	metal.append(F.plate(19,3,1,1,POS+Y*17.5,F.FLAT))
	metal.append(F.plate(3,19,1,1,POS+Y*17.6,F.FLAT))
	metal.append(F.plate(15,2,.7,1,NEG+Y*13.5,F.FLAT))
	tray.append(F.plate(236,18,4,4,BAT+Y*188+Z*2,F.FLAT))
	tray.append(F.plate(201,7,3,5,BAT+Y*192+Z*2,F.FLAT))
	_add(parent,"Battery",shell,BLACK,pull)
	_add(parent,"BatteryCaps",lid,GRAY,pull)
	_add(parent,"BatteryPositiveCover",cover,RED,pull)
	_add(parent,"BatteryTerminals",metal,STEEL,pull,.64)
	_add(parent,"BatteryTray",tray,GRAY,pull-Y*.11,.31)
	PDCUnit.build(parent)

static func _controller(parent:Node3D) -> void:
	Controller.build(parent)
	var loom:=[]
	# Three right-angle backshells. No fourth harness on the 5-speed.
	for i in 3:
		var port := Controller.cable(i)
		var flank := Vector3(465+i*17,36+i*15,-288)
		_route(loom,[port,port-Controller.frame.x*10,Vector3(439+i*17,port.y,-360+i*7),
			flank,Vector3(476+i*13,82,-249),Vector3(435,129,-187),JUNCTION],5.85)
	var node:=_add(parent,"ControllerLoom",loom,Color("#262729"),Controller.PULL)
	_flex(node,[func(p:Vector3):return Vector3(.085,0,.017)*smoothstep(-339,-260,p.z)])


# Corrugations follow arc length rather than sample density. Keep a few
# smooth tape lands at the ends of each run for boots and splices.
static func _route(pieces:Array,points:Array,r:float,ribbed:=true) -> void:
	var path := K.spline(PackedVector3Array(points),5)
	pieces.append(F.piece(K.tube(path,r,10)))
	if not ribbed: return
	var step := maxf(5,r*.96)
	var left := 12.0
	for i in range(1,path.size()):
		var a := path[i-1]
		var d := a.direction_to(path[i])
		var length := a.distance_to(path[i])
		while left<length:
			var p := a+d*left
			pieces.append(F.piece(K.tube(PackedVector3Array([p-d*step*.26,p+d*step*.26]),r+.74,10,false)))
			left+=step
		left-=length

static func _plug(parts:Array,p:Vector3,axis:Vector3,w:=18.0,roll:=0.0,h:=11.0,depth:=18.) -> Vector3:
	var b := Basis(axis,roll)*Basis(Quaternion(Z,axis))
	parts.append(F.plate(w,h,2,depth,p+axis*(depth*.5-1),b))
	parts.append(F.plate(w+2,h+2,2,3,p+axis*3,b))
	parts.append(F.plate(w*.52,3,1,depth-6,p+axis*(depth*.5-1)+b.y*(h*.5+.5),b))
	return p+axis*(depth-2)


# PL 8F-25/27, 40/41 and 8W-20-3 / 21-3 (EDV). A0 and the fused
# generator leg share the B+ stud. The return lands at the upper starter
# bolt. Ring thickness and routing are fitted to the existing studs.
const STARTER_POST := START.SOLENOID+Vector3(76.97,10,-3)
const COPPER := Color("#c7a676")
const CABLE_RED := Color("#862322")


static func _eye(post:Vector3,axis:Vector3,tail:Vector3,depth:float) -> Array:
	var frame := Basis(axis,tail.cross(axis),tail)
	return [F.turn([[4.35,0],[8.55,0],[8.55,depth],[4.35,depth],[4.35,0]],
		post,Basis(Quaternion(Y,axis)),32),
		F.plate(depth,8,.5,13,post+axis*(depth*.5)+tail*13,frame)]


static func _nut(parent:Node3D,id:String,p:Vector3,axis:Vector3) -> void:
	var b:=Basis(Quaternion(Y,axis))
	# Bored seat washer and hex. Both studs remain on the component.
	var parts := [F.turn([[4.35,0],[8,0],[8,.74],[7.7,1.06],[4.35,1.06],[4.35,0]],p,b,32),
		F.turn([[5,1.06],[7.5,1.06],[7.5,5.18],[6.55,5.7],[5,5.7],[5,1.06]],p,b,6)]
	_add(parent,id,parts,STEEL,axis*.071,.76)


static func _feeds(parent:Node3D) -> void:
	var primary := []
	var starter := []
	var ground := []
	var secondary := []
	var output := []
	var alternator := Accessories.pulley_center("alternator")+Vector3(139.03,1,47)
	var body := Vector3(812,319,72)
	var eye := Vector3(START.FACE-29,115,-114)
	var feed := PDCUnit.FEED+Y
	var pdc := [F.turn([[4.2,-1],[9.5,-1],[9.5,1],[4.2,1],[4.2,-1]],feed),
		F.plate(9,2,1,19,feed+Z*15)]
	_route(primary,[POS+Z*12,POS+Z*37,Vector3(519,395,62),
		Vector3(643,380,60),Vector3(feed.x,feed.y,7),feed+Z*30,feed+Z*20],5,false)
	# A0 6 RD. Leave independent space for the S terminal release latch.
	var down := Vector3(0,-.5,-.8660254)
	var first := STARTER_POST-X*.9+down*18
	_route(starter,[POS-X*10-Z*6,Vector3(434,424,-13),Vector3(424,407,-95),Vector3(441,385,-150),
		Vector3(474,350,-161),Vector3(491,220,-157),Vector3(449,145,-168),Vector3(339,129,-188),
		Vector3(223,135,-182),Vector3(121,130,-177),Vector3(92,133,-171),first+down*8,first],5.2,false)
	# PL 8W-91-18 Fig. 9. Z0 returns inboard across the battery,
	# alongside A0. Z1 runs outboard to G105 by the inner fender.
	_route(ground,[NEG-X*11,Vector3(586,426,12),Vector3(510,432,28),Vector3(468,429,36),
		Vector3(430,422,17),Vector3(424,401,-47),Vector3(441,415,-101),
		Vector3(426,397,-160),Vector3(450,349,-153),Vector3(468,225,-154),
		Vector3(462,180,-153),Vector3(383,177,-165),Vector3(304,166,-164),
		Vector3(203,152,-155),Vector3(194,152,-119),Vector3(188,144,-112),eye+Y*10+Z*1.3,eye],3.9,false)
	_route(secondary,[NEG+X*11,Vector3(664,427,47),Vector3(757,350,92),
		body-X*13+Y*6,body-X*8],3.7,false)
	var ground_lug := [F.turn([[4.1,-1.5],[10,-1.5],[10,1.5],[4.1,1.5],[4.1,-1.5]],body),
		F.plate(7,2,.85,14,body-X*12,Basis(Z,Y,-X)),_bolt(body+Y*1.5)]
	# A11 6 BK becomes the 10 DG fusible link on the starter side of S125.
	var up:=Vector3(0,.8,-.6)
	var end := STARTER_POST-X*2.7+up*18
	var splice := Vector3(123,181,-171)
	_route(output,[alternator+X-Z*18,Vector3(-116,111,222),Vector3(-63,66,214),
		Vector3(28,50,192),Vector3(157,53,178),Vector3(238,162,135),
		Vector3(271,201,28),Vector3(267,190,-115),Vector3(219,190,-181),
		splice],4.8)
	var link := []
	_route(link,[splice,Vector3(85,181,-166),end+up*8,end],2.7,false)
	var pull := PDCUnit.FEED_TRAVEL
	var pdc_feed:=_add(parent,"BatteryFeeds",primary,CABLE_RED,pull)
	_flex(pdc_feed,[func(p:Vector3):return Y*.075*(1-smoothstep(505,635,p.x))])
	_add(parent,"BatteryCableEyes",pdc,COPPER,pull,.71)
	_add(parent,"BodyGround",secondary,BLACK,pull)
	_add(parent,"BodyGroundEye",ground_lug,COPPER,pull,.71)
	var starter_feed:=_add(parent,"StarterFeed",starter,CABLE_RED,pull)
	_add(parent,"StarterCableEye",_eye(STARTER_POST,-X,down,1.8),COPPER,pull,.71)
	var return_feed:=_add(parent,"EngineGround",ground,BLACK,pull)
	for cable in [starter_feed,return_feed]:
		_flex(cable,[
			func(p:Vector3):return X*.6*smoothstep(214,412,p.x),
			func(p:Vector3):return Y*.55*smoothstep(245,412,p.x),
			func(p:Vector3):return Z*.21*smoothstep(214,412,p.x)])
	var generator:=_add(parent,"GeneratorFeed",output,BLACK,Vector3(.01,0,0))
	_flex(generator,[
		func(p:Vector3):return -GENERATOR_TRAVEL*smoothstep(115,-115,p.z),
		func(p:Vector3):return -X*.011*smoothstep(225,140,p.x)*smoothstep(0,-120,p.z),
		func(p:Vector3):return Vector3(.078,.082,-.014)*smoothstep(125,215,p.x),
		func(p:Vector3):return -X*.008*smoothstep(225,140,p.x)*smoothstep(0,-120,p.z),
		func(p:Vector3):return -Z*.026*smoothstep(0,-120,p.z)])
	_add(parent,"GeneratorLink",link,Color("#234832"),Vector3(-.012,0,0))
	var lug := _eye(alternator,X,-Z,2.)
	_add(parent,"FusibleLinkEye",_eye(STARTER_POST-X*1.82,-X,up,1.78),COPPER,Vector3(-.012,0,0),.71)
	_add(parent,"GeneratorCableEye",lug,COPPER,Vector3(-.012,0,0),.71)
	_nut(parent,"StarterOutputNut",STARTER_POST-X*3.63,-X)
	_nut(parent,"GeneratorOutputNut",alternator+X*2.03,X)


# PL 8W-91 Figs 15–16. Oil switch is on the transmission-end rear
# leg by the VSS, not on the generator take-off. Bend stations are fitted.
const OIL_BRANCH:=Vector3(287,65,302)
static func switch_path() -> Array:
	return [OIL_BRANCH,Vector3(243,78,284),Vector3(192,91,250),
		Vector3(165,111,205),Vector3(160,114,182),Sensors.SWITCH+Z*20,Sensors.SWITCH+Z*11]


static func _trans(parent:Node3D) -> void:
	var loom := []
	var frame := Basis(X,.56)
	var rev := _plug(loom,REV.SOCKET+frame.z*29.55,frame.z,13)
	var speed := _plug(loom,VSS.SOCKET+VSS.AXIS*28.85,VSS.AXIS)
	# Run over the transaxle mount and below the battery tray.
	var branch := Vector3(560,149,142)
	_route(loom,[JUNCTION,Vector3(470,121,-169),Vector3(551,145,-114),
		Vector3(566,182,-72),Vector3(565,221,-41),Vector3(565,221,-25),
		Vector3(561,221,75),Vector3(561,221,100),Vector3(561,184,120),branch],6)
	_route(loom,[branch,Vector3(547,129,184),Vector3(520,117,190),rev],3.4)
	_route(loom,[branch,Vector3(539,105,213),Vector3(484,84,268),
		Vector3(401,68,294),OIL_BRANCH,speed],4.4)
	_route(loom,switch_path(),3.8)
	# Keep the terminal seal visible between the green shell and the wrap.
	_route(loom,[Sensors.SWITCH+Z*2.62,Sensors.SWITCH+Z*12],1.1,false)
	_add(parent,"TransmissionHarness",loom,BLACK,Vector3(.73,.05,.32))


## Both latches release before the loom lifts. Each plug backs straight out of
## its own socket, including the idle valve's independent extraction travel.
static func _unplug(idle:bool, t:float, intake:Vector3) -> Vector3:
	var move := intake+InductionParts.TB_TRAVEL*t
	if idle: move+=InductionParts.throttle_plate_xf().basis.x*.071*t
	return move+InductionParts.throttle_port(idle).basis.z*.016*minf(1,t/UNLATCH)


static func throttle_pull(piece:MeshInstance3D, t:float, intake:Vector3) -> Vector3:
	var pull := ENGINE_PULL*t
	var blend := smoothstep(UNLATCH,RELAX,t)
	# At two-thirds travel the inlet duct crosses behind the idle motor
	# pigtail. Ease the branch inward while the duct slides past.
	var clear := smoothstep(.48,.60,t)*(1-smoothstep(.71,.84,t))
	if piece.name=="ThrottleBranch":
		var late := clampf(inverse_lerp(UNLATCH,RELAX,t),0,1)
		piece.set_blend_shape_value(0,(1-blend)*(minf(1,t/UNLATCH)-late))
		piece.set_blend_shape_value(1,(1-blend)*late)
		piece.set_blend_shape_value(2,clear)
		return pull
	if t>=RELAX: return pull+INLET_CLEARANCE*clear
	return _unplug(piece.name=="ThrottleIACPlug",t,intake).lerp(pull,blend)


## Vertex colours keep each removable plug, seal and striped leads together
## as one selectable mesh. The stripe runs along one side of the insulation.
static func _paint(parts:Array, tint:Color, tracer:=Color.TRANSPARENT, side:=X) -> Array:
	var data := K.merge(parts).surface_get_arrays(0)
	var shades := PackedColorArray()
	shades.resize(data[Mesh.ARRAY_VERTEX].size())
	shades.fill(tint.srgb_to_linear())
	if tracer.a>0:
		var normals:PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		for j in normals.size():
			if normals[j].dot(side)>.74: shades[j]=tracer.srgb_to_linear()
	data[Mesh.ARRAY_COLOR]=shades
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return F.piece(mesh)


## PL 2004 Powertrain Diagnostics pp. 361 and 373, connector faces and
## turbo wire codes. Modern Performance TPS and Mopar idle-motor repair
## kits document the short, bent factory runs. Housing depths and bends
## are fitted to the modeled throttle sockets, in mm.
static func _throttle_plug(parent:Node3D,idle:bool) -> Vector3:
	var port := InductionParts.throttle_port(idle)
	var b := port.basis
	var w := 15.5 if idle else 18.0
	var pins := InductionParts.throttle_pins(idle)
	var insert := K.rounded_rect(w-4.9,8.1,1.82)
	var openings := []
	var body := []
	var seals := []
	var contacts := []
	var parts := []
	# K610 VT/GY, K961 BR/VT (18 AWG). K4 BK/LB, K22 OR/DB, K7 OR (20 AWG).
	var insulation := [Color("#784594"),Color("#7c462a")] if idle else [
		Color("#1e1f22"),Color("#f07922"),Color("#f07922")]
	var stripes := [Color("#aaaaab"),Color("#9045a4")] if idle else [
		Color("#589bd2"),Color("#203d74"),Color.TRANSPARENT]
	var exit := Vector3(251,172,-302) if idle else Vector3(252,107,-353)
	# Transport the pin row around the bend so the insulated wire paths
	# stay side-by-side as the ribbon narrows into the taped branch.
	var center := port*Vector3(0,pins[0].y,44)
	var bend := center.direction_to(exit)
	var mid_row := Quaternion(b.z,bend)*b.x
	var end_row := Quaternion(bend,Y)*mid_row
	var wire_r := 1.02 if idle else .9
	for j in pins.size():
		var loc:Vector2 = pins[j]
		var p := port*Vector3(loc.x,loc.y,0)
		openings.append(BlockHead._at(K.rounded_rect(2.85,2.35,.35,2),loc))
		# The terminals surround the sensor blades. Neither insert fills the pins.
		var crimp := K.frame_plate(K.rounded_rect(2.52,1.94,.3),
			K.rounded_rect(1.9,1.4,.15),8.3)
		contacts.append(F.piece(crimp,p+b.z*16.5,b))
		seals.append(F.turn([[wire_r,37],[1.92,37],[1.92,38.7],[1.69,39],
			[1.9,39.6],[1.9,40.2],[1.55,40.8],[wire_r,40.8],[wire_r,37]],p,
			b*Basis(X,PI/2),16))
		var end := exit+end_row*loc.x*.57
		var mid := (center+b.z*6+exit)*.5+mid_row*loc.x*.8
		var lead := K.spline(PackedVector3Array([p+b.z*38,p+b.z*44,
			mid,end,end+Y*3]),4)
		parts.append(_paint([[K.tube(lead,wire_r,14,false)]],insulation[j],stripes[j],-Z if idle else X))
	body.append(F.piece(BlockHead._drilled(insert,openings,10.5),port*Vector3(0,0,16),b))
	seals.append(F.piece(K.frame_plate(K.rounded_rect(w-4.45,8.55,1.93),insert,2.8),
		port*Vector3(0,0,19),b))
	body.append(F.plate(w+1.5,14.3,3.1,2,port*Vector3(0,0,22.1),b))
	body.append(F.plate(w+.4,13,3,10,port*Vector3(0,0,27.9),b))
	body.append(F.plate(w-1,12,2.5,5,port*Vector3(0,0,35.2),b))
	# Key ribs under the black IAC socket and asymmetric lower TPS index.
	for key in ([-3,3] if idle else [4]):
		body.append(F.plate(2.25,1.7,.4,10,port*Vector3(key,-6.85,27),b))
	# Windowed spring catch straddles the sensor's locking ramp.
	for s:float in [-1,1]:
		body.append(F.plate(1.6,1.45,.42,18,port*Vector3(4.6*s,8.8,19.75),b))
		body.append(F.plate(1.6,3.2,.4,3,port*Vector3(4.6*s,7.55,26),b))
	body.append(F.plate(10.8,1.45,.4,1.7,port*Vector3(0,9.5,10.6),b))
	body.append(F.plate(10.8,1.45,.4,11,port*Vector3(0,8.8,26.5),b))
	for k in 3:
		body.append(F.plate(10.6,.8,.35,.85,port*Vector3(0,9.8,28+1.6*k),b))
	parts.append(_paint(body,Color("#242528") if idle else Color("#dfd5b9")))
	parts.append(_paint(seals,Color("#393636")))
	parts.append(_paint(contacts,Color("#c1ae81")))
	_add(parent,"ThrottleIACPlug" if idle else "ThrottleTPSPlug",parts,Color.WHITE,ENGINE_PULL)
	return exit


static func _throttle_branch(parent:Node3D) -> void:
	var tps := _throttle_plug(parent,false)
	var iac := _throttle_plug(parent,true)
	var joint := Vector3(250,188,-319)
	var parts := []
	_route(parts,[tps,tps+Y*12,Vector3(250,151,-344),joint],3.65)
	_route(parts,[iac,iac+Y*7,joint],3.35,false)
	_route(parts,[joint,Vector3(252,209,-304),Vector3(257,228,-262),THROTTLE_TAP],4.85)
	var branch := _add(parent,"ThrottleBranch",parts,Color("#262729"),ENGINE_PULL)
	# Two poses interpolate the linear pulls before the manifold lifts.
	# The third moves both ends clear of the inlet while keeping the tap
	# fixed to the main loom. No re-tessellation when dragging the slider.
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var rest := branch.mesh.surface_get_arrays(0)
	var poses := []
	for t:float in [UNLATCH,RELAX,0.0]:
		var intake := InductionParts.early_intake(t)
		var a := _unplug(false,t,intake)-ENGINE_PULL*t
		var b := _unplug(true,t,intake)-ENGINE_PULL*t
		var pose := rest.duplicate()
		var vertices:PackedVector3Array = rest[Mesh.ARRAY_VERTEX].duplicate()
		for j in vertices.size():
			var mm := vertices[j]*1000
			if t==0:
				vertices[j]+=INLET_CLEARANCE*smoothstep(10,84,mm.distance_to(THROTTLE_TAP))
			else:
				vertices[j]+=a*(1-smoothstep(7,62,mm.distance_to(tps)))
				vertices[j]+=b*(1-smoothstep(5,19,mm.distance_to(iac)))
		pose[Mesh.ARRAY_VERTEX]=vertices
		pose[Mesh.ARRAY_INDEX]=null
		mesh.add_blend_shape("InletClear" if t==0 else "Unplug%d"%poses.size())
		poses.append(pose)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest,poses)
	branch.mesh=mesh


## PL 8W-91 Figs 15–17, 9-121 Fig 37 and 9-155 Fig 125.
## The harness is clipped to the outer front studs, above the fuel rail.
## The smaller leg turns over the timing end beside the oil cap and PCV.
## See 00-engine-out/00 and 00-engine-bay/05,09 for the fitted bends.
const RAIL_END := Vector3(197,329,-226)
const RAIL_TAPS := [Vector3(-144,416,-121), Vector3(-48,403,-121),
	Vector3(48,400,-121), Vector3(144,410,-121)]
const MAP_TAP := Vector3(-83,408,-121)
const ECT_TAP := Vector3(-194,441,-128)
const TIMING := Vector3(-181,419,124)
const CAM_TAP := Vector3(263,314,-94)

static func _rail(parent:Node3D,loom:Array) -> void:
	var right := Vector3(-172,421,-127)
	var left := Vector3(172,414,-121)
	_route(loom,[JUNCTION,Vector3(289,176,-204),THROTTLE_TAP,Vector3(233,318,-216),
		RAIL_END,Vector3(199,364,-180),Vector3(192,395,-145),left,RAIL_TAPS[3],
		RAIL_TAPS[2],Vector3(3,399,-121),RAIL_TAPS[1],MAP_TAP,RAIL_TAPS[0],right],6.65)
	for p:Vector3 in [right,left]:
		var stud := Vector3(p.x,BlockHead.HEAD_TOP+20.1,-101)
		loom.append(F.turn([[0,0],[2.7,0],[2.7,3.2],[3.2,3.2],[3.2,5.2],[0,5.2]],stud))
		loom.append(F.piece(K.tube(PackedVector3Array([stud+Y*4.2-Z*2,p]),1.65,12)))
		loom.append(F.turn([[7,-5],[8.9,-5],[8.9,5],[7,5],[7,-5]],p,Basis(Z,X,Y)))
		loom.append(F.plate(8,3,1,5,p+Y*8.6))
	_route(loom,[right,ECT_TAP,Vector3(-209,460,-108),
		Vector3(-214,466,-79),Vector3(-214,469,-47),Vector3(-210,471,-24),
		Vector3(-199,461,4),Vector3(-192,455,46),Vector3(-191,458,92),
		Vector3(-187,449,113),Vector3(-184,434,122),TIMING],5.8)
	var map:=[]
	_route(map,[F.MAP_FACE+Y*73,Vector3(-58,270,-270),Vector3(-79,273,-248),
		Vector3(-83,288,-188),Vector3(-83,323,-153),Vector3(-83,347,-127),Vector3(-83,362,-126),MAP_TAP],3.8)
	var lead:=_add(parent,"MapWrap",map,Color("#262729"),ENGINE_PULL)
	_flex(lead,[func(p:Vector3):return Y*.14*smoothstep(-224,-264,p.z),
		func(p:Vector3):return -Z*.3*smoothstep(-214,-261,p.z),
		func(p:Vector3):return X*.016*smoothstep(-203,-230,p.z)*smoothstep(-261,-246,p.z)])
	# 8W-80-32/33. Individual injector drivers and the common DG/OR ASD feed.
	var drivers := [Color("#eae9dd"),Color("#c9a26b"),Color("#e6c83a"),Color("#81b2da")]
	var stripes := [Color("#202c6d"),Color.TRANSPARENT,Color("#eeede7"),Color("#815435")]
	var leads := []
	for i in 4:
		var tap:Vector3 = RAIL_TAPS[i]
		var foot := Vector3(tap.x+8,378,-133)
		_route(loom,[foot,foot+Vector3(5,10,0),tap+Vector3(10,-3,-3),tap],2.65,false)
		for pin in 2:
			var p := F.injector_boot(i,pin)
			var bias := X*(.5-pin)*4.7
			var path := K.spline(PackedVector3Array([p-F.socket_axis()*.35,p+F.socket_axis()*1.35,p+F.socket_axis()*3.5,
				p+Vector3(2,13,-1),foot-X*3+bias*.6-Y*6,foot+bias*.47+Y]),5)
			leads.append(_paint([[K.tube(path,.80,12)]],drivers[i] if pin==0 else Color("#21573b"),
				stripes[i] if pin==0 else Color("#f18035"),-Z))
	# Natural three-way MAP connector immediately below the rail (8W-80-44).
	var insulation := [Color("#24513a"),Color("#202125"),Color("#ed7935")]
	var tracers := [Color("#c43d39"),Color("#80bad3"),Color.TRANSPARENT]
	for i in 3:
		var offset := X*(1-i)*4.7
		var p := F.MAP_FACE+Y*55.3+offset
		var path := K.spline(PackedVector3Array([p-Y,p+Y*5,p+Y*12-offset*.38,
			F.MAP_FACE+Y*74+offset*.29]),5)
		leads.append(_paint([[K.tube(path,.78,12)]],insulation[i],tracers[i],-Z))
	var bundle:=_add(parent,"InjectorLeads",leads,Color.WHITE,ENGINE_PULL)
	# Keep the three MAP pins on the lower lead. The four injector branches
	# remain tied to the rising conduit over the rail.
	_flex(bundle,[func(p:Vector3):return -X*.16 if p.z< -230 else Vector3.ZERO,
		func(p:Vector3):return -Y*.85 if p.z< -230 else Vector3.ZERO,
		func(p:Vector3):return -Z*.2 if p.z< -230 else Vector3.ZERO])


## PL 8W-91 Figs 4,16,18 and 14-43 Fig 49. Only 1/1 comes over the head.
## 1/2 joins the body harness below the firewall through the C101 circuits.
## Tail lengths, bends and tape positions are visual fits in engine mm.
static func _oxygen(parent:Node3D,loom:Array) -> void:
	var upper := Sensors.UPPER
	var lower := Sensors.LOWER
	_route(loom,[TIMING,Vector3(-189,417,136),upper+Y*30,upper+Y*19],4.2)
	_route(loom,[CAM_TAP,Vector3(302,327,-76),Vector3(344,341,-36),
		Vector3(401,323,16),Vector3(454,302,87),C101.ENGINE-Z*30,C101.ENGINE],6.5)
	loom.append(F.piece(C101.build()))
	var down:=[]
	_route(down,[C101.BODY,C101.BODY+Vector3(-2,-2,30),Vector3(451,254,361),
		Vector3(393,178,459),Vector3(312,154,520),Vector3(207,134,530),
		lower+Y*44,lower+Y*19],4.4)
	var branch:=_add(parent,"DownstreamWrap",down,Color("#262729"),ENGINE_PULL)

	# PL 8W-80-46. Four harness-side leads, latch toward the intake.
	var leads := []
	for end:Vector3 in [upper,lower]:
		var colors := [Color("#202125"),Color("#714132"),Color("#203564"),
			Color("#202125") if end==upper else Color("#c6a276")]
		var stripes := [Color.TRANSPARENT,Color("#ed7332") if end==upper else Color("#84529b"),
			Color("#21533d"),Color("#21533d") if end==upper else Color("#ebeae2")]
		for pin in 4:
			var offset := Sensors.oxygen_cavity(pin)
			var p := end+offset
			var path := K.spline(PackedVector3Array([p+Y*.54,p+Y*6,end+offset*.69+Y*13,
				end+offset*.50+Y*20]),5)
			leads.append(_paint([[K.tube(path,.80,12)]],colors[pin],stripes[pin],X))
	var pins:=_add(parent,"OxygenLeads",leads,Color.WHITE,ENGINE_PULL)
	for section in [pins,branch]:
		var deflect:=[func(p:Vector3):return -Y*.091*smoothstep(285,412,p.z),
			func(p:Vector3):return X*.205*smoothstep(326,438,p.z)]
		if section==branch:deflect.append(_intake_clear)
		_flex(section,deflect)


static func _engine(parent:Node3D,loom:Array) -> void:
	var front := Vector3(88,157,-167)
	var cam := Valvetrain.cam_center(true)
	var out := Vector3(0,-.9,.436).normalized()
	var cmp := _plug(loom,Vector3(BlockHead.CMP_X+7.4,cam.x,cam.y)+out*40.05,out,18,-PI/2)
	var lower:=[]
	var ckp := _plug(lower,Vector3(154.95,19,-131),-X,18,PI/2)
	var coil := _plug(loom,BlockHead.coil_center()+Vector3(57.55,-9,0),X)
	var field:=[]
	var alt := _plug(field,Accessories.pulley_center("alternator")+Vector3(145.2,41,14),X,18,.32)
	var ac := Accessories.pulley_center("ac")
	var clutch := _plug(lower,ac+Vector3(95,85.2,-47),Y,11,0,8.8)
	var pressure := _plug(lower,ac+Vector3(203.2,12,-24),X,10.5,0,11,12)
	var trigger := _plug(lower,START.SOLENOID+Vector3(70.95,0,14),-X,11)
	_route(lower,[JUNCTION,Vector3(344,122,-210),Vector3(304,156,-208),
		Vector3(245,170,-188),Vector3(165,159,-177),front],9.3)
	_route(lower,[front,Vector3(48,162,-168),Vector3(24,144,-141),Vector3(36,135,-126),trigger],3.3)
	var tap:=Vector3(34,121,-154)
	_route(lower,[front,Vector3(59,140,-160),tap],5.2)
	_route(lower,[tap,Vector3(16,77,-175),Vector3(72,55,-187),Vector3(99,53,-181),
		Vector3(121,21,-137),ckp],3.6)
	_route(lower,[tap,Vector3(-10,115,-168),Vector3(-53,120,-152),
		Vector3(-67,102,-134),Sensors.KNOCK-X*16,Sensors.KNOCK-X*8],4)
	_route(lower,[front,Vector3(5,124,-160),Vector3(-21,74,-214),Vector3(-61,38,-186),Vector3(-102,16,-191),
		Vector3(-110,15,-261),Vector3(-139,30,-267),Vector3(-177,33,-263),clutch+Y*23,clutch],4.5)
	_route(lower,[pressure,pressure+X*2-Z*14-Y*4,Vector3(-96,-42,-257),Vector3(-104,2,-263),Vector3(-110,15,-261)],3.2)
	for side:float in [-1,1]:
		var seal:=Sensors.KNOCK+Z*2.6*side
		_route(lower,[seal-X*2.7,seal-X*6,Sensors.KNOCK-X*11+Z*side],.85,false)
	var under:=_add(parent,"LowerHarness",lower,Color("#262729"),Vector3(-.017,-.006,-.026))
	_flex(under,[func(p:Vector3):return Vector3(.025,.067,0)*smoothstep(-166,-201,p.x),
		func(p:Vector3):return X*.052*smoothstep(42,13,p.y)*smoothstep(-44,-68,p.x)])
	_rail(parent,loom)
	var ect := []
	var iat:=[]
	Temperature.build(iat,JUNCTION,ect)
	var temp:=_add(parent,"IATLead",iat,Color("#262729"),InductionParts.COOLER_TRAVEL+Temperature.Charge.pull("IATSeals"))
	_flex(temp,[func(p:Vector3):return Vector3(-.022,-.015,0)*smoothstep(418,445,p.x)])
	var lead:=_add(parent,"CoolantSensorLead",ect,Color("#262729"),ENGINE_PULL)
	var sleeve:=K.tube(PackedVector3Array([-Y,Y*46]),3.6,16)
	var wrap:=_add(parent,"CoolantSensorWrap",[[sleeve]],Color("#262729"),ENGINE_PULL)
	Temperature.pose(lead,wrap,ECT_TAP*K.MM,0,Vector3.ZERO,Vector3.ZERO)
	_oxygen(parent,loom)
	var coil_tap:=Vector3(313,312,-61)
	_route(loom,[RAIL_END,Vector3(239,331,-169),CAM_TAP,coil_tap,Vector3(297,312,-22),cmp+out*14+X*6,cmp],4.7)
	_route(loom,[coil_tap,Vector3(290,344,-16),Vector3(284,388,14),
		Vector3(268,427,57),Vector3(216,443,78),Vector3(165,434,62),
		Vector3(113,432,52),coil+X*16,coil],4.2)
	_route(field,[TIMING,Vector3(-211,378,119),Vector3(-217,342,157),Vector3(-224,291,220),
		Vector3(-194,222,234),Vector3(-136,193,225),Vector3(-117,170,201),alt],5)
	var field_lead:=_add(parent,"GeneratorField",field,Color("#262729"),ENGINE_PULL)
	_flex(field_lead,[func(p:Vector3):return Vector3(-.117,0,.018)*smoothstep(414,349,p.y)-X*.061*smoothstep(308,212,p.y),
		func(p:Vector3):return Vector3(-.047,0,.023)*smoothstep(414,339,p.y)*smoothstep(170,219,p.y)])
	var air:=[]
	_route(air,[JUNCTION,Vector3(376,121,-303),Vector3(380,106,-387),Vector3(397,137,-419),
		Vector3(439,154,-466),Vector3(503,224,-461),Boost.LOOM_END+Vector3(22,-55,-6),
		Boost.LOOM_END+Vector3(25,-17,1),Boost.LOOM_END+Vector3(13,-1,1),Boost.LOOM_END-X*2],5.3)
	# Short taped splice on the common tangent of the two corrugated runs.
	air.append(F.piece(K.tube(PackedVector3Array([Boost.LOOM_END-X*7+Y*.5,
		Boost.LOOM_END+X*7-Y*.5+Z*.5]),6.45,16,false)))
	var sol:=_add(parent,"SolenoidBranch",air,Color("#262729"),ENGINE_PULL)
	_flex(sol,[func(p:Vector3):return -X*.054*smoothstep(128,258,p.y),
		func(p:Vector3):return Y*.21*smoothstep(128,258,p.y),
		func(p:Vector3):return Y*.110*smoothstep(-232,-332,p.z)*smoothstep(231,143,p.y)])
	# PL Powertrain Diagnostics p. 372, natural 3-way TIP, latch up.
	# K153 18 LB, K167 20 BR/YL, K6 18 VT/WT. +Z is cavity 1 on
	# the harness face after mirroring. Use the 4.7 mm pitch in F.plug().
	var jacket := Boost.TIP-X*73
	var tip:=[]
	_route(tip,[JUNCTION,Vector3(471,138,-190),Vector3(607,161,-190),
		Boost.TIP+Vector3(-86,-48,10),Boost.TIP+Vector3(-85,-15,3),
		jacket-X*8-Y*2,jacket],4)
	var inlet:=_add(parent,"TIPBranch",tip,Color("#262729"),ENGINE_PULL)
	_flex(inlet,[func(p:Vector3):return -X*.054*smoothstep(627,728,p.x),
		func(p:Vector3):return Y*.21*smoothstep(688,744,p.x),
		func(p:Vector3):return Vector3(.043,0,.031)*smoothstep(641,721,p.x)*smoothstep(753,729,p.x)+X*.011*smoothstep(693,741,p.x)])
	var wires := []
	var jackets := [Color("#64a9dc"),Color("#794527"),Color("#874ba5")]
	var stripes := [Color.TRANSPARENT,Color("#efc53a"),Color("#efece4")]
	for i in 3:
		var boot := Boost.TIP-X*52+Z*((1-i)*4.7)
		var bundle := jacket+Z*((1-i)*2.12)
		var path := K.spline(PackedVector3Array([boot,boot-X*4,boot-X*8,
			bundle+X*5,bundle,bundle-X*2]),5)
		wires.append(_paint([[K.tube(path,.81 if i==1 else .9,14)]],jackets[i],stripes[i],(Y+Z).normalized()))
	var boots:=_add(parent,"TIPLeads",wires,Color.WHITE,ENGINE_PULL)
	_flex(boots,[func(p:Vector3):return X*.011*smoothstep(777,757,p.x)])
	# Exit the molded lower-cover collar axially before turning inboard.
	var power:=[]
	_route(power,[PDCUnit.OUTLET,PDCUnit.OUTLET-Z*5,PDCUnit.OUTLET-Z*27,Vector3(738,289,-235),
		Vector3(705,222,-240),Vector3(666,201,-177),Vector3(607,161,-190)],8.4)
	var spur:=_add(parent,"PDCBranch",power,Color("#262729"),PDCUnit.PULL)
	_flex(spur,[func(p:Vector3):return Vector3(-.042,-.095,.025)*smoothstep(621,725,p.x)])
	var upper:=_add(parent,"EngineHarness",loom,Color("#262729"),ENGINE_PULL)
	_flex(upper,[_unclip,_intake_clear])


static func _unclip(p:Vector3)->Vector3:
	if absf(p.x)>152 and p.z< -78 and p.y>382:
		return -X*.016*smoothstep(417,403,p.y)
	if p.x>47 and p.x<180 and p.z>23:
		return Y*.035*smoothstep(65,89,p.x)*smoothstep(183,131,p.x)
	return Vector3(-.058,0,0)*smoothstep(194,242,p.x)*smoothstep(317,275,p.x)*smoothstep(-170,-125,p.z)*smoothstep(-54,-90,p.z)


static func _intake_clear(p:Vector3)->Vector3:
	var rear:=smoothstep(233,415,p.x)*smoothstep(-126,-75,p.z)*smoothstep(440,291,p.z)
	var front:=smoothstep(270,326,p.x)*smoothstep(-175,-200,p.z)
	return X*(-.302*rear-.145*front)


static func build(parent:Node3D) -> void:
	var loom := []
	_power_boxes(parent)
	_controller(parent)
	_feeds(parent)
	_trans(parent)
	_throttle_branch(parent)
	_engine(parent,loom)
