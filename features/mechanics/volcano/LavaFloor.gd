extends Area3D
class_name LavaFloorMechanic

@export var damage_interval: float = 0.8
@export var panic_impulse: float = 6.0
@export var upward_impulse: float = 2.0
@export var require_rockform_group: String = "form_rockform"
@export var affected_group: String = "controllable"

var _timers: Dictionary = {} # body -> time since last damage

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	var overlapping: Array = get_overlapping_bodies()
	var active: Dictionary = {}

	for body in overlapping:
		if not _should_affect(body):
			continue
		active[body] = true
		if not _timers.has(body):
			_timers[body] = damage_interval
			_apply_lava_damage(body)

	var to_remove: Array = []
	for body in _timers.keys():
		if not is_instance_valid(body) or not active.has(body):
			to_remove.append(body)
			continue
		_timers[body] = float(_timers[body]) + delta
		if float(_timers[body]) >= damage_interval:
			_apply_lava_damage(body)
			_timers[body] = 0.0
	for b in to_remove:
		_timers.erase(b)

func _on_body_entered(body: Node) -> void:
	if not _should_affect(body):
		return
	_timers[body] = damage_interval
	_apply_lava_damage(body)

func _on_body_exited(body: Node) -> void:
	if _timers.has(body):
		_timers.erase(body)

func _apply_lava_damage(body: Node) -> void:
	var game := _get_game()
	if game != null and game.has_method("damage_active"):
		game.call("damage_active", 1)

	if body is CharacterBody3D:
		var cb := body as CharacterBody3D
		var dir := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		if dir.length() < 0.01:
			dir = Vector3.FORWARD
		dir = dir.normalized()
		cb.velocity += dir * panic_impulse + Vector3.UP * upward_impulse

func _is_immune(body: Node) -> bool:
	return body.is_in_group(require_rockform_group)

func _should_affect(body: Node) -> bool:
	if not body.is_in_group(affected_group):
		return false
	if _is_immune(body):
		return false
	return true

func _get_game() -> Node:
	var nodes: Array = get_tree().get_nodes_in_group("game_manager")
	return nodes[0] if nodes.size() > 0 else null
