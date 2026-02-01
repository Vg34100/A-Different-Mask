extends Node
class_name ProceduralSfx

@export var mix_rate: int = 44100
@export var buffer_length: float = 0.2
@export var master_gain: float = 0.8

var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback

var current_samples: PackedFloat32Array
var sample_pos: int = 0

var wind_active: bool = false
var wind_gain: float = 0.18
var wind_cut: float = 0.12
var wind_lp: float = 0.0

var roll_active: bool = false
var roll_gain: float = 0.06
var roll_phase: float = 0.0
var roll_pulse_phase: float = 0.0

var hover_active: bool = false
var hover_gain: float = 0.03
var hover_phase: float = 0.0

var charge_active: bool = false
var charge_gain: float = 0.06
var charge_phase: float = 0.0

var step_active: bool = false
var step_timer: float = 0.0
var step_interval: float = 0.2
var step_interval_var: float = 0.03
var step_weight: float = 0.5
var step_weight_var: float = 0.08
var step_pitch_var: float = 0.06

func _ready() -> void:
	add_to_group("procedural_sfx")
	player = AudioStreamPlayer.new()
	add_child(player)
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = mix_rate
	gen.buffer_length = buffer_length
	player.stream = gen
	player.autoplay = true
	player.play()
	playback = player.get_stream_playback()

func _process(delta: float) -> void:
	if playback == null:
		return
	if step_active:
		step_timer -= delta
		if step_timer <= 0.0:
			var w: float = clamp(step_weight + randf_range(-step_weight_var, step_weight_var), 0.2, 1.0)
			var p: float = 1.0 + randf_range(-step_pitch_var, step_pitch_var)
			_play(_step(0.1, w, p))
			step_timer = max(0.05, step_interval + randf_range(-step_interval_var, step_interval_var))
	var frames: int = playback.get_frames_available()
	while frames > 0:
		var sample: float = 0.0
		var has_any: bool = false
		if sample_pos < current_samples.size():
			sample += current_samples[sample_pos]
			sample_pos += 1
			has_any = true
		if wind_active:
			var n: float = (randf() * 2.0 - 1.0) * wind_gain
			wind_lp = lerp(wind_lp, n, wind_cut)
			sample += wind_lp
			has_any = true
		if roll_active:
			roll_phase += TAU * 70.0 / float(mix_rate)
			roll_pulse_phase += TAU * 3.2 / float(mix_rate)
			var pulse: float = max(0.0, sin(roll_pulse_phase))
			var thud: float = sin(roll_phase) * 0.35
			sample += thud * (0.2 + pulse * 0.8) * roll_gain
			has_any = true
		if hover_active:
			hover_phase += TAU * 160.0 / float(mix_rate)
			var tone: float = sin(hover_phase) * 0.2
			var hn: float = (randf() * 2.0 - 1.0) * hover_gain
			sample += tone * 0.25 + hn * 0.15
			has_any = true
		if charge_active:
			charge_phase += TAU * 140.0 / float(mix_rate)
			var cp: float = (sin(charge_phase) * 0.5 + 0.5)
			sample += sin(charge_phase) * charge_gain * (0.4 + cp * 0.6)
			has_any = true
		if not has_any:
			break
		var s: float = sample * master_gain
		playback.push_frame(Vector2(s, s))
		frames -= 1

func _play(samples: PackedFloat32Array) -> void:
	current_samples = samples
	sample_pos = 0

# Loops
func start_wind() -> void:
	wind_active = true

func stop_wind() -> void:
	wind_active = false

func toggle_wind() -> void:
	wind_active = not wind_active

func start_roll() -> void:
	roll_active = true

func stop_roll() -> void:
	roll_active = false

func toggle_roll() -> void:
	roll_active = not roll_active

func start_hover() -> void:
	hover_active = true

func stop_hover() -> void:
	hover_active = false

func toggle_hover() -> void:
	hover_active = not hover_active

func start_charge() -> void:
	charge_active = true

func stop_charge() -> void:
	charge_active = false

func toggle_charge() -> void:
	charge_active = not charge_active

func start_steps(interval: float, weight: float, interval_var: float = 0.03, weight_var: float = 0.08, pitch_var: float = 0.06) -> void:
	step_interval = max(0.08, interval)
	step_weight = clamp(weight, 0.2, 1.0)
	step_interval_var = max(0.0, interval_var)
	step_weight_var = max(0.0, weight_var)
	step_pitch_var = max(0.0, pitch_var)
	step_timer = 0.0
	step_active = true

func stop_steps() -> void:
	step_active = false

# Player
func play_player_walk() -> void:
	_play(_step(0.1, 0.55, 1.0))

func start_player_walk() -> void:
	start_steps(0.28, 0.55, 0.05, 0.08, 0.05)

func stop_player_walk() -> void:
	stop_steps()

func play_player_punch() -> void:
	_play(_punch(0.16))

func play_player_jump() -> void:
	_play(_blip(0.16, 900.0, 1400.0))

func play_player_revert() -> void:
	_play(_whoosh(0.22))

func play_player_damage() -> void:
	_play(_thud(0.2))

# Dart
func play_dart_walk() -> void:
	_play(_step(0.1, 0.4, 1.0))

func start_dart_walk() -> void:
	start_steps(0.34, 0.4, 0.04, 0.06, 0.05)

func stop_dart_walk() -> void:
	stop_steps()

func play_dart_shoot() -> void:
	_play(_snap(0.14))

func play_dart_charge() -> void:
	start_charge()

func play_dart_charge_stop() -> void:
	stop_charge()

func play_dart_boost_liftoff() -> void:
	_play(_whoosh(0.2))

func play_dart_hover_start() -> void:
	start_hover()

func play_dart_hover_stop() -> void:
	stop_hover()

func play_dart_boost() -> void:
	_play(_whoosh(0.25))

func play_dart_damage() -> void:
	_play(_thud(0.18))

# Rockform
func play_rock_walk() -> void:
	_play(_step(0.14, 0.85, 1.0))

func start_rock_walk() -> void:
	start_steps(0.48, 0.85, 0.06, 0.1, 0.04)

func stop_rock_walk() -> void:
	stop_steps()

func play_rock_roll_start() -> void:
	start_roll()

func play_rock_roll_stop() -> void:
	stop_roll()

func play_rock_slam() -> void:
	_play(_slam(0.24))

func play_rock_damage() -> void:
	_play(_crack_thud(0.2))

# Mechanics
func play_wind_start() -> void:
	start_wind()

func play_wind_stop() -> void:
	stop_wind()

func play_switch_ding() -> void:
	_play(_bell(0.18, 900.0, 1300.0))

func play_seed_summon() -> void:
	_play(_shimmer(0.22))

func play_bounce() -> void:
	_play(_boing(0.2))

func play_breakable() -> void:
	_play(_crackle(0.22))

func play_mask_pickup() -> void:
	_play(_shimmer(0.2))

func play_coin() -> void:
	_play(_blip(0.12, 1500.0, 900.0))

func play_star() -> void:
	_play(_bell(0.25, 1200.0, 1600.0))

# Building blocks
func _step(duration: float, weight: float, pitch: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var phase: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		phase += TAU * (120.0 + weight * 80.0) * pitch / float(mix_rate)
		var env: float = pow(1.0 - t, 2.6)
		var n: float = (randf() * 2.0 - 1.0) * 0.06
		out[i] = (sin(phase) * 0.22 + n) * env
	return out

func _punch(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	for i in range(total):
		var t: float = float(i) / float(total)
		var env: float = pow(1.0 - t, 2.0)
		var n: float = (randf() * 2.0 - 1.0) * 0.6
		out[i] = n * env
	return out

func _snap(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	for i in range(total):
		var t: float = float(i) / float(total)
		var env: float = pow(1.0 - t, 3.0)
		var n: float = (randf() * 2.0 - 1.0) * 0.7
		out[i] = n * env
	return out

func _blip(duration: float, f_start: float, f_end: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var phase: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		var freq: float = lerp(f_start, f_end, t)
		phase += TAU * freq / float(mix_rate)
		var env: float = pow(1.0 - t, 2.2)
		out[i] = sin(phase) * env
	return out

func _bell(duration: float, f1: float, f2: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		p1 += TAU * f1 / float(mix_rate)
		p2 += TAU * f2 / float(mix_rate)
		var env: float = pow(1.0 - t, 2.6)
		out[i] = (sin(p1) * 0.6 + sin(p2) * 0.4) * env
	return out

func _thud(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var phase: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		phase += TAU * 80.0 / float(mix_rate)
		var env: float = pow(1.0 - t, 2.8)
		var noise: float = (randf() * 2.0 - 1.0) * 0.22
		var tone: float = sin(phase) * 0.55
		out[i] = (tone + noise) * env
	return out

func _slam(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var phase: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		phase += TAU * 50.0 / float(mix_rate)
		var env: float = pow(1.0 - t, 2.6)
		var n: float = (randf() * 2.0 - 1.0) * 0.18
		out[i] = (sin(phase) * 0.65 + n) * env
	return out

func _crack_thud(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	for i in range(total):
		var t: float = float(i) / float(total)
		var env: float = pow(1.0 - t, 2.2)
		var n: float = (randf() * 2.0 - 1.0) * 0.45
		out[i] = n * env
	return out

func _crackle(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	for i in range(total):
		var t: float = float(i) / float(total)
		var env: float = pow(1.0 - t, 1.8)
		var n: float = (randf() * 2.0 - 1.0) * 0.55
		out[i] = n * env
	return out

func _whoosh(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var lp: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		var env: float = sin(t * PI)
		var n: float = (randf() * 2.0 - 1.0) * 0.5
		lp = lerp(lp, n, 0.2)
		out[i] = lp * env
	return out

func _rumble(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var phase: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		phase += TAU * 50.0 / float(mix_rate)
		var env: float = pow(1.0 - t, 1.4)
		out[i] = sin(phase) * env * 0.8
	return out

func _boing(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var phase: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		var freq: float = lerp(300.0, 120.0, t)
		phase += TAU * freq / float(mix_rate)
		var env: float = pow(1.0 - t, 2.0)
		out[i] = sin(phase) * env
	return out

func _shimmer(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		p1 += TAU * 1400.0 / float(mix_rate)
		p2 += TAU * 2100.0 / float(mix_rate)
		var env: float = pow(1.0 - t, 2.8)
		out[i] = (sin(p1) * 0.4 + sin(p2) * 0.3) * env
	return out

func _squish(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	var phase: float = 0.0
	for i in range(total):
		var t: float = float(i) / float(total)
		var freq: float = lerp(240.0, 120.0, t)
		phase += TAU * freq / float(mix_rate)
		var env: float = pow(1.0 - t, 2.4)
		out[i] = sin(phase) * env * 0.8
	return out
