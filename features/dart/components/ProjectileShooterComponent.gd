extends Node

@export var projectile_scene: PackedScene
@export var projectile_spawn_forward: float = 0.35
@export var shoot_cooldown: float = 0.35
@export var recoil_strength: float = 1.2

@export var model_root_path: NodePath
@export var snout_path: NodePath

var shoot_timer: float = 0.0
var shoot_recoil: float = 0.0

@onready var model_root: Node3D = _get_node3d(model_root_path, "../Model/Node")
@onready var snout2: Node3D = _get_node3d(snout_path, "../Model/Node/body/snout2")

func _ready() -> void:
	if projectile_scene == null:
		projectile_scene = preload("res://features/projectile/DartProjectile.tscn")

func _physics_process(delta: float) -> void:
	shoot_timer = max(shoot_timer - delta, 0.0)
	shoot_recoil = max(shoot_recoil - delta * 10.0, 0.0)

	if Input.is_action_just_pressed("ability_shoot"):
		_try_shoot()

func _try_shoot() -> void:
	if shoot_timer > 0.0:
		return
	shoot_timer = shoot_cooldown
	shoot_recoil = 1.0

	var p: Node = projectile_scene.instantiate()
	if p == null or model_root == null or snout2 == null:
		return

	var parent_node: Node = get_parent()
	if parent_node == null:
		parent_node = get_tree().current_scene
	parent_node.add_child(p)

	var forward: Vector3 = -model_root.global_transform.basis.z
	var spawn_xform: Transform3D = snout2.global_transform
	spawn_xform.origin += forward * projectile_spawn_forward
	p.global_transform = spawn_xform

	if p.has_method("setup"):
		p.call("setup", forward, get_parent())

	var parent_body: CharacterBody3D = get_parent() as CharacterBody3D
	if parent_body != null:
		var recoil_dir: Vector3 = forward
		recoil_dir.y = 0.0
		if recoil_dir.length() < 0.001:
			recoil_dir = -parent_body.global_transform.basis.z
			recoil_dir.y = 0.0
		if recoil_dir.length() > 0.001:
			recoil_dir = recoil_dir.normalized()
			parent_body.velocity -= recoil_dir * recoil_strength
	_play_sfx("play_dart_shoot")

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)

func _get_node3d(path: NodePath, fallback: String) -> Node3D:
	if path != NodePath(""):
		return get_node_or_null(path) as Node3D
	return get_node_or_null(fallback) as Node3D
