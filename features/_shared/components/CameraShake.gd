extends Node

@export var target_path: NodePath
@export var strength: float = 0.1
@export var frequency: float = 18.0

var time_left: float = 0.0
var base_offset: Vector3 = Vector3.ZERO

@onready var target: Node3D = _get_target()

func _ready() -> void:
	base_offset = Vector3.ZERO
	add_to_group("camera_shake")

func shake(duration: float, amount: float) -> void:
	time_left = max(time_left, duration)
	strength = amount

func _process(delta: float) -> void:
	if target == null:
		target = _get_target()
		return

	if time_left > 0.0:
		time_left = max(time_left - delta, 0.0)
		var t: float = float(Time.get_ticks_msec()) * 0.001
		var offset: Vector3 = Vector3(
			sin(t * frequency),
			sin(t * frequency * 1.3 + 2.1),
			sin(t * frequency * 0.7 + 4.2)
		) * strength
		target.position = base_offset + offset
	else:
		target.position = base_offset

func _get_target() -> Node3D:
	if target_path != NodePath(""):
		return get_node_or_null(target_path) as Node3D
	return get_parent() as Node3D
