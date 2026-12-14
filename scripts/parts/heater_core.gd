## PL 24 Figs 17 and 19, 2004 VIN S, LHD. Molded tank and integral tubes.
## Mopar 4734453, APDI 9010042 core dimensions, CH3128104 replacement photo.
## Tube bends, row spacing and dash position are photo fits in unmirrored mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Cores = preload("res://scripts/parts/ac_cores.gd")
const INLET := Vector3(130,300,460)
const OUTLET := Vector3(130,260,460)
const INLET_DIR := Vector3.FORWARD
const OUTLET_DIR := Vector3.FORWARD
const CENTER := Vector3(-14,239,560)
const SIZE := Vector3(212.7,158.75,41.3)
const PULL := Vector3.BACK*0.23


static func build() -> Dictionary:
	var tubes := []
	# Finer foil spacing on the small heater pack. Double the number of folds
	# while retaining the 8 3/8 inch width and parallel flat-tube stations.
	var fins := Cores._matrix(tubes,CENTER,Basis.from_scale(Vector3(.5,1,1)),
		SIZE*Vector3(2,1,1),26,1.6)
	var plastic := []
	for s:float in [-1.,1.]:
		var flange := CENTER+Vector3.RIGHT*s*108.6
		tubes.append(F.plate(46,161,4,4.2,flange,Cores.ALONG_X))
		# Folded edge tabs retain the header lip along the long sides.
		var tab := K.rounded_rect(4.1,7,0.8,2)
		var finger := K.extrude(tab,1.0)
		for z:float in [-1.,1.]:
			for i in 13:
				tubes.append(F.piece(finger,flange+Vector3(4.05*s,12.4*(i-6),22.35*z)))
		_tank(plastic,CENTER+Vector3.RIGHT*s*110.8,s)
	_neck(plastic,INLET)
	_neck(plastic,OUTLET)
	var seal := BlockHead._drilled(K.rounded_rect(39,78,16),
		[K.circle(8.25,Vector2(0,20)),K.circle(8.25,Vector2(0,-20))],8)
	return {
		"HeaterCore":[K.merge(tubes),Color("#acaeae"),0.71,PULL],
		"HeaterCoreFins":[fins,Color("#686c6c"),0.54,PULL],
		"HeaterCoreTanks":[K.merge(plastic),Color("#242527"),0.08,PULL],
		"HeaterCoreSeal":[K.merge([F.piece(seal,(INLET+OUTLET)*0.5+Vector3.BACK*50)]),Color("#393a3b"),0.02,PULL],
	}


## Profile the return tank separately. The outlet end widens near both
## integral takeoffs and narrows below the return passage.
static func _tank(plastic:Array, root:Vector3, s:float) -> void:
	var rim := F.plate(43,157,6,3.4,root+Vector3.RIGHT*s*1.7,Cores.ALONG_X)
	plastic.append(rim)
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var depth := PackedFloat32Array()
	var levels := [[-76,4,12],[-74,9,17],[-69,11,19],[3,11,19],
		[11,15,19],[17,18,19],[70,18,19],[74,14,17],[76,5,12]]
	if s<0:
		levels = [[-76,4,12],[-74,9,17],[-68,13,19],[68,13,19],[74,9,17],[76,4,12]]
	for row in levels:
		path.append(root+Vector3(s*(row[1]+3)*0.5,row[0],0))
		radii.append((row[1]-2.0)*0.5)
		depth.append(row[2])
	var tank := K.sweep(path,radii,depth,3.5,20,true,null,Vector3.BACK)
	if s>0:
		var cuts := []
		# Follow the elbow as it enters the curved header. A single straight
		# bore would leave a crescent of tank material inside the turn.
		for tip in [INLET,OUTLET]:
			var mouth := Vector3(106,tip.y,CENTER.z)
			cuts.append([mouth,Vector3.RIGHT,6.2,-1,5])
			cuts.append([mouth+Vector3(5,0,-0.52),Vector3(1,0,-.39).normalized(),6.3,-2.6,11])
		tank = F.port_shell(tank,cuts)
		# Moulded web joining the two elbows, behind the straight hose lands.
		plastic.append(F.plate(16,26,1.5,3,Vector3(119,280,555)))
	plastic.append([tank])
	for y:float in ([-48.,-29.,-10.,7.] if s>0 else [-58.,-45.,45.,58.]):
		plastic.append(F.plate(11 if s>0 else 12.5,40,5,1.6,root+Vector3(s*8.9,y,0),F.FLAT))


## 5/8-inch OD hose lands. Each tip is open through the rolled bead,
## 90-degree turn and shoulder on the inlet tank.
static func _neck(parts:Array, tip:Vector3) -> void:
	var path := PackedVector3Array([tip+Vector3.BACK*38,tip+Vector3.BACK*76])
	var end := Vector3(106,tip.y,CENTER.z)
	K.append_bend(path,path[-1]+Vector3.BACK*13.255,end+Vector3.RIGHT*13.255,end)
	parts.append(F.turn([[6,38],[6,0],[7.3,0],[7.9375,1],[7.9375,3.2],[8.8,4.4],
		[8.8,5.8],[7.9375,6.8],[7.9375,38]],tip,F.aim(Vector3.BACK),24))
	parts.append([K.tube(path,7.9375,24,false)])
	parts.append([K.tube(path,6.,24,false)])
	for i in [60,70]:
		parts.append(F.turn([[7.9375,i],[8.5,i+0.4],[8.5,i+1.3],[7.9375,i+1.7]],
			tip,F.aim(Vector3.BACK),24))
