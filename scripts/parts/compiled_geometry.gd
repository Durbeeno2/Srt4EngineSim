## Immutable geometry only. tools/bake_android.gd runs these same builders in
## a clean export tree. The live model still creates its pivots and materials.
extends RefCounted

const DIR := "res://assets/compiled/"
static var baking := false
static var enabled := OS.has_feature("android") or "--use-bake" in OS.get_cmdline_user_args()
static var written := 0
static var hits := 0
static var failed := false

static func _get_part(key: String, build: Callable) -> Variant:
	var path := DIR + key + ".res"
	if enabled and not baking and ResourceLoader.exists(path):
		var data := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if data and data.has_meta("geometry"):
			hits += 1
			if MeshKit.loading_draw.is_valid(): MeshKit.loading_draw.call()
			return data.get_meta("geometry")
	var value: Variant = build.call()
	if baking:
		var data := Resource.new()
		data.set_meta("geometry", value)
		if ResourceSaver.save(data, path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("Could not compile " + key)
			failed = true
		written += 1
	return value

static func mesh(key: String, build: Callable) -> ArrayMesh:
	return _get_part(key, build)

static func parts(key: String, build: Callable) -> Dictionary:
	return _get_part(key, build)


## These builders emit a small tree of plain pivots and mesh instances.
## Store only immutable mesh data, the original finish and service metadata.
## Material instances must come from EngineMaterial so cutaway, visibility
## changes, and x-ray toggles still use the live shader cache.
const FINISH:=["albedo","metallic","roughness","cuttable","grain","head_relief"]


static func _describe(node:Node3D) -> Dictionary:
	var item:={"id":node.name,"xf":node.transform,"on":node.visible,"tags":{},"children":[]}
	if node.get_script()!=null or node.get_class() not in ["Node3D","MeshInstance3D"]:
		failed=true
		push_error("Cannot compile active component "+String(node.name))
	for tag in node.get_meta_list():
		if tag!=&"opaque_mat": item.tags[tag]=node.get_meta(tag)
	if node is MeshInstance3D:
		var material:=node.material_override as ShaderMaterial
		if not material or node.get_meta("opaque_mat",null)!=material:
			failed=true
			push_error("Unsupported material on "+String(node.name))
			return item
		item.mesh=node.mesh
		item.finish=[]
		for param in FINISH: item.finish.append(material.get_shader_parameter(param))
		item.cast=node.cast_shadow
		item.layers=node.layers
		item.lod=node.lod_bias
		item.box=node.custom_aabb
	for child in node.get_children(): item.children.append(_describe(child))
	return item


static func _install(parent:Node3D,item:Dictionary) -> void:
	var node:Node3D
	if item.has("mesh"):
		var mi:=MeshInstance3D.new()
		mi.mesh=item.mesh
		var p:Array=item.finish
		mi.material_override=EngineMaterial.make(p[0],p[1],p[2],p[3],p[4],p[5])
		mi.set_meta("opaque_mat",mi.material_override)
		mi.cast_shadow=item.cast
		mi.layers=item.layers
		mi.lod_bias=item.lod
		mi.custom_aabb=item.box
		node=mi
	else: node=Node3D.new()
	node.name=item.id
	node.transform=item.xf
	node.visible=item.on
	for tag in item.tags: node.set_meta(tag,item.tags[tag])
	parent.add_child(node)
	for record in item.children: _install(node,record)


static func install(key:String,parent:Node3D,build:Callable) -> void:
	var count:=parent.get_child_count()
	var pieces:Array=_get_part(key,func() -> Array:
		build.call(parent)
		var descriptions:=[]
		if baking:
			for i in range(count,parent.get_child_count()):
				descriptions.append(_describe(parent.get_child(i)))
		return descriptions)
	if parent.get_child_count()==count:
		for item in pieces: _install(parent,item)
