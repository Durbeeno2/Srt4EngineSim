## Battery tray 5293217AG on the rail bracket of the left mount, and the clamp that holds
## the battery by the ledge at its base. PL 8F-13 and 8F-16 Fig. 13, 5-56 Fig. 105: two
## nuts at the rear, two screws in front, and the post of the air cleaner comes up through
## the gap in the front flange. Outline, gussets, feet and clamp are read from the parts
## catalog drawing, solved on the four holes that the bracket gives. Good to about 5 mm in
## plan. The drawing puts the floor 18 mm above the bracket, a battery of its listed size
## in the bay photos level with it. Drawn between the two, within 9 mm. The air cleaner
## reaches over the front edge and its hook goes under the flange there. Its tub and the
## tray come from different sources that disagree by about 10 mm at the front wall, so that
## wall is drawn lower than in the catalog.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const Mount = preload("res://scripts/parts/left_mount.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

# Drawn from the inboard front hole: outboard, up from the bracket, rearward.
const ORIGIN := Vector3(-196,71.3,-143)
const FRONT := [Vector2(0,0),Vector2(173.7,2.6)] # holes (outboard, rearward)
const REAR := [Vector2(2,255.5),Vector2(174,255.5)] # studs of the bracket
const WALL := 2.4
const INSIDE := Rect2(-22.6,34,210.4,197.5) # floor between the walls
const FLOOR := 7.2 # top of the floor, the beads carry the battery
const SEAT := 9.0
const CLAMP := Vector3(58,26.4,245) # hold-down screw under the clamp
const PULL := Vector3(.54,.38,.04)


static func frame() -> Transform3D:
	return Transform3D(Basis(X,Mount.LEAN),Mount.level(ORIGIN)*K.MM)


## A place on the tray in engine axes, mm.
static func head(p: Vector3) -> Vector3:
	return Mount.level(ORIGIN+p)


static func _flat(parts: Array, outline: PackedVector2Array, holes: Array, low: float, high: float) -> void:
	var ring := PackedVector2Array()
	for p in outline: ring.append(Vector2(p.x,-p.y))
	var bores := []
	for h: PackedVector2Array in holes:
		var bore := PackedVector2Array()
		for p in h: bore.append(Vector2(p.x,-p.y))
		bores.append(Mount._ccw(bore))
	parts.append(F.piece(BlockHead._drilled(Mount._ccw(ring),bores,high-low),Y*(low+high)*.5,Basis(X,Vector3.FORWARD,Y)))


static func _box(parts: Array, from: Vector3, to: Vector3, r := .9) -> void:
	var size := (to-from).abs()
	parts.append(F.plate(size.x,size.z,minf(r,minf(size.x,size.z)*.45),size.y,(from+to)*.5,F.FLAT))


## Upright web at A, its outline given as (rearward, up).
static func _web(parts: Array, a: float, thick: float, outline: PackedVector2Array) -> void:
	parts.append(F.piece(K.extrude(Mount._ccw(outline),thick),X*a,Basis(Z,Y,Vector3.LEFT)))


static func tray() -> Array:
	var parts := []
	var p := INSIDE.position
	var q := INSIDE.end
	var out := WALL
	# Front flange in one piece with a gap for the post of the air cleaner.
	var flange := Mount._rounded([Vector3(-24,p.y,0),Vector3(-24,-4,5),Vector3(-16,-9.5,6),Vector3(54.5,-11.5,5),Vector3(56,19,3),Vector3(60.5,23,3),Vector3(90.5,23,3),Vector3(95,19,3),
		Vector3(97.5,-5,5),Vector3(104,-8,5),Vector3(183,-9.5,10),Vector3(191,4,10),Vector3(188.4,p.y,0),Vector3(128,p.y,2),Vector3(124,43,3),Vector3(66,43,3),Vector3(62,p.y,2)])
	_flat(parts,flange,[K.circle(3.6,FRONT[0],24),K.circle(3.6,FRONT[1],24)],.03,WALL)
	# Floor with a drain hole in two corners, set back under the foot of the air cleaner.
	_flat(parts,Mount._rounded([Vector3(p.x-out,p.y-out,4),Vector3(62,p.y-out,1),Vector3(65,49,5),Vector3(125,49,5),Vector3(128,p.y-out,1),Vector3(q.x+out,p.y-out,4),Vector3(q.x+out,q.y+out,4),Vector3(p.x-out,q.y+out,4)]),
		[K.circle(5.5,Vector2(4,51),20),K.circle(5.5,Vector2(4,214),20)],FLOOR-WALL,FLOOR)
	# Walls: high on the inboard side, low in the middle of the front, a lip outboard.
	_web(parts,p.x-out*.5,out,PackedVector2Array([Vector2(p.y-out,FLOOR-WALL),Vector2(q.y+out,FLOOR-WALL),Vector2(q.y+out,29),Vector2(56,29),Vector2(47,13.5),Vector2(p.y-out,13.5)]))
	_box(parts,Vector3(q.x,FLOOR-WALL,p.y-out),Vector3(q.x+out,15,q.y+out))
	_box(parts,Vector3(p.x-out,FLOOR-WALL,q.y),Vector3(q.x+out,23.5,q.y+out))
	for run: Vector3 in [Vector3(p.x-out,38,13.5),Vector3(38,63,8),Vector3(127,q.x+out,19)]:
		_box(parts,Vector3(run.x,.03,p.y-out),Vector3(run.y,run.z,p.y))
	# Gussets and small ribs on the front wall.
	for g: Vector2 in [Vector2(-6,12),Vector2(18,12),Vector2(138,17),Vector2(166,17)]:
		_web(parts,g.x,3.0,PackedVector2Array([Vector2(14,WALL-.4),Vector2(p.y-1,WALL-.4),Vector2(p.y-1,g.y),Vector2(p.y-out-2,g.y)]))
	_web(parts,50.0,4.0,PackedVector2Array([Vector2(27.6,WALL-.4),Vector2(p.y-1,WALL-.4),Vector2(p.y-1,7.2),Vector2(29.6,7.2),Vector2(28.2,6)]))
	# Rear feet, slotted from behind over the studs.
	for s: Vector2 in REAR:
		var foot := Mount._rounded([Vector3(s.x-18,q.y+.6,0),Vector3(s.x+18,q.y+.6,0),Vector3(s.x+18,268,8),Vector3(s.x+13,273,5),Vector3(s.x+3.6,273,1),Vector3(s.x+3.6,s.y-.5,0),
			Vector3(s.x+2.5,s.y-2.6,0),Vector3(s.x,s.y-3.6,0),Vector3(s.x-2.5,s.y-2.6,0),Vector3(s.x-3.6,s.y-.5,0),Vector3(s.x-3.6,273,1),Vector3(s.x-13,273,5),Vector3(s.x-18,268,8)])
		_flat(parts,foot,[],.03,WALL)
		_box(parts,Vector3(s.x-18,.03,q.y+.4),Vector3(s.x+18,18,q.y+.4+WALL))
		for side: float in [-1.0,1.0]:
			_web(parts,s.x+side*16.8,2.4,PackedVector2Array([Vector2(q.y+1,WALL-.4),Vector2(266,WALL-.4),Vector2(266,4),Vector2(q.y+4,18),Vector2(q.y+1,18)]))
	# Block under the clamp with the thread for its screw.
	_flat(parts,Mount._rounded([Vector3(40,q.y+.6,0),Vector3(76,q.y+.6,0),Vector3(76,260,4),Vector3(40,260,4)]),[K.circle(4.15,Vector2(CLAMP.x,CLAMP.z),24)],FLOOR-WALL,CLAMP.y-.1)
	# Beads that carry the battery: two loops and seven bars. Simplified.
	for bar: Array in [[80,56,150,8],[6,74,8,40],[154,74,8,40],[80,212,150,8],[6,194,8,40],[154,194,8,40],[34,104,62,9],[78,128,66,9],[122,152,66,9],[18,128,34,9],[24,152,34,9],[136,104,34,9],[70,176,40,9]]:
		parts.append(F.plate(bar[2],bar[3],3.9,SEAT-FLOOR+.4,Vector3(bar[0],(SEAT+FLOOR-.4)*.5,bar[1]),F.FLAT))
	return parts


## Steel clamp: its lip lies on the ledge of the battery.
static func clamp_plate() -> Array:
	var parts := []
	_flat(parts,Mount._rounded([Vector3(12,234,2),Vector3(101,234,2),Vector3(101,262,5),Vector3(92,267,5),Vector3(70,267,2),Vector3(16,267,2),Vector3(12,262,4)]),
		[K.circle(5.5,Vector2(29,247),24),K.circle(5.5,Vector2(86,247),24),K.circle(4.5,Vector2(CLAMP.x,CLAMP.z),24)],CLAMP.y,CLAMP.y+3)
	parts.append(F.piece(K.extrude(Mount._ccw(PackedVector2Array([Vector2(234.4,CLAMP.y+3),Vector2(230.2,CLAMP.y+3),Vector2(228.2,CLAMP.y+2.2),Vector2(227.4,CLAMP.y+.4),Vector2(227.4,21.3),
		Vector2(230.2,21.3),Vector2(230.4,CLAMP.y-1.2),Vector2(231.2,CLAMP.y),Vector2(234.4,CLAMP.y)])),80.0),X*56.0,Basis(Z,Y,Vector3.LEFT)))
	# Turned up edge behind the screw.
	_box(parts,Vector3(20,CLAMP.y+1,264.6),Vector3(66,CLAMP.y+12,267),1.0)
	return parts


static func build() -> Dictionary:
	var place := frame()
	var screws := []
	for h: Vector2 in FRONT: screws.append(Bolt.place(Bolt.make(6,1.0,20,6,8.5),Vector3(h.x,WALL+.03,h.y),Y))
	var nuts := []
	for s: Vector2 in REAR:
		nuts.append(F.turn([[3.15,0],[8.5,0],[8.5,1.1],[7,1.8],[3.15,1.8],[3.15,0]],Vector3(s.x,WALL+.03,s.y),Basis.IDENTITY,28))
		nuts.append(F.piece(BlockHead._drilled(Mount._hexagon(10),[K.circle(3.15,Vector2.ZERO,20)],5.2),Vector3(s.x,WALL+4.3,s.y),Basis(X,-PI/2)))
	var out := {
		"BatteryTray":[tray(),Color("#26272a"),.02,PULL],
		"BatteryTrayScrews":[screws,Color("#a7a6a1"),.61,PULL+Y*.10],
		"BatteryTrayNuts":[nuts,Color("#a7a6a1"),.61,PULL+Y*.10],
		"BatteryHoldDown":[clamp_plate(),Color("#2c2d30"),.4,PULL+Vector3(0,.11,.05)],
		"BatteryHoldDownBolt":[[Bolt.place(Bolt.make(8,1.25,30,8,10.5),CLAMP+Y*3.03,Y)],Color("#a7a6a1"),.61,PULL+Vector3(0,.21,.05)]}
	for id: String in out:
		for part: Array in out[id][0]: part[1] = place*part[1]
		out[id][0] = K.merge(out[id][0])
	return out
