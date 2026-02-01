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
		_set_target_state(target, false)
	if reset_time > 0.0:
		await get_tree().create_timer(reset_time).timeout
		activated = false
		if target != null:
			_set_target_state(target, true)

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)

func _set_target_state(target: Node, active: bool) -> void:
	if target.has_method("set_active"):
		target.call("set_active", active)
		return
	if target is StaticBody3D:
		var body := target as StaticBody3D
		body.visible = active
		for child in body.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).disabled = not active
		return
	# Fallback for a Node3D that has a StaticBody3D child
	if target is Node3D:
		var bodies := target.find_children("*", "StaticBody3D", true, false)
		var body: StaticBody3D = bodies[0] as StaticBody3D if bodies.size() > 0 else null
		if body != null:
			body.visible = active
			for child in body.get_children():
				if child is CollisionShape3D:
					(child as CollisionShape3D).disabled = not active
		var meshes := target.find_children("*", "MeshInstance3D", true, false)
		var mesh: MeshInstance3D = meshes[0] as MeshInstance3D if meshes.size() > 0 else null
		if mesh != null:
			mesh.visible = active
		return
	# Last resort: try visible if present
	if target.has_method("set") and target.has_method("get"):
		if target.get("visible") != null:
			target.set("visible", active)
