extends Node3D
class_name MovingPlatformMechanic

@export var move_offset: Vector3 = Vector3(0, 2, 0)
@export var move_time: float = 2.0
@export var rotate_speed_deg: Vector3 = Vector3(0, 30, 0)

var base_pos: Vector3
var t: float = 0.0
var active: bool = true

func _ready() -> void:
	base_pos = global_position

func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	var phase: float = 0.0
	if move_time > 0.0:
		phase = (sin((t / move_time) * TAU) * 0.5) + 0.5
	global_position = base_pos + move_offset * phase
	rotation_degrees += rotate_speed_deg * delta

func set_active(new_active: bool) -> void:
	active = new_active
