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
		_set_colliders_enabled(body, active)
		return
	# Fallback for a Node3D that has a StaticBody3D child
	if target is Node3D:
		var body: StaticBody3D = null
		var mesh: MeshInstance3D = null
		for child in target.get_children():
			if body == null and child is StaticBody3D:
				body = child as StaticBody3D
			elif mesh == null and child is MeshInstance3D:
				mesh = child as MeshInstance3D
		if body == null or mesh == null:
			var deep_children: Array = target.get_children()
			for c in deep_children:
				if c is Node:
					for d in (c as Node).get_children():
						if body == null and d is StaticBody3D:
							body = d as StaticBody3D
						elif mesh == null and d is MeshInstance3D:
							mesh = d as MeshInstance3D
		if body != null:
			body.visible = active
			_set_colliders_enabled(body, active)
		if mesh != null:
			mesh.visible = active
		return
	# Last resort: try visible if present
	if target.has_method("set") and target.has_method("get"):
		if target.get("visible") != null:
			target.set("visible", active)

func _set_colliders_enabled(node: Node, active: bool) -> void:
	for child in node.get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).disabled = not active
		elif child.get_child_count() > 0:
			_set_colliders_enabled(child, active)
