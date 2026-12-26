## Readable names for parts that have no written label, made from their node names.
## "TSync34HighBlocker" becomes "4th gear blocker ring" and "PSReturnHose" becomes
## "Power steering return hose".
extends RefCounted

const WORDS := {
	"AC":"A/C", "PS":"power steering", "O":"O-ring", "Trans":"transaxle", "Diff":"differential", "Bell":"bellhousing",
	"MAP":"MAP sensor", "IAT":"IAT sensor", "VSS":"speed sensor", "ID":"ID", "PCM":"PCM", "PCV":"PCV", "TIP":"TIP",
	"T":"", "Pair":"line pair", "Land":"seat", "Thrust":"thrust washer"
}
const EXACT := {
	"CamCore":"Camshaft", "OilPumpInner":"Oil pump inner rotor", "OilPumpOuter":"Oil pump outer rotor",
	"Moulding":"Fuel injector", "NozzleAndPins":"Fuel injector", "BandAndInletSeal":"Fuel injector upper seal", "LowerSeal":"Fuel injector lower seal",
	"ACHousing":"A/C compressor", "ACDetail":"A/C compressor", "GeneratorHousing":"Generator", "GeneratorDetail":"Generator",
	"ACLowSwitch":"A/C low-pressure switch", "ACLowSocket":"A/C low-pressure switch socket",
	"T850BellID":"Transaxle ID tag", "T850BellIDInk":"Transaxle ID tag",
	"T850BellHoles":"T850 bellhousing", "T850BellPockets":"T850 bellhousing", "T850BellFloors":"T850 bellhousing",
	"T850ForkPlug":"Clutch fork inspection plug", "T850SplitFace":"T850 case sealing face",
	"T850ReverseSwitch":"Reverse light switch", "T850ReverseLead":"Reverse light switch lead",
	"T850ReversePlug":"Reverse light switch plug", "T850ReversePins":"Reverse light switch terminals",
	"TIntermediateReverse":"Intermediate reverse gear", "TIntermediateReverseThrust":"Intermediate reverse gear thrust washer",
	"FinalRing":"Differential ring gear", "CarrierFlange":"Quaife body", "CarrierSmall":"Quaife body", "BodyDowel":"Quaife body dowel",
	"CenterBlock":"Quaife center block", "SpeedDrive":"Speed sensor drive gear"
}
const GEARS := {"1":"1st gear", "2":"2nd gear", "3":"3rd gear", "4":"4th gear", "5":"5th gear", "R":"reverse"}
const SYNC := {
	"Blocker":"blocker ring", "Dogs":"dog teeth", "Reactor":"reactor ring", "FrictionCone":"friction cone",
	"Hub":"synchronizer hub", "Sleeve":"synchronizer sleeve", "SnapRing":"synchronizer snap ring",
	"Keys":"synchronizer keys", "Springs":"synchronizer springs", "Balls":"synchronizer balls"
}
const FORKS := {
	"Fork":"shift fork", "Shoes":"shift fork pads", "Needles":"shift fork needle bearing",
	"ShiftLinks":"shift links", "ShiftRail":"shift rail", "RailClip":"shift rail clip"
}
const VALVES := {"Valve":"valve", "Spring":"valve spring", "Lash":"lash adjuster", "Follower":"cam follower"}
## Numbered pieces, counted from one.
const NUMBERED := {
	"Forging":"Connecting rod %d", "RodShell":"Rod bearing shells %d", "Clip":"Injector clip %d",
	"Plug":"Injector plug %d", "PlugLock":"Injector plug lock %d", "PlugPins":"Injector plug terminals %d", "PlugBoot":"Injector plug boot %d",
	"PlugMetal":"Spark plug %d", "PlugCeramic":"Spark plug %d"
}
## Pieces inside the differential. Some node names count from zero or use -1 for the right side.
const PAIRED := {"Sun":"sun gear", "SpringCup":"spring cup", "TaperCone":"taper bearing cone", "TaperRace":"taper bearing cup", "TaperRollers":"taper bearing rollers"}
const COUNTED := {"LeftPlanet":"Left helical pinion %d", "RightPlanet":"Right helical pinion %d", "Belleville":"Belleville washer %d"}


static func readable(node: String) -> String:
	if EXACT.has(node): return EXACT[node]
	var m := _match("^TSync(\\d)(\\d|R)(Low|High)?(\\w+)$", node)
	if m and SYNC.has(m.get_string(4)):
		# Low faces the first gear of the pair and High faces the second.
		var side := m.get_string(3)
		var gear: String = GEARS[m.get_string(1 if side=="Low" else 2)] if side else m.get_string(1)+"-"+m.get_string(2)
		return _sentence(gear+" "+SYNC[m.get_string(4)])
	m = _match("^(Fork|Shoes|Needles|ShiftLinks|ShiftRail|RailClip)(\\d)(\\d|R)$", node)
	if m:
		# One rail carries both the 1-2 and the 5-R fork.
		var pair := "1-2 and 5-R" if node.ends_with("15") else m.get_string(2)+"-"+m.get_string(3)
		return pair+" "+FORKS[m.get_string(1)]
	m = _match("^(Valve|Spring|Lash|Follower)(\\d)(I|E)\\d$", node)
	if m: return "Cylinder %s %s %s" % [m.get_string(2), "intake" if m.get_string(3)=="I" else "exhaust", VALVES[m.get_string(1)]]
	m = _match("^([A-Za-z]+?)(-?\\d)$", node)
	if m:
		var part := m.get_string(1)
		var number := int(m.get_string(2))
		if NUMBERED.has(part): return NUMBERED[part] % number
		if COUNTED.has(part): return COUNTED[part] % (number+1)
		if PAIRED.has(part): return ("Left " if number>0 else "Right ")+PAIRED[part]
	return _words(node)


static func _words(node: String) -> String:
	var words := PackedStringArray()
	# Lower-case endings follow the acronym in names such as T850VSSseal.
	var rest := node.replace("VSS", "VSS_")
	if rest.begins_with("T850"):
		words.append("T850")
		rest = rest.substr(4)
	var rx := RegEx.create_from_string("[A-Z]+(?![a-z])|[A-Z][a-z]*|[a-z]+|\\d+")
	for piece in rx.search_all(rest):
		var word := piece.get_string()
		if WORDS.has(word): word = WORDS[word]
		elif word.length()>1 or word==word.to_lower(): word = word.to_lower()
		# "O-ring" and "sensor" may already end with the next word.
		if word and (words.is_empty() or not words[-1].ends_with(word)): words.append(word)
	if words.size()>1 and words[-2]=="bearing" and words[-1] in ["inner","outer"]: words.append("race")
	return _sentence(" ".join(words))


static func _match(pattern: String, text: String) -> RegExMatch:
	return RegEx.create_from_string(pattern).search(text)


static func _sentence(text: String) -> String:
	return text.left(1).to_upper()+text.substr(1)
