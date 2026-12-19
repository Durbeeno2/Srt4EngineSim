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
