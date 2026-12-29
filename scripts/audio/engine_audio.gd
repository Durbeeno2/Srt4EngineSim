## Engine sound made from the calculated pressure waves, no audio files. The
## tailpipe acts as a small source, so its sound pressure follows the rate of
## change of the gas flow over one four-stroke lap. gas_waves.gd works that
## flow out from the stock engine and pipe lengths. A missing cylinder, fuel
## cut, boost and the open wastegate change the note without extra rules.
## Added on top: flow noise at the tailpipe, a tone at the true turbo shaft
## speed, the starter gear and the rush of the bypass valve. Their strength
## is estimated.
class_name EngineAudio
extends AudioStreamPlayer

const EngineStateScript := preload("res://scripts/engine_state.gd")
const Runner := preload("res://scripts/sim/wave_runner.gd")

const MIX_RATE := 22050.0
const BUF_SECONDS := 0.1
const LOUD := .115 # Output for one pascal at one metre
const FADE := .05 # Seconds from one lap to the next
const STARTER_TEETH := 139. # Ring gear
const NOISE := 8192

var state: EngineStateScript = null
var waves := Runner.new()

var _gen: AudioStreamGenerator
var _mixer: AudioStreamGeneratorPlayback
var _phase := 0.0              # 0..1 over a four-stroke lap
var _beat := PackedFloat64Array([1.,1.,1.,1.,1.])  # strength of each firing
var _note := PackedFloat32Array([0.,0.])
var _old := PackedFloat32Array([0.,0.])
var _gust := PackedFloat32Array([1.,1.])
var _gain := 0.0
var _old_gain := 0.0
var _speed := 0.0
var _fade := 1.0
var _version := 0
var _hiss := PackedFloat32Array()
var _spot := 0
var _low := 0.0                # noise filters
var _band := 0.0
var _phase_whistle := 0.0
var _phase_starter := 0.0
var _bypass_env := 0.0         # envelope of the "pssh" burst, 0..1
var _prev_bypass := 0.0
var _bypass_gain := 1.0
var _last_boost := 0.0
var _bov_lp := 0.0
var _swell := 0.0              # overall level, rises on start and falls on stop
var _rng := RandomNumberGenerator.new()
var _buf := PackedVector2Array()   # reused frame buffer (x = sample, y = 0)


func _ready() -> void:
	_gen = AudioStreamGenerator.new()
	_gen.mix_rate = MIX_RATE
	_gen.buffer_length = BUF_SECONDS
	stream = _gen
	_rng.randomize()
	volume_db = -6.0


func _exit_tree() -> void:
	waves.close()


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
	var turning := state != null and (state.running or state.cranking)
	if turning:
		waves.follow(Runner.point(state))
	# headless / suspended drivers can report an absurd frame count: keep the
	# buffer allocation bounded by the generator capacity (0.1 s).
	var n: int = _mixer.get_frames_available()
	var cap := int(MIX_RATE * BUF_SECONDS)
	if n <= 0:
		return
	n = mini(n, cap)
	if not turning and _swell < .002:
		_swell = 0.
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


## Swap in the last finished lap. Loudness is compressed the way a recording
## is, or an idle would vanish next to full load.
func _latest(rpm: float) -> void:
	var got: Array = waves.take()
	if got[4] == _version or got[0].size() < 3:
		return
	_version = got[4]
	# Carry on from the present mix, so a new lap never makes a step.
	_old = _note
	_old_gain = _gain
	_fade = 0.
	_note = got[0]
	_gust = got[1]
	_speed = got[3]
	_gain = LOUD / sqrt(maxf(.02, float(got[2]) * rpm))


## Synthesises n frames into _buf from the current state (no playback needed; tests call it).
func _render(n: int) -> void:
	var s := state
	var dt := 1.0 / MIX_RATE
	var rpm := maxf(s.rpm, 30.) if s.running or s.cranking else 0.
	if _version == 0 and waves.version == 0 and not is_inside_tree():
		waves.now(Runner.point(s), 6)
	_latest(maxf(rpm, 150.))
	if _hiss.is_empty():
		_hiss.resize(NOISE)
		for i in NOISE:
			_hiss[i] = _rng.randf() * 2. - 1.
	var inc := rpm / 120. * dt
	var count := _note.size() - 1
	var old_count := _old.size() - 1
	var gust_count := _gust.size() - 1
	var fade_step := dt / FADE
	# Turbulence at the outlet grows steeply with gas speed.
	var rush := .045 * pow(clampf(_speed / 200., 0., 1.4), 2.4)
	var boost_n := clampf(maxf(s.boost_psi, 0.0) / 15.0, 0.0, 1.0)
	var shaft := clampf(s.turbo_rpm / 190000.0, 0.0, 1.05)
	var whistle_inc := s.turbo_rpm / 60. * dt
	var whistle_amp := .034 * shaft * shaft * (.45 + .55 * boost_n)
	var starter := .05 if s.cranking else 0.
	var starter_inc := rpm / 60. * STARTER_TEETH * dt
	# Weak idle charges burn less evenly than full ones.
	var unrest := lerpf(.13, .025, clampf((s.manifold_kpa - 30.) / 120., 0., 1.))
	# bypass "pssh" burst on a rising edge past 0.5; its size follows the boost being dumped.
	# The envelope decays per SAMPLE inside the loop below (0.35 s), so a burst always ends.
	if s.bypass_open > 0.5 and _prev_bypass <= 0.5:
		_bypass_env = 1.0
		_bypass_gain = clampf(_last_boost / 15.0, 0.25, 1.0)
	_prev_bypass = s.bypass_open
	_last_boost = maxf(s.boost_psi, 0.0) if s.bypass_open < 0.5 else _last_boost
	var env_step := dt / 0.35
	var goal := 1. if rpm > 0. else 0.
	var swell_step := dt * (18. if goal > 0. else 9.)

	if _buf.size() != n:
		_buf.resize(n)
	for i in n:
		_phase += inc
		if _phase >= 1.:
			_phase -= 1.
			_beat[0] = _beat[4]
			for k in range(1, 5):
				_beat[k] = 1. + unrest * (_rng.randf() + _rng.randf() - 1.)
		# --- exhaust and intake waves
		var x := _phase * count
		var k := int(x)
		var v := (_note[k] + (_note[k + 1] - _note[k]) * (x - k)) * _gain
		if _fade < 1.:
			_fade = minf(1., _fade + fade_step)
			x = _phase * old_count
			k = int(x)
			var w := (_old[k] + (_old[k + 1] - _old[k]) * (x - k)) * _old_gain
			v = w + (v - w) * _fade
		x = _phase * 4.
		k = int(x)
		x -= k
		v *= rpm * (_beat[k] + (_beat[k + 1] - _beat[k]) * x)
		# --- flow noise, strongest while a pulse leaves
		_spot += 1
		if _spot >= NOISE:
			_spot = int(_rng.randf() * 512.)
		var noise := _hiss[_spot]
		_low += (noise - _low) * .62
		_band += (_low - _band) * .10
		if rush > .0004:
			var g := _gust[int(_phase * gust_count)]
			v += (_low - _band) * rush * g * g
		# --- turbo shaft tone
		if whistle_amp > .0003:
			_phase_whistle = fposmod(_phase_whistle + whistle_inc, 1.0)
			v += sin(TAU * _phase_whistle) * whistle_amp * (1. + .25 * _band)
		# --- starter pinion on the ring gear
		if starter > 0.:
			_phase_starter = fposmod(_phase_starter + starter_inc, 1.0)
			v += (sin(TAU * _phase_starter) + .4 * sin(TAU * 2. * _phase_starter)) * starter * (1. + .3 * sin(TAU * _phase * 4.))
		# --- bypass pssh: high-passed noise (air rushing out of the valve), 0.35 s decay
		if _bypass_env > 0.0:
			var hp := noise - _bov_lp
			_bov_lp += (noise - _bov_lp) * 0.35
			v += hp * _bypass_env * _bypass_env * 0.35 * _bypass_gain
			_bypass_env = maxf(0.0, _bypass_env - env_step)
		if _swell != goal:
			_swell = move_toward(_swell, goal, swell_step)
		v *= _swell
		_buf[i] = Vector2(v / (1. + .55 * absf(v)), 0.0)
