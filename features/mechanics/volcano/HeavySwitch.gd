extends Area3D
class_name HeavySwitchMechanic

@export var target_path: NodePath
@export var toggle: bool = false
@export var hold_time: float = 0.0
@export var release_delay: float = 0.6
@export var required_group: String = "form_rockform"

var pressed: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group(required_group):
		return
	if toggle:
		pressed = not pressed
		_set_target_active(pressed)
		_play_sfx("play_switch_ding")
		return
	pressed = true
	_set_target_active(true)
	_play_sfx("play_switch_ding")
	if hold_time > 0.0:
		await get_tree().create_timer(hold_time).timeout
		pressed = false
		_set_target_active(false)

func _on_body_exited(body: Node) -> void:
	if toggle:
		return
	if body.is_in_group(required_group) and hold_time <= 0.0:
		if release_delay <= 0.0:
			pressed = false
			_set_target_active(false)
			return
		await get_tree().create_timer(release_delay).timeout
		if not has_overlapping_bodies():
			pressed = false
			_set_target_active(false)

func _set_target_active(active: bool) -> void:
	var target: Node = get_node_or_null(target_path)
	if target == null:
		return
	if target.has_method("set_active"):
		target.call("set_active", active)
	elif target.has_method("activate") and active:
		target.call("activate")
	elif target.has_method("deactivate") and not active:
		target.call("deactivate")

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
