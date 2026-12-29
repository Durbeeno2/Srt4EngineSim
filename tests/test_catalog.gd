## Names and factory numbers of everything that can be tapped in Inspect.
## godot --headless --path . --script res://tests/test_catalog.gd
extends SceneTree

const Catalog := preload("res://scripts/parts/part_catalog.gd")
const PartName := preload("res://scripts/ui/part_name.gd")

var checks := 0
var failed := 0


func ok(what:String,good:bool,detail:="") -> void:
	checks+=1
	if good: return
	failed+=1
	print("FAIL ",what,": ",detail)


func _init() -> void: _run.call_deferred()


## The table entry that decides about a node, as Catalog.find picks it.
func _deciding(node:String) -> String:
	var best := ""
	for table:Array in [Catalog.ROWS.keys(),Catalog.OPEN]:
		for key:String in table:
			if key.length()>best.length() and node.begins_with(key): best=key
	return best


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var model: Node = load("res://scripts/engine_model.gd").new()
	root.add_child(model)
	await process_frame
	var used := {}
	var pivots := {}
	var harness := {}
	var tidy := RegEx.create_from_string("^([A-Z]|\\d(st|nd|rd|th|-[\\dR]) )[A-Za-z0-9₂/&'’().,°-]*( [A-Za-z0-9₂/&'’().,°-]+)*$")
	var glued := RegEx.create_from_string("[a-z][A-Z]|_|  |\\d[a-z]{3,}")
	var nodes := 0
	for mi:Node in model.find_children("*","MeshInstance3D",true,false)+model.find_children("*","MultiMeshInstance3D",true,false):
		var id := String(mi.name)
		var pivot := String(mi.get_parent().name)
		var part := Catalog.find(id,pivot)
		nodes+=1
		ok("a number, or an honest gap, for "+id,part.status!=Catalog.MISSING,"under "+pivot)
		if part.status==Catalog.REFERENCE: continue
		var name := PartName.readable(id if not id.begins_with("@") else pivot)
		var shown := name.replace("T850","").replace("PowerTech","").replace("mm","").strip_edges()
		ok("readable name for "+id,name.length()>2 and tidy.search(name)!=null and glued.search(shown)==null,name)
		if part.status==Catalog.HARNESS: harness[id]=true
		elif id.begins_with("@") or Catalog.PIVOTS.has(pivot):
			for key:String in Catalog.PIVOTS:
				if pivot==key or pivot.rstrip("0123456789")==key or key in ["Follower","Spring"] and pivot.begins_with(key): pivots[key]=true
		used[_deciding(id)]=true
		used[_deciding(pivot)]=true
		var line := Catalog.line(id,pivot)
		ok("inspection card line for "+id,line.length()>8,line)
	for key:String in Catalog.ROWS: ok("table row in use",used.has(key),key)
	for key:String in Catalog.OPEN: ok("open entry in use",used.has(key),key)
	for key:String in Catalog.PIVOTS: ok("pivot in use",pivots.has(key),key)
	# Mopar numbers have seven or eight figures and up to two letters for the revision.
	var number := RegEx.create_from_string("^(R|RL|P|J)?\\d{6,8}[A-Z]{0,2}$|^ATM\\d{2}$")
	for table:Dictionary in [Catalog.ROWS,Catalog.PIVOTS]:
		for key:String in table:
			var row:Array = table[key]
			var good:bool = row.size() in [2,3] and row[1] in ["S","D","E","B","F"]
			for one in String(row[0]).split(" / "): good=good and number.search(one)!=null
			ok("well-formed number",good,"%s %s"%[key,row])
			ok("not open and numbered at once",key not in Catalog.OPEN,key)
	for sold:String in Catalog.WIRING:
		for one in sold.get_slice("|",0).split(" / ",false): ok("well-formed harness number",number.search(one)!=null,one)
		for key:String in Catalog.WIRING[sold]: ok("harness entry in use",harness.keys().any(func(id:String) -> bool: return id.begins_with(key)),key)
	print("%d meshes, %d harness pieces"%[nodes,harness.size()])
	print("Catalog %d checks, %d failures"%[checks,failed])
	model.free()
	quit(1 if failed else 0)
