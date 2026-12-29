## 2004 PL, plumbing plate 24 (EDV 5290931AB, 5058671AC, 5058672AD).
## PL 24-53/54 Figs 17–20 show the core, retainer and four spring bands.
## The service illustration shows a 2.0 L. Use the turbo's actual modeled
## 4884296AC pipe ends. The hose bends between interfaces are fitted in mm.
extends RefCounted

const Pipes = preload("res://scripts/parts/heater_tubes.gd")
const Core = preload("res://scripts/parts/heater_core.gd")
const Charge = preload("res://scripts/parts/charge_hoses.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SUPPLY_R := 11.45
const RETURN_R := 13.0
const CarFit = preload("res://scripts/parts/car_fit.gd")
## The two hoses run nested: forward from the core pipes, down behind the inlet duct,
## then forward again to the engine (Figs. 19 and 20). Clear routes, not measured ones.
const SUPPLY_ROUTE := [Vector3(267.5,262,150),Vector3(277,263.5,195),Vector3(293,269,243),Vector3(308,284,286),Vector3(316,311,313),
	Vector3(318,345,322),Vector3(318,378,323.5),Vector3(318,404,329)]
const RETURN_ROUTE := [Vector3(242,231,160),Vector3(256,228,208),Vector3(281,229,262),Vector3(304,240,310),Vector3(315.5,266,340),
	Vector3(318,300,350),Vector3(318,332,352),Vector3(318,358,355),Vector3(318,376,366)]
const CLIP := Vector3(318,342,337.2)
const CLIP_FRAME := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
const PITCH := 30.0


static func pipe(supply:bool) -> PackedVector3Array:
	return Pipes.supply_path() if supply else Pipes.return_path()


static func route(supply:bool) -> PackedVector3Array:
	var run:=pipe(supply)
	var tip:=run[-1]
	var axis:=run[-2].direction_to(tip)
	var end:=CarFit.HEATER*(Core.INLET if supply else Core.OUTLET)
	var normal:=CarFit.HEATER.basis*(Core.INLET_DIR if supply else Core.OUTLET_DIR)
	# Straight sleeves over both rolled beads.
	var bend:=PackedVector3Array([tip,tip+axis*5])
	bend.append_array(PackedVector3Array(SUPPLY_ROUTE if supply else RETURN_ROUTE))
	bend.append_array(PackedVector3Array([end+normal*19,end+normal*9,end]))
	var path:=PackedVector3Array([tip-axis*19,tip-axis*12,tip-axis*6])
	path.append_array(K.spline(bend,6))
	path.append_array(PackedVector3Array([end-normal*8,end-normal*14,end-normal*23,end-normal*27]))
	return path


## Hollow molded rubber. The two ends have different inside diameters.
## Outside of the pipes from their lips inwards, radius over distance.
const SMALL_PIPE := [[0,7.1],[2,7.45],[3,7.9],[4,7.9],[6,7.12],[60,7.12]]
const LARGE_PIPE := [[0,9.2],[2,9.6],[3,10.0],[4,9.98],[6,9.2],[60,9.2]]
const CORE_PIPE := [[0,7.5],[2,8.0],[4,8.85],[5,8.55],[6.5,8.0],[60,8.0]]
const PIPE_SEAT := 19.0
const CORE_SEAT := 27.0


static func _hose(p:PackedVector3Array,supply:bool) -> ArrayMesh:
	var r:=SUPPLY_R if supply else RETURN_R
	var line:=Curve3D.new()
	line.bake_interval=.5
	for q in p: line.add_point(q)
	var length:=line.get_baked_length()
	var first:Array=SMALL_PIPE if supply else LARGE_PIPE
	var path:=PackedVector3Array()
	var inners:=PackedFloat32Array()
	var s:=0.0
	while true:
		s=minf(s,length)
		path.append(line.sample_baked(s,true))
		var bore:=lerpf(first[0][1],CORE_PIPE[0][1],smoothstep(PIPE_SEAT,length-CORE_SEAT,s))
		if s<=PIPE_SEAT: bore=Charge._straight(first,PIPE_SEAT-s)
		elif length-s<=CORE_SEAT: bore=Charge._straight(CORE_PIPE,CORE_SEAT-length+s)
		inners.append(bore+.05)
		if s>=length: break
		s+=1.0 if s<PIPE_SEAT+2 or length-s<CORE_SEAT+2 else 4.0
	var pieces:=[[K.tube(path,r,32,false)],[K.tube(path,inners,32,false)]]
	for idx in [0,-1]:
		var axis:=path[idx].direction_to(path[1 if idx==0 else -2])
		pieces.append(F.turn([[inners[idx],0],[r,0]],path[idx],Basis(Quaternion(Y,axis)),32))
	return K.merge(pieces)


## The split band and offset tangs follow the 6502017 fastener photo.
## Leave an open sector in the outer strips for the middle tongue.
static func _arc(items:Array,c:Vector3,frame:Basis,r:float,thickness:float,
		width:float,start:float,stop:float) -> void:
	var shape:=K.circle(r+thickness,Vector2.ZERO,36,start,stop)
	var inside:=K.circle(r,Vector2.ZERO,36,start,stop)
	inside.reverse()
	shape.append_array(inside)
	items.append(F.piece(K.extrude(shape,width),c,frame))


static func spring_band(items:Array,c:Vector3,axis:Vector3,clock:Vector3,r:float) -> void:
	var side:=(clock-axis*clock.dot(axis)).normalized()
	var frame:=Basis(side,axis.cross(side),axis)
	_arc(items,c,frame,r+.28,1.05,10,.86,TAU-.86)
	for s:float in [-1,1]:
		_arc(items,c+axis*s*3.55,frame,r+.28,1.05,2.9,-.87,.29)
	_arc(items,c,frame,r+.28,1.05,3.65,-.29,.87)
	for s:float in [-1,1]:
		var b:=frame*Basis(Z,.26*s)
		var ear:=c+b.x*(r+4.92)
		if s>0:
			for sign_z:float in [-1,1]:
				items.append(F.plate(8.4,1.25,.5,2.9,ear+axis*sign_z*3.55,b))
			items.append(F.plate(2.2,1.25,.48,9.9,ear+b.x*3.45,b))
			items.append(F.plate(1.15,3.4,.4,6.8,ear+b.x*4+b.y*1.28,b))
		else:
			items.append(F.plate(9,1.3,.5,3.7,ear,b))
			items.append(F.plate(2.8,1.5,.5,7.9,ear+b.x*4,b))


## Paired open saddles on the straight parallel section. Hoses can be
## separated from the carrier in an isolated inspection.
static func _retainer() -> ArrayMesh:
	var pieces:=[]
	for sign_y:float in [-1,1]:
		var c:=CLIP+Y*sign_y*(PITCH*.5)
		var r:float=(SUPPLY_R if sign_y>0 else RETURN_R)+.26
		_arc(pieces,c,Basis.IDENTITY,r,2.2,12,.86,TAU-.86)
		for sign_z:float in [-1,1]:
			_arc(pieces,c+Z*sign_z*5,Basis.IDENTITY,r,3.05,2,.86,TAU-.86)
			var b:=Basis(Z,.89*sign_z)
			pieces.append(F.plate(4,2.3,.65,10,c+b.x*(r+1.9),b))
	pieces.append(F.plate(8,7,1.5,12,CLIP+Y*.8))
	pieces.append(F.plate(2,13,1,9,CLIP-X*10))
	# Drawn level at the clip, then turned onto the two rising hoses.
	var turn:=Transform3D(CLIP_FRAME,CLIP*K.MM)*Transform3D(Basis.IDENTITY,-CLIP*K.MM)
	return K.merge([[K.merge(pieces),turn]])


static func build() -> Dictionary:
	var out:=Core.build()
	var spring:=Color("#545659")
	for supply in [true,false]:
		var p:=route(supply)
		var r:=SUPPLY_R if supply else RETURN_R
		var tag:="HeaterInlet" if supply else "HeaterOutlet"
		out[tag+"Hose"]=[_hose(p,supply),Color("#27292c"),.02,Vector3.ZERO]
		var axis:=p[0].direction_to(p[1])
		var normal:=p[-1].direction_to(p[-2])
		var clips:=[]
		spring_band(clips,p[0]+axis*7,axis,Y if supply else -Y,r)
		out[tag+"Band"]=[K.merge(clips),spring,.58,Vector3.ZERO]
		clips=[]
		spring_band(clips,p[-1]+normal*9,normal,X,r)
		out[tag+"CoreBand"]=[K.merge(clips),spring,.58,Vector3.ZERO]
	out["HeaterRetainer"]=[_retainer(),Color("#202329"),.07,Vector3.ZERO]
	return out


static func offset(travel:Vector3,t:float) -> Vector3:
	# Clear the two slightly divergent engine ends, then take the hoses
	# over the boost control lines. Pull the core off along the dash tubes.
	var release:=smoothstep(0,.013,t)
	var slide:=smoothstep(.013,.19,t)
	var along:=Pipes.withdrawal(t)
	along.z=0.0
	var lift:=(along-Y*.00085*release)*(1.0-smoothstep(.008,.027,t))
	return lift+Z*.036*release+Vector3(.36,.127,.57)*slide+travel*smoothstep(.22,.6,t)
