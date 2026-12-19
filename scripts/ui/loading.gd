## Draw between procedural assembly batches. Godot keeps
## render resources and script initialization on the main thread throughout.
extends Node

const SCENE := "res://scripts/ui/ignition.tscn"
const Face = preload("res://scripts/ui/ignition_face.gd")
var panel := CanvasLayer.new()
var art := Face.new()
var steps: Array[Callable] = []
var pointer := Node2D.new()
var last_draw := 0
var dial_frames := 0
var app: Node
var started: int

func _ready() -> void:
	panel.layer = 30
	add_child(panel)
	var bg := ColorRect.new()
	bg.color = Color("#08111e")
	panel.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.loading = true
	panel.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.add_child(pointer)
	started = Time.get_ticks_msec()

# Unequal throttle blips with a quicker rise and a longer coast back to idle.
# Time comes from the clock so startup never waits for an animation cycle.
func _rpm(t: float) -> float:
	var rpm := 900.0 + 26.0*sin(18.0*t)
	for pulse in [Vector3(.04, .33, 3300), Vector3(.81, .39, 4700), Vector3(2.16, .29, 2560), Vector3(2.76, .47, 5210)]:
		var age := fmod(t-pulse.x+4.52,4.52)
		rpm += pulse.z*smoothstep(0.0,pulse.y,age)*exp(-maxf(0.0,age-pulse.y)*3.7)
	return minf(rpm,6400.0)

func _draw_dial() -> void:
	var now := Time.get_ticks_msec()
	var angle := deg_to_rad(151 + 238*_rpm((now-started)*.001)/8000.0)
	var item := pointer.get_canvas_item()
	var scale := minf(art.size.y/1080.0,art.size.x/1160.0)
	RenderingServer.canvas_item_set_transform(item, Transform2D(0.0,Vector2.ONE*scale,0.0,art.size*.5))
	RenderingServer.canvas_item_clear(item)
	var path := PackedVector2Array()
	for i in 64:
		path.append(Vector2.from_angle(lerpf(deg_to_rad(151),angle,i/63.0))*464)
	RenderingServer.canvas_item_add_polyline(item,path,PackedColorArray([Color("#ff6532")]),6,true)
	var tip := Vector2.from_angle(angle)
	var wing := tip.orthogonal()*7
	RenderingServer.canvas_item_add_polygon(item,PackedVector2Array([tip*466,tip*350+wing,tip*350-wing]),PackedColorArray([Color("#ff4927")]))
	RenderingServer.canvas_item_add_line(item,tip*453,tip*362,Color("#ffdfbc"),2.5,true)
	last_draw = now
	dial_frames += 1


func _refresh() -> void:
	# Some casting builders run longer than one frame. Submit the dial
	# directly at a bounded cadence without reentering scene processing.
	if Time.get_ticks_msec()-last_draw<32: return
	_draw_dial()
	if DisplayServer.get_name()!="headless": RenderingServer.force_draw()


func _process(_delta: float) -> void:
	_draw_dial()
	if not steps.is_empty():
		MeshKit.loading_draw = _refresh
		var build: Callable = steps.pop_front()
		build.call()
		MeshKit.loading_draw = Callable()
		if steps.is_empty(): _present()
	else:
		var scene := load(SCENE) as PackedScene
		if not scene:
			_fail()
			return
		app = scene.instantiate()
		steps = app.get_node("EngineModel").geometry_steps()

func _present() -> void:
	if OS.is_debug_build() and OS.has_feature("android"):
		var count := preload("res://scripts/parts/compiled_geometry.gd").hits
		print("Engine geometry ready in %d ms (%d compiled groups)" % [Time.get_ticks_msec()-started, count])
	set_process(false)
	add_child(app)
	panel.queue_free()

func _fail() -> void:
	set_process(false)
	art.hide()
	var notice := Label.new()
	notice.text = "Unable to load the engine. Restart the simulator."
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	push_error("Unable to load "+SCENE)

func _exit_tree() -> void:
	steps.clear()
	if is_instance_valid(app) and not app.get_parent(): app.free()
