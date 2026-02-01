extends Area3D
class_name WoodlandSeedSwitch

@export var target_path: NodePath
@export var reset_time: float = 0.0

var activated: bool = false

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area3D) -> void:
	if activated and reset_time <= 0.0:
		return
	if area.is_in_group("damage_projectile"):
		_activate()

func _activate() -> void:
	activated = true
	_play_sfx("play_switch_ding")
	var target := get_node_or_null(target_path)
	if target != null:
		if target.has_method("set_active"):
			target.call("set_active", false)
		else:
			target.visible = false
	if reset_time > 0.0:
		await get_tree().create_timer(reset_time).timeout
		activated = false
		if target != null:
			if target.has_method("set_active"):
				target.call("set_active", true)
			else:
				target.visible = true

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
