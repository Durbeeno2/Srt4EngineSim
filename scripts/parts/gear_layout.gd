## Complete exploded layout of the two T850 gear sets. The order follows the
## service manual: input shaft PL 21-108 to 21-110, intermediate shaft 21-104
## to 21-107. Everything loose leaves over the rear end of its shaft in that
## order. The single-shaft views then lay the parts out in rows below the
## shaft, the front end on the left. Distances are for display only.
extends RefCounted

const X := Vector3.RIGHT
const Y := Vector3.UP
## Gears cut into the shafts, with the tube pressed into the bore.
const INPUT_SHAFT := ["TInputShaft","TInputGear1","TInputGear2","TInputReversePinion","TInputOilTube"]
const OUTPUT_SHAFT := ["TIntermediateShaft","TIntermediatePinion","TIntermediateOilTube"]
## Stays in the clutch housing when the shaft is lifted out.
const INPUT_FRONT := ["TInputFrontBearing","TInputFrontBearingSeal","TInputFrontBearingCage","TInputFrontBearingRollers"]
const INPUT := [["TInputThirdThrust"],["TInputGear3Needles"],["TInputGear3","TSync34LowDogs"],["TSync34LowBlocker"],
	["TSync34Hub"],["TSync34Springs"],["TSync34Balls"],["TSync34Keys"],["TSync34Sleeve"],["TSync34SnapRing"],["TSync34HighBlocker"],
	["TInputGear4Needles"],["TInputGear4","TSync34HighDogs"],["TInputGear5"],["TInputFifthStakeNut"],
	["TInputEndBearing","TInputEndBearingInner","TInputEndBearingRollers","TInputEndBearingSeal"],["TInputEndCirclip"],["TInputShaftSnapRing"]]
const OUTPUT := [["TIntermediateFrontBearingInner"],["TIntermediateFrontBearingRollers"],["TIntermediateFrontBearing"],["TIntermediateFrontCirclip"],
	["TIntermediateFirstThrust"],["TIntermediateGear1Needles"],["TIntermediateGear1","TSync12LowDogs"],["TSync12LowReactor"],["TSync12LowFrictionCone"],["TSync12LowBlocker"],
	["TSync12Hub"],["TSync12Springs"],["TSync12Balls"],["TSync12Keys"],["TSync12Sleeve"],["TSync12SnapRing"],["TSync12HighBlocker"],["TSync12HighFrictionCone"],["TSync12HighReactor"],
	["TIntermediateGear2Needles"],["TIntermediateGear2","TSync12HighDogs"],["TIntermediateGear3","TIntermediateClusterWeb","TIntermediateGear4"],["TIntermediateClusterSnapRing"],
	["TIntermediateGear5Needles"],["TIntermediateGear5","TSync5RLowDogs"],["TSync5RLowBlocker"],["TSync5RHub"],["TSync5RSprings"],["TSync5RBalls"],["TSync5RKeys"],["TSync5RSleeve"],
	["TSync5RSnapRing"],["TSync5RHighBlocker"],["TIntermediateReverseNeedles"],["TIntermediateReverse","TSync5RHighDogs"],["TIntermediateReverseThrust"],
	["TIntermediateEndBearing","TIntermediateEndBearingInner","TIntermediateEndBearingRollers","TIntermediateEndBearingSeal"],["TIntermediateEndCirclip"],["TIntermediateShaftSnapRing"]]
## Views with one shaft in rows: order, fixed parts, rows, gap and row pitch in mm.
const ROWS := {"TInputView":[INPUT,INPUT_SHAFT,1,19.0,128.0],"TOutputView":[OUTPUT,OUTPUT_SHAFT,2,17.0,146.0]}
## Views that keep both stacks on their axes and only draw them apart.
const LINES := ["TPair","GearTrain","Synchros","TReverseView"]
const LINE_GAP := {"TInput":13.0,"TIntermediate":8.0}
## Sideways travel of each stack in mm, along the line between the two axes.
const APART := {"TInput":Vector3(0,34,-24),"TIntermediate":Vector3(0,-52,38),"TReverseIdler":Vector3(0,-70,-52)}
## The idler leaves its shaft towards the clutch, away from the retainer.
const IDLER_STEP := {"TReverseIdler":-46.0,"TReverseIdlerNeedles":-74.0,"TReverseIdlerRetainer":22.0}


## Offsets of every node, in metres. Row views: [clear of the shaft, place in
## the row]. Line views: [aside, along the axis].
static func plan(view: String, meshes: Array[MeshInstance3D]) -> Dictionary:
	var out := {}
	var nodes := {}
	for mi in meshes: nodes[String(mi.name)] = mi
	if ROWS.has(view):
		var spec: Array = ROWS[view]
		var shaft := _span(nodes,spec[1])
		if shaft==Vector2.ZERO: return out
		var gap: float = spec[3]*.001
		var widths := PackedFloat32Array()
		var total := 0.0
		for unit: Array in spec[0]:
			var s := _span(nodes,unit)
			widths.append(s.y-s.x)
			total += s.y-s.x+gap
		var line := shaft.y+gap
		var row := 1
		var used := 0.0
		var begin := {}
		for i in spec[0].size():
			var s := _span(nodes,spec[0][i])
			if row<spec[2] and used+widths[i]*.5>total*row/spec[2]:
				row += 1
			# Each row starts under the front end of the shaft.
			if not begin.has(row): begin[row] = used
			var start: float = used-begin[row]
			for id: String in spec[0][i]:
				if nodes.has(id): out[id] = [X*(line-s.x),Vector3(shaft.x+start-s.x,-row*spec[4]*.001,0)]
			line += widths[i]+gap*.5
			used += widths[i]+gap
		for id: String in INPUT_FRONT:
			if view=="TInputView" and nodes.has(id): out[id] = [-X*.135,-X*.135]
		for id: String in spec[1]:
			if nodes.has(id): out[id] = [Vector3.ZERO,Vector3.ZERO]
	elif view in LINES:
		# Draw the two stacks and the reverse idler apart first, so no part of
		# one passes through the other while they spread along their axes.
		for spec: Array in [[INPUT,"TInput",INPUT_FRONT,INPUT_SHAFT],[OUTPUT,"TIntermediate",[],OUTPUT_SHAFT]]:
			var aside: Vector3 = APART[spec[1]]*.001
			var step := 0
			for unit: Array in spec[0]:
				if unit.any(func(id): return nodes.has(id)): step += 1
				for id: String in unit:
					if nodes.has(id): out[id] = [aside,X*step*LINE_GAP[spec[1]]*.001]
			for id: String in spec[2]:
				if nodes.has(id): out[id] = [aside,-X*.03]
			for id: String in spec[3]:
				if nodes.has(id): out[id] = [aside,Vector3.ZERO]
		for id: String in nodes:
			if id.begins_with("TReverseIdler"):
				out[id] = [APART["TReverseIdler"]*.001,X*IDLER_STEP.get(id,0.0)*.001]
	return out


static func _span(nodes: Dictionary, unit: Array) -> Vector2:
	var out := Vector2(INF,-INF)
	for id: String in unit:
		if not nodes.has(id): continue
		var box: AABB = nodes[id].mesh.get_aabb()
		out.x = minf(out.x,box.position.x)
		out.y = maxf(out.y,box.end.x)
	return out if out.x<INF else Vector2.ZERO


## Row views: first off the end of the shaft, then down and back under it.
static func offset(view: String, entry: Array, t: float) -> Vector3:
	var clear: Vector3 = entry[0]
	var place: Vector3 = entry[1]
	if view in LINES: return clear*smoothstep(0,.35,t)+place*smoothstep(.3,1,t)
	if clear==place: return clear*smoothstep(0,1,t)
	return X*lerpf(clear.x*smoothstep(0,.5,t),place.x,smoothstep(.66,1,t))+Vector3(0,place.y,place.z)*smoothstep(.48,.74,t)
