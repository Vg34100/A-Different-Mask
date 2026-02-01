extends Area3D
class_name WoodlandSeedPod

@export var platform_scene: PackedScene
@export var spawn_offset: Vector3 = Vector3(0, 1.2, 0)
@export var active_time: float = 5.0
@export var cooldown: float = 0.6

var cooldown_timer: float = 0.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	if platform_scene == null:
		platform_scene = preload("res://features/mechanics/woodland/TempPlatform.tscn")

func _process(delta: float) -> void:
	cooldown_timer = max(cooldown_timer - delta, 0.0)

func _on_area_entered(area: Area3D) -> void:
	if cooldown_timer > 0.0:
		return
	if area.is_in_group("damage_projectile"):
		_spawn_platform()

func _spawn_platform() -> void:
	if platform_scene == null:
		return
	cooldown_timer = cooldown
	_play_sfx("play_seed_summon")
	var p: Node = platform_scene.instantiate()
	var parent: Node = get_parent()
	if parent == null:
		return
	parent.add_child(p)
	if p is Node3D:
		var pos := global_transform.origin + spawn_offset
		p.global_transform = Transform3D(p.global_transform.basis, pos)
	if p.has_method("set_lifetime"):
		p.call("set_lifetime", active_time)

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
