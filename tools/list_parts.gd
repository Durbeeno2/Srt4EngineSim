## Writes PART_NUMBERS.md from the model and its catalog table, so the
## document cannot drift from what Inspect shows.
## godot --headless --path . --script res://tools/list_parts.gd -- PART_NUMBERS.md
extends SceneTree

const Catalog := preload("res://scripts/parts/part_catalog.gd")
const PartName := preload("res://scripts/ui/part_name.gd")
const Hardware := preload("res://scripts/parts/fastener_guide.gd")
const Lines := preload("res://scripts/sim/hose_lines.gd")
const TITLES := {"block":"Block, bottom end and lubrication","head":"Cylinder head and coolant outlet","covers":"Covers, ignition and ventilation","cams":"Camshafts","valvetrain":"Valvetrain",
	"rotating":"Crankshaft, rods and pistons","belt":"Belt drives, generator, steering pump, water pump","intake":"Intake, throttle and fuel rail","exhaust":"Exhaust manifold and pipe","turbo":"Turbocharger",
	"shields":"Heat shields","intercooler":"Charge air cooling","airbox":"Air cleaner","solenoids":"Boost control and purge","transmission":"T850 transaxle and clutch","axles":"Axles and intermediate shaft",
	"engine_mount":"Right engine mount and struts","trans_mount":"Left mount","ac_lines":"A/C lines","ac_cores":"Condenser, evaporator and drier","ac_compressor":"A/C compressor","heater":"Heater","fuel_line":"Fuel line",
	"radiator":"Radiator and fans","recovery":"Coolant bottle","sensors":"Oxygen, knock and oil sensors","wiring":"Battery, fuse box, controller and harness","collar":"Structural collar"}
const SOURCES := {"S":"store","D":"dealer","E":"dealer, by elimination","B":"book","F":"list"}


func _initialize() -> void: _go.call_deferred()


func _go() -> void:
	RenderingServer.render_loop_enabled = false
	var model: Node = load("res://scripts/engine_model.gd").new()
	root.add_child(model)
	await process_frame
	var groups := {}
	var counts := {}
	var screws := {}
	var index := RegEx.create_from_string("\\s+\\d+ / \\d+$")
	for mi: GeometryInstance3D in model.find_children("*","MeshInstance3D",true,false)+model.find_children("*","MultiMeshInstance3D",true,false):
		var id := String(mi.name)
		var pivot := String(mi.get_parent().name)
		var part := Catalog.find(id,pivot)
		if part.status==Catalog.REFERENCE: continue
		var group := _group(mi)
		var name := PartName.readable(id if not id.begins_with("@") else pivot)
		var tips := Hardware.tips(id) if Hardware.known(id) else PackedVector3Array()
		if Hardware.known(id) and tips.is_empty() and mi is MeshInstance3D: tips = Hardware.loose(mi.mesh)
		for tip in tips:
			var info := Hardware.at_hit(id,tip,tips)
			if info.has("title"): screws["%s|%s"%[index.sub(info.title,""),info.detail]] = screws.get("%s|%s"%[index.sub(info.title,""),info.detail],0)+1
		if (Hardware.Motor.SPECS.has(id) or Hardware.TRANS.has(id)) and not tips.is_empty(): name = index.sub(Hardware.at_hit(id,tips[0],tips).get("title",name),"")
		var number: String = part.number
		var state: String = {Catalog.OWN:SOURCES.get(part.source,""),Catalog.INSIDE:"%s, part of the %s"%[SOURCES.get(part.source,""),part.of],
			Catalog.HARNESS:"%s, part of the %s"%[SOURCES.get(part.source,"open"),part.of],Catalog.UNKNOWN:"open",Catalog.MISSING:"MISSING"}[part.status]
		counts[part.status] = counts.get(part.status,0)+1
		if not groups.has(group): groups[group] = {}
		groups[group]["%s|%s|%s"%[name,number,state]] = true
	var out := PackedStringArray()
	out.append("# Part names and factory numbers\n")
	out.append("Written by `tools/list_parts.gd` from the model itself. It lists what Inspect shows for every part of the 2004 SRT-4 engine bay and T850.\n")
	out.append("The 2004 service manual names the parts and gives sizes and torques, but it prints no part numbers. The numbers come from the Mopar parts catalog for the same car (2.4 turbo EDV, T850 DDR):\n")
	out.append("- **store**: official [Mopar parts store](https://store.mopar.com/), 2004 SRT-4 pages\n- **dealer**: [dealer catalog pages](https://www.moparpartsgiant.com/2004-dodge-neon-parts.html) for the 2004 Neon\n- **book**: 2004 PL parts book plates and labelled photos of factory parts\n- **list**: owners' lists and listings, the weakest source\n- **open**: no source confirms a number yet\n")
	out.append("A part inside an assembly shows the number of the assembly. Plugs, leads and splices show the harness they belong to. The catalog lists two front body harnesses for this car, so both numbers are shown.\n")
	out.append("| | Pieces |\n|---|---|\n| Own number | %d |\n| Number of the assembly | %d |\n| Wiring harness | %d |\n| Open | %d |\n"%[counts.get(Catalog.OWN,0),counts.get(Catalog.INSIDE,0),counts.get(Catalog.HARNESS,0),counts.get(Catalog.UNKNOWN,0)])
	for group in TITLES:
		if not groups.has(group): continue
		out.append("## %s\n"%TITLES[group])
		out.append("| Part | Number | Source |\n|---|---|---|")
		var rows: Array = groups[group].keys()
		# A label or a blade has the name of the part that it sits on. Once is enough.
		rows = rows.filter(func(r: String) -> bool:
			var c := r.split("|")
			return not (", part of the" in c[2] and groups[group].has("%s|%s|%s"%[c[0],c[1],c[2].get_slice(",",0)])))
		rows.sort_custom(func(a: String,b: String) -> bool: return a.naturalnocasecmp_to(b)<0)
		for row: String in rows:
			var c := row.split("|")
			out.append("| %s | %s | %s |"%[c[0],c[1] if c[1] else "–",c[2]])
		out.append("")
	out.append("## Screws, studs, nuts and clamps\n")
	out.append("Sizes and torques are from the 2004 service manual (PL page) and the catalog. A size that neither prints is named as such.\n")
	out.append("| Fastener | Details |\n|---|---|")
	var list: Array = screws.keys()
	list.sort_custom(func(a: String,b: String) -> bool: return a.naturalnocasecmp_to(b)<0)
	for row: String in list: out.append("| %s | %s |"%[row.get_slice("|",0),row.get_slice("|",1)])
	out.append("")
	var args := OS.get_cmdline_user_args()
	var file := FileAccess.open("res://"+args[0],FileAccess.WRITE)
	file.store_string("\n".join(out).strip_edges()+"\n")
	file.close()
	for g in groups: if not TITLES.has(g): print("no title for ",g)
	print("LIST ",counts," missing ",counts.get(Catalog.MISSING,0))
	quit()


func _group(node: Node) -> String:
	while node.get_parent() and String(node.get_parent().name)!="Factory": node = node.get_parent()
	return String(node.name)
