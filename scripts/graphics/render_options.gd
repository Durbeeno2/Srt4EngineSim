## Per-session settings. Begin each normal launch on the safe renderer so
## a driver failure cannot leave the app stuck in an incompatible mode.
extends Node

const FSR = preload("res://scripts/graphics/fsr.gd")
const Ray = preload("res://scripts/graphics/ray_lighting.gd")
var _dlss: Button
var _old_msaa := Viewport.MSAA_DISABLED
var _old_taa := false
var _environment: Environment
var _film: Button
var _model: EngineModel

var _window: Window
var _scale: Button
var _fsr: Button
var _trace: Button
var _hdr: Button
var _status: Label
var _ray
var _native_fsr := false
var _old_scale := 1.0
var _old_mode := Viewport.SCALING_3D_MODE_BILINEAR
var _old_sharpness := 0.2
var _time := 0.0
var _failure := ""
var _driver := ""
var _hdr_requested := false


func _button(hud, parent: Control, id: String, title: String, toggle := true) -> Button:
	var b := Button.new()
	b.name = id
	b.text = title
	hud._style_button(b,true)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.toggle_mode = toggle
	parent.add_child(b)
	return b


func build(hud, panel: VBoxContainer, scale_button: Button) -> void:
	_window = get_window()
	_scale = scale_button
	_driver = RenderingServer.get_current_rendering_driver_name()
	_native_fsr = RenderingServer.get_current_rendering_method()=="forward_plus"
	var gpu := RenderingServer.get_video_adapter_name()
	var device: Label = hud._label(gpu if not gpu.is_empty() else "No GPU detected",hud.TEXT,16)
	device.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(device)
	var row := HBoxContainer.new()
	panel.add_child(row)
	_fsr = _button(hud,row,"ToggleFSR","FSR 1")
	_fsr.disabled = RenderingServer.get_rendering_device()==null or not (_native_fsr or FSR.is_supported())
	_fsr.toggled.connect(_toggle_fsr)
	_trace = _button(hud,row,"ToggleRayTracing","RAY TRACING")
	_model = hud.get_node_or_null("../EngineModel") as EngineModel
	var studio := hud.get_node_or_null("../StudioEnv") as Node
	_trace.disabled = not Ray.supported()
	# A phone only lists what it can use. A computer says what is missing.
	if InputProfile.touch():
		_trace.visible = not _trace.disabled
		_fsr.visible = not _fsr.disabled
		row.visible = _trace.visible or _fsr.visible
	_trace.toggled.connect(_toggle_ray.bind(hud))
	if studio and studio.get_child_count()>0 and studio.get_child(0) is WorldEnvironment:
		_environment = (studio.get_child(0) as WorldEnvironment).environment
		_film = _button(hud,panel,"ToneMap","TONE MAP · FILMIC")
		_film.toggled.connect(_tone_map)
	var windows := OS.get_name()=="Windows"
	if windows and _native_fsr and dlss_supported():
		_dlss = _button(hud,panel,"ToggleDLSS","DLSS QUALITY")
		_dlss.toggled.connect(_toggle_dlss)
	if windows and _driver=="vulkan":
		var switch := _button(hud,panel,"StartHDR","TRY HDR DISPLAY…",false)
		switch.pressed.connect(_confirm_driver.bind(true))
	elif (windows and _driver=="d3d12") or (not windows and DisplayServer.window_is_hdr_output_supported()):
		_hdr = _button(hud,panel,"ToggleHDR","HDR DISPLAY")
		_hdr.toggled.connect(_toggle_hdr)
		if windows:
			var switch := _button(hud,panel,"StartVulkan","RETURN TO VULKAN…",false)
			switch.pressed.connect(_confirm_driver.bind(false))
	_status = hud._label("",hud.TEXT,16)
	_status.name = "GraphicsStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_status)
	if _hdr and "--srt-hdr" in OS.get_cmdline_user_args() and DisplayServer.window_is_hdr_output_supported():
		_hdr.button_pressed = true
	_refresh()


# NVIDIA-RTX/godot exposes Streamline as an engine singleton. Query
# the native capability before using its viewport enum. Never infer DLSS
# from the GPU name or substitute a different scaling algorithm.
static func dlss_supported() -> bool:
	if not Engine.has_singleton("Streamline") or not ClassDB.class_has_integer_constant("Viewport","SCALING_3D_MODE_DLSS"):
		return false
	var sl := Engine.get_singleton("Streamline")
	if not sl.has_method("get_capability") or not ClassDB.class_has_integer_constant("Streamline","STREAMLINE_CAPABILITY_DLSS"):
		return false
	return bool(sl.call("get_capability",ClassDB.class_get_integer_constant("Streamline","STREAMLINE_CAPABILITY_DLSS")))


func _tone_map(on: bool) -> void:
	_environment.tonemap_mode = Environment.TONE_MAPPER_AGX if on else Environment.TONE_MAPPER_FILMIC
	_film.text = "TONE MAP · AGX" if on else "TONE MAP · FILMIC"


func _toggle_dlss(on: bool) -> void:
	if on:
		if not dlss_supported():
			_dlss.set_pressed_no_signal(false)
			_dlss.disabled = true
			return
		if _fsr.button_pressed: _fsr.button_pressed = false
		_old_scale = _window.scaling_3d_scale
		_old_mode = _window.scaling_3d_mode
		_old_msaa = _window.msaa_3d
		_old_taa = _window.use_taa
		_window.use_taa = false
		_window.msaa_3d = Viewport.MSAA_DISABLED
		var mode := ClassDB.class_get_integer_constant("Viewport","SCALING_3D_MODE_DLSS")
		_window.set("scaling_3d_mode",mode)
		_window.scaling_3d_scale = 2.0/3.0
		if _window.scaling_3d_mode != mode:
			_dlss.set_pressed_no_signal(false)
			_toggle_dlss(false)
			return
	else:
		_window.scaling_3d_mode = _old_mode
		_window.scaling_3d_scale = _old_scale
		_window.msaa_3d = _old_msaa
		_window.use_taa = _old_taa
	_scale.disabled = on
	_scale.text = "3D 67%" if on else ("3D 75%" if _scale.button_pressed else "3D 100%")
	_refresh()


func _toggle_fsr(on: bool) -> void:
	if on and _dlss and _dlss.button_pressed: _dlss.button_pressed = false
	if _native_fsr:
		if on:
			_old_scale = _window.scaling_3d_scale
			_old_mode = _window.scaling_3d_mode
			_old_sharpness = _window.fsr_sharpness
		_window.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if on else _old_mode
		_window.scaling_3d_scale = 2.0/3.0 if on else _old_scale
		_window.fsr_sharpness = .25 if on else _old_sharpness
	else:
		_fsr.set_pressed_no_signal(FSR.set_enabled(_window,on))
	_scale.disabled = _fsr.button_pressed
	if _scale.disabled: _scale.text = "3D 67%"
	else: _scale.text = "3D 75%" if _scale.button_pressed else "3D 100%"
	_refresh()


func _toggle_ray(on: bool, hud) -> void:
	if on and not _ray:
		_ray = Ray.new()
		add_child(_ray)
		_ray.failed.connect(_ray_failed)
		_ray.setup(hud.model,hud.get_node("../StudioEnv"))
	if _ray and _failure.is_empty():
		_ray.set_active(on)
	_refresh()


func _ray_failed(reason: String) -> void:
	_failure = reason
	_trace.set_pressed_no_signal(false)
	_trace.disabled = true
	_refresh()


func _toggle_hdr(on: bool) -> void:
	_hdr_requested = on and DisplayServer.window_is_hdr_output_supported()
	if not _native_fsr:
		if _hdr_requested and _fsr.button_pressed: _fsr.button_pressed = false
		_fsr.disabled = _hdr_requested or not FSR.is_supported()
	if _hdr_requested: _window.use_hdr_2d = true
	_window.hdr_output_requested = _hdr_requested
	if not _hdr_requested: _window.use_hdr_2d = false
	_hdr.set_pressed_no_signal(_hdr_requested)
	_refresh()


func _confirm_driver(hdr: bool) -> void:
	var ask := ConfirmationDialog.new()
	ask.title = "Switch renderer"
	ask.dialog_text = ("Restart with Direct3D 12 to check HDR?\nEnable HDR in Windows first. Ray tracing requires Vulkan." if hdr else
		"Restart with Vulkan? HDR display output will turn off.")+"\nThis resets the current view and simulation."
	ask.ok_button_text = "Restart"
	ask.confirmed.connect(_restart.bind(hdr))
	ask.visibility_changed.connect(func():
		if not ask.visible: ask.queue_free())
	add_child(ask)
	InputProfile.dress_dialog(ask,get_viewport())
	ask.popup_centered()


func _restart(hdr: bool) -> void:
	var args := PackedStringArray()
	if OS.has_feature("editor"):
		args.append_array(["--path",ProjectSettings.globalize_path("res://")])
	if hdr:
		args.append_array(["--rendering-driver","d3d12","--rendering-method","forward_plus","--","--srt-hdr"])
	else:
		args.append_array(["--rendering-driver","vulkan","--rendering-method","mobile"])
	OS.set_restart_on_exit(true,args)
	get_tree().quit()


func _process(delta: float) -> void:
	_time += delta
	if _time >= .75:
		_time = 0.0
		_refresh()


func _refresh() -> void:
	if not is_instance_valid(_status): return
	var info := PackedStringArray()
	var output := false
	if _hdr:
		_hdr.disabled = not DisplayServer.window_is_hdr_output_supported()
		if _hdr.disabled and _hdr_requested:
			_toggle_hdr(false)
			return
		output = DisplayServer.window_is_hdr_output_enabled()
		if _hdr.disabled: info.append("Enable HDR on a supported display.")
		elif _hdr_requested and not output: info.append("HDR requested. Output is still SDR.")
	info.insert(0,_driver.to_upper()+"  /  "+("HDR" if output else "SDR"))
	if _dlss and _dlss.button_pressed: info.append("DLSS Quality · 67% input")
	if _fsr.button_pressed: info.append("FSR Quality · 67% input")
	elif _fsr.disabled and _fsr.visible: info.append("FSR unavailable on this renderer.")
	if _trace.disabled and not _trace.visible: pass
	elif _trace.disabled:
		info.append(_failure if not _failure.is_empty() else "Ray tracing unavailable on this driver.")
	elif _trace.button_pressed:
		if _model and (_model._xray or _model._cutaway or _model._strokes_on):
			info.append("Ray tracing paused for this view.")
		else:
			info.append("Ray tracing active" if _ray and _ray.is_active() else "Preparing ray tracing…")
	_status.text = "\n".join(info)
