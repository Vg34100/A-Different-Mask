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
var wind_gain: float = 0.22
var wind_cut: float = 0.12
var wind_lp: float = 0.0

func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = mix_rate
	gen.buffer_length = buffer_length
	player.stream = gen
	player.autoplay = true
	player.play()
	playback = player.get_stream_playback()

func _process(_delta: float) -> void:
	if playback == null:
		return
	var frames: int = playback.get_frames_available()
	while frames > 0:
		var sample: float = 0.0
		if sample_pos < current_samples.size():
			sample = current_samples[sample_pos]
			sample_pos += 1
		elif wind_active:
			var n: float = (randf() * 2.0 - 1.0) * wind_gain
			wind_lp = lerp(wind_lp, n, wind_cut)
			sample = wind_lp
		else:
			break
		var s: float = sample * master_gain
		playback.push_frame(Vector2(s, s))
		frames -= 1

func _play(samples: PackedFloat32Array) -> void:
	current_samples = samples
	sample_pos = 0

func stop_wind() -> void:
	wind_active = false

func start_wind() -> void:
	wind_active = true

func play_coin() -> void:
	_play(_blip(0.12, 1500.0, 900.0))

func play_star() -> void:
	_play(_bell(0.25, 1200.0, 1600.0))

func play_jump() -> void:
	_play(_blip(0.16, 900.0, 1400.0))

func play_hit() -> void:
	_play(_thud(0.18))

func play_ding() -> void:
	_play(_bell(0.18, 900.0, 1300.0))

func play_break() -> void:
	_play(_crackle(0.22))

func play_boost() -> void:
	_play(_whoosh(0.25))

func play_roll() -> void:
	_play(_rumble(0.3))

func play_bounce() -> void:
	_play(_boing(0.2))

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
		var noise: float = (randf() * 2.0 - 1.0) * 0.25
		var tone: float = sin(phase) * 0.6
		out[i] = (tone + noise) * env
	return out

func _crackle(duration: float) -> PackedFloat32Array:
	var total: int = int(mix_rate * duration)
	var out := PackedFloat32Array()
	out.resize(total)
	for i in range(total):
		var t: float = float(i) / float(total)
		var env: float = pow(1.0 - t, 1.8)
		var n: float = (randf() * 2.0 - 1.0) * 0.6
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
		var n: float = (randf() * 2.0 - 1.0) * 0.6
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
