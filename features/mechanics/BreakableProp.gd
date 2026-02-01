extends StaticBody3D
class_name BreakablePropMechanic

@export var break_on_groups: Array[String] = ["damage_projectile", "damage_roll", "damage_punch"]

@onready var mesh: MeshInstance3D = $MeshInstance3D

func _ready() -> void:
	var area: Area3D = $HitArea
	area.body_entered.connect(_on_body_entered)
	area.area_entered.connect(_on_area_entered)

func _on_body_entered(body: Node) -> void:
	if _is_damage_source(body):
		_break()

func _on_area_entered(area: Area3D) -> void:
	if _is_damage_source(area):
		_break()

func _is_damage_source(node: Node) -> bool:
	for g in break_on_groups:
		if node.is_in_group(g):
			return true
	return false

func _break() -> void:
	if mesh != null:
		mesh.visible = false
	$CollisionShape3D.disabled = true
	_play_sfx("play_breakable")
	await get_tree().create_timer(0.1).timeout
	queue_free()

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
