## Startup is a separate layer in launch.tscn. It owns all transient UI,
## including the mipmapped screen copy, and is freed when the reveal ends.
extends CanvasLayer

const Face := preload("res://scripts/ui/ignition_face.gd")
var art := Face.new()
var start := Button.new()
var glass := ColorRect.new()
var opening := false
var updater: Button
var idle_volume: float
@onready var main := get_parent()
@onready var sim := $"../EngineSim" as EngineSim
@onready var audio := $"../EngineAudio" as EngineAudio
@onready var camera := $"../Camera3D" as OrbitCamera
@onready var hud := $"../UI" as Hud


func _ready() -> void:
	# A separate Windows launcher owns the desktop host and its tray icon.
	if OS.has_feature("windows") and "--srt-wallpaper" in OS.get_cmdline_user_args():
		main.add_child.call_deferred(preload("res://scripts/ui/wallpaper.gd").new())
		hud.hide()
		audio.set_process(false)
		hide()
		queue_free()
		return
	main.set_process(false)
	sim.set_process(false)
	sim.step_crank(0)
	$"../EngineModel".apply_state(sim.state)
	camera.set_process_input(false)
	camera.set_process_unhandled_input(false)
	hud.hide()
	hud.set_process_input(false)
	audio.set_process(false)
	idle_volume = audio.volume_db
	audio.volume_db = -60
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D backdrop : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float cover = 1.0;
void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.);
	float r = length(p);
	float level = clamp(log2(0.011 / SCREEN_PIXEL_SIZE.y), 2.0, 5.0);
	vec3 shot = textureLod(backdrop,SCREEN_UV,level*cover).rgb;
	vec3 tint = mix(vec3(0.034,0.065,0.11),vec3(0.012,0.019,0.04),smoothstep(0.28,1.15,r));
	float shade = 0.65 + 0.22*(1.0-smoothstep(0.12,0.5,r)) + 0.25*smoothstep(0.55,1.15,r);
	vec3 panel = mix(shot,tint,shade);
	panel += vec3(0.12,0.017,0.006)*exp(-24.0*length(p*vec2(0.32,1.0)));
	COLOR = vec4(mix(shot,panel,cover),1.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("cover",1.0)
	glass.material = mat
	glass.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(glass)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start.name = "StartEngine"
	start.accessibility_name = "Start engine"
	start.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","pressed","hover","focus","disabled","hover_pressed"]:
		start.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	add_child(start)
	start.pressed.connect(_ignite)
	for change in [start.mouse_entered,start.mouse_exited,start.button_down,start.button_up,start.focus_entered,start.focus_exited]:
		change.connect(_feedback)
	if OS.has_feature("release") and not OS.has_feature("editor"):
		updater = preload("res://scripts/ui/update_check.gd").new()
		add_child(updater)
	art.resized.connect(_layout)
	_layout()


func _layout() -> void:
	art.pivot_offset = art.size/2
	start.size = Face.BUTTON_SIZE*minf(art.size.y/1080.0,art.size.x/1160.0)
	start.position = (art.size-start.size)/2
	art.queue_redraw()


func _feedback() -> void:
	art.lit = start.is_hovered() or start.has_focus()
	art.pressed = start.button_pressed
	art.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F,KEY_F11]:
		InputProfile.toggle_fullscreen(get_window())
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_ignite()


func _ignite() -> void:
	if opening: return
	if updater != null:
		if updater.get("busy"): return
		updater.hide()
	opening = true
	start.disabled = true
	sim.set_process(true)
	main.set_process(true)
	audio.set_process(true)
	var panel := hud.get_node("HudRoot") as Control
	panel.modulate.a = 0
	hud.show()
	# Keep the glass above the controls until the transition has ended.
	var reveal := create_tween().set_parallel()
	reveal.tween_property(art,"sweep",1.0,0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reveal.tween_property(art,"modulate:a",0.0,0.32).set_delay(0.19)
	reveal.tween_property(art,"scale",Vector2.ONE*1.09,0.42).set_delay(0.12)
	reveal.tween_method(_set_cover,1.0,0.0,0.57).set_delay(0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_property(audio,"volume_db",idle_volume,0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reveal.tween_property(panel,"modulate:a",1.0,0.22).set_delay(0.52)
	reveal.chain().tween_callback(_release)


func _set_cover(value: float) -> void:
	(glass.material as ShaderMaterial).set_shader_parameter("cover",value)


func _release() -> void:
	camera.set_process_input(true)
	camera.set_process_unhandled_input(true)
	hud.set_process_input(true)
	queue_free()
