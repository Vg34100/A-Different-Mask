extends StaticBody3D
class_name BreakablePropMechanic

@export var break_on_groups: Array[String] = ["damage_projectile", "damage_roll", "damage_punch"]

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var hit_area: Area3D = $HitArea
@onready var hit_shape: CollisionShape3D = $HitArea/CollisionShape3D

var broken: bool = false

func _ready() -> void:
	hit_area.body_entered.connect(_on_body_entered)
	hit_area.area_entered.connect(_on_area_entered)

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
	if broken:
		return
	broken = true
	if mesh != null:
		mesh.visible = false
	if collider != null:
		collider.set_deferred("disabled", true)
	if hit_shape != null:
		hit_shape.set_deferred("disabled", true)
	if hit_area != null:
		hit_area.set_deferred("monitoring", false)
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
