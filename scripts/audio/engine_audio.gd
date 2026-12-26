## Procedural engine sound, no audio files: AudioStreamGenerator (22050 Hz, 0.1 s buffer) filled
## in _process from the latest EngineState. Firing pulses (rpm/60*2 Hz) built from a few harmonics
## with per-pulse jitter, intake roar (filtered noise scaled by throttle), turbo whistle sine whose
## pitch follows turbo_rpm and volume follows boost, and a "pssh" noise burst (0.35 s decay) when
## bypass_open rises past 0.5. Silence when the engine is not running. Only frames_available is
## filled; no per-sample allocations.
class_name EngineAudio
extends AudioStreamPlayer

const EngineStateScript := preload("res://scripts/engine_state.gd")

const MIX_RATE := 22050.0
const BUF_SECONDS := 0.1
## Harmonics of the firing pulse: (harmonic number, amplitude).
const PULSE_HARMONICS := [1.0, 2.0, 3.0, 4.5]
const PULSE_WEIGHTS := [1.0, 0.55, 0.3, 0.16]

var state: EngineStateScript = null

var _gen: AudioStreamGenerator
var _mixer: AudioStreamGeneratorPlayback
var _phase_pulse := 0.0        # 0..1 inside the current firing pulse
var _pulse_count := 0
var _phase_noise := 0.0        # free-running noise state (radians-ish)
var _roar_lp := 0.0            # one-pole low-pass state for the intake roar
var _phase_whistle := 0.0
var _bypass_env := 0.0         # envelope of the "pssh" burst, 0..1
var _prev_bypass := 0.0
var _bypass_gain := 1.0
var _last_boost := 0.0
var _bov_lp := 0.0
var _rng := RandomNumberGenerator.new()
var _buf := PackedVector2Array()   # reused frame buffer (x = sample, y = 0)


func _ready() -> void:
	_gen = AudioStreamGenerator.new()
	_gen.mix_rate = MIX_RATE
	_gen.buffer_length = BUF_SECONDS
	stream = _gen
	_rng.randomize()
	volume_db = -6.0


func set_state(s: EngineStateScript) -> void:
	state = s


func _process(_delta: float) -> void:
	if _gen == null:
		return
	if _mixer == null:
		if not playing:
			play()
		_mixer = get_stream_playback() as AudioStreamGeneratorPlayback
		if _mixer == null:
			return
		# Godot's playback only has a bare pointer to its generator. The audio thread can mix one
		# more block after this node is freed, so the playback has to keep the generator alive or
		# the app can crash while closing.
		_mixer.set_meta(&"generator", _gen)
	# headless / suspended drivers can report an absurd frame count: keep the
	# buffer allocation bounded by the generator capacity (0.1 s).
	var n: int = _mixer.get_frames_available()
	var cap := int(MIX_RATE * BUF_SECONDS)
	if n <= 0:
		return
	n = mini(n, cap)
	if state == null or not state.running:
		_push_silence(n)
		return
	_fill(n)


func _push_silence(n: int) -> void:
	# AudioStreamGeneratorPlayback consumes a PackedVector2Array of frames
	# (x = left sample, y = right sample); reuse one buffer, never allocate per frame.
	if _buf.size() != n:
		_buf.resize(n)
	_buf.fill(Vector2.ZERO)
	_mixer.push_buffer(_buf)


func _fill(n: int) -> void:
	_render(n)
	_mixer.push_buffer(_buf)


## Synthesises n frames into _buf from the current state (no playback needed; tests call it).
func _render(n: int) -> void:
	var s := state
	var dt := 1.0 / MIX_RATE
	var rpm := s.rpm
	var throttle := clampf(s.throttle, 0.0, 1.0)
	var pulse_hz := maxf(rpm / 60.0 * 2.0, 1.0)          # four cylinders: two fires per crank rev
	var pulse_inc := pulse_hz * dt
	var whistle_hz := 400.0 + clampf(s.turbo_rpm / 190000.0, 0.0, 1.05) * 5600.0
	var whistle_inc := whistle_hz * dt
	var boost_n := clampf(maxf(s.boost_psi, 0.0) / 15.0, 0.0, 1.0)
	var whistle_amp := 0.02 + boost_n * 0.12 + clampf(s.turbo_rpm / 190000.0, 0.0, 1.0) * 0.05
	var roar_amp := 0.03 + throttle * 0.16 + boost_n * 0.05
	var body_amp := 0.05 + throttle * 0.06
	# bypass "pssh" burst on a rising edge past 0.5; its size follows the boost being dumped.
	# The envelope decays per SAMPLE inside the loop below (0.35 s), so a burst always ends.
	if s.bypass_open > 0.5 and _prev_bypass <= 0.5:
		_bypass_env = 1.0
		_bypass_gain = clampf(_last_boost / 15.0, 0.25, 1.0)
	_prev_bypass = s.bypass_open
	_last_boost = maxf(s.boost_psi, 0.0) if s.bypass_open < 0.5 else _last_boost
	var env_step := dt / 0.35

	if _buf.size() != n:
		_buf.resize(n)
	for i in n:
		# --- firing pulse: harmonics of a sawtooth-ish shape, per-pulse jitter
		_phase_pulse += pulse_inc
		if _phase_pulse >= 1.0:
			_phase_pulse -= 1.0
			_pulse_count += 1
		var jitter := 0.85 + 0.3 * _rng.randf()
		var env := exp(-_phase_pulse * 22.0 * jitter)
		var x := _phase_pulse
		var pulse := 0.0
		for h in 4:
			pulse += sin(TAU * PULSE_HARMONICS[h] * x) * PULSE_WEIGHTS[h]
		# Suppress only the missing power strokes. The moving crank,
		# induction noise and coasting turbo still make sound on fuel cut.
		var cyl:int=preload("res://scripts/engine_specs.gd").FIRING_ORDER[_pulse_count%4]-1
		var v := pulse * env * body_amp * 4.0 if s.burn_mask&(1<<cyl) else 0.0
		# --- low-frequency engine body (crank order 1)
		_phase_noise += TAU * maxf(rpm / 60.0, 5.0) * dt
		v += sin(_phase_noise) * body_amp * 0.5
		# --- intake roar: noise through a one-pole low-pass, scaled by throttle
		var noise := _rng.randf() * 2.0 - 1.0
		_roar_lp = _roar_lp + (noise - _roar_lp) * 0.12
		v += _roar_lp * roar_amp * 3.0
		# --- turbo whistle
		_phase_whistle = fposmod(_phase_whistle + whistle_inc, 1.0)
		v += sin(TAU * _phase_whistle) * whistle_amp
		# --- bypass pssh: high-passed noise (air rushing out of the valve), 0.35 s decay
		if _bypass_env > 0.0:
			var hp := noise - _bov_lp
			_bov_lp += (noise - _bov_lp) * 0.35
			v += hp * _bypass_env * _bypass_env * 0.45 * _bypass_gain
			_bypass_env = maxf(0.0, _bypass_env - env_step)
		_buf[i] = Vector2(clampf(v, -1.0, 1.0), 0.0)
