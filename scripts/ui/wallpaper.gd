## A wallpaper shares the simulator's live crank, rendering and model.
## The Windows host forwards only desktop gestures and tray settings.
extends Node

@onready var camera: OrbitCamera = $"../Camera3D"
@onready var model: EngineModel = $"../EngineModel"
@onready var sim: EngineSim = $"../EngineSim"
var channel := OS.get_environment("SRT4_CHANNEL")
var check := OS.get_environment("SRT4_CHECK")
var last_seen := Time.get_ticks_msec()
var timer := 0.0
var mode := -1
var paused := false
var auto_spin := false
var yaw := 148.0
var pitch := 22.0
var distance := 1.66
var previous_x := 0
var previous_y := 0
var resets := -1
var missing := 0
var previous := ""

func _ready() -> void:
	if not channel.is_empty():
		var ready_file := FileAccess.open(channel+".hwnd",FileAccess.WRITE)
		if ready_file:
			ready_file.store_string(str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)))
			ready_file.close()
	camera.set_process_input(false)
	camera.set_process_unhandled_input(false)
	$"../EngineAudio".stop()
	$"../UI".process_mode = Node.PROCESS_MODE_DISABLED
	Engine.max_fps = 30
	camera._target = Vector3(0,.095,-.063)
	_read_controls()

func _read_controls() -> void:
	if channel.is_empty() or Time.get_ticks_msec()-last_seen>15000:
		get_tree().quit()
		return
	var file := FileAccess.open(channel,FileAccess.READ)
	if not file:
		missing += 1
		if missing > 60: get_tree().quit()
		return
	missing = 0
	var data := file.get_as_text()
	if previous == data: return
	var a := data.split(",")
	if a.size()!=12 or a[11]!="end": return
	last_seen = Time.get_ticks_msec()
	previous = data
	if a[9]=="1":
		get_tree().quit()
		return
	var x := a[0].to_int()
	var y := a[1].to_int()
	if resets != a[7].to_int():
		resets = a[7].to_int()
		yaw = 148.0
		pitch = 22.0
	else:
		yaw -= (x-previous_x)*.32
		pitch = clampf(pitch+(y-previous_y)*.32,-84,84)
	previous_x = x
	previous_y = y
	paused = a[3]=="1"
	auto_spin = a[4]=="1"
	var next := a[5].to_int()
	if mode != next:
		mode = next
		if check!="" and not FileAccess.file_exists(check+str(mode)+".png"): _capture(mode)
		model.set_group_visible(&"covers",mode==0)
		model.set_xray(mode==2)
		model.set_cutaway(mode==3)
		model.set_strokes(mode==4)
		model.set_exploded(.64 if mode==5 else 0.0)
	sim.throttle = 1.0 if a[2]=="1" and not paused else 0.0
	sim.paused = paused
	sim.loaded = false
	sim.slowmo = .02 if mode==4 or a[8]=="1" else 1.0
	Engine.max_fps = 5 if paused else 30
	distance = (3.05 if mode==5 else 1.88)*pow(1.12,a[6].to_int())
	camera._target.y = .152 if mode==5 else .095
	_pose()

func _capture(view:int) -> void:
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(check+str(view)+".png")

func _pose() -> void:
	camera.yaw_deg = yaw
	camera.pitch_deg = pitch
	camera.dist = distance
	camera._apply()

func _process(dt:float) -> void:
	timer += dt
	if timer>=.028:
		timer = 0
		_read_controls()
	if auto_spin and not paused:
		yaw = fposmod(yaw+dt*4,360)
		_pose()
