## Root wiring: every frame, copies EngineSim.state into EngineModel.apply_state(), sets
## EngineModel.visual_slowmo = sim.slowmo, and feeds the HUD and the audio the same EngineState.
## The scene itself (main.tscn) stays minimal; the HUD builds its controls in code.
extends Node3D

const EngineSimScript := preload("res://scripts/sim/engine_sim.gd")
const EngineModelScript := preload("res://scripts/engine_model.gd")
const HudScript := preload("res://scripts/ui/hud.gd")
const EngineAudioScript := preload("res://scripts/audio/engine_audio.gd")

var sim: EngineSimScript
var model: EngineModelScript
var hud: HudScript
var audio: EngineAudioScript


func _ready() -> void:
	sim = get_node("EngineSim") as EngineSimScript
	model = get_node("EngineModel") as EngineModelScript
	hud = get_node("UI") as HudScript
	audio = get_node("EngineAudio") as EngineAudioScript
	sim.loaded = true
	hud.set_sim(sim)
	hud.set_model(model)
	hud.set_audio(audio)
	audio.set_state(sim.state)
	# matches the model's default: cam and timing covers hidden until the UI switches them on
	model.set_group_visible(&"covers", false)


func _process(_delta: float) -> void:
	if sim == null:
		return
	var s := sim.state
	model.visual_slowmo = sim.slowmo if sim.running and not sim.paused else 0.0
	model.apply_state(s)
	if hud.visible: hud.update(s, _delta)
	audio.set_state(s)
