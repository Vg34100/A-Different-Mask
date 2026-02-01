extends Node

@export var body_path: NodePath
@export var movement_path: NodePath
@export var shooter_path: NodePath

@export var model_root_path: NodePath
@export var body_node_path: NodePath
@export var head_path: NodePath
@export var snout_path: NodePath
@export var foot_r_path: NodePath
@export var foot_l_path: NodePath
@export var prop_path: NodePath

@export var move_speed: float = 4.0
@export var prop_spin_charge_max: float = 22.0
@export var prop_spin_boost: float = 55.0
@export var prop_spin_hover: float = 14.0
@export var prop_spin_fall: float = 6.0

var anim_t: float = 0.0
var base_body_scale: Vector3
var base_head_rot: Vector3
var base_snout_rot: Vector3

@onready var body: CharacterBody3D = _get_body()
@onready var movement: Node = _get_node(movement_path)
@onready var shooter: Node = _get_node(shooter_path)

@onready var body_node: Node3D = _get_node3d(body_node_path, "../Model/Node/body")
@onready var head: Node3D = _get_node3d(head_path, "../Model/Node/body/head")
@onready var snout2: Node3D = _get_node3d(snout_path, "../Model/Node/body/snout2")
@onready var foot_r: Node3D = _get_node3d(foot_r_path, "../Model/Node/body/foot_right")
@onready var foot_l: Node3D = _get_node3d(foot_l_path, "../Model/Node/body/foot_left")
@onready var prop: Node3D = _get_node3d(prop_path, "../Model/Node/body/head/propellor")

func _ready() -> void:
	if body_node != null:
		base_body_scale = body_node.scale
	if head != null:
		base_head_rot = head.rotation
	if snout2 != null:
		base_snout_rot = snout2.rotation

func _physics_process(delta: float) -> void:
	if body == null or body_node == null:
		return

	var hspeed: float = Vector2(body.velocity.x, body.velocity.z).length()
	var moving_weight: float = clamp(hspeed / max(move_speed, 0.01), 0.0, 1.0) * (1.0 if body.is_on_floor() else 0.0)

	anim_t += delta * max(hspeed, 0.05) * 2.0

	var foot_swing: float = sin(anim_t) * 0.3 * moving_weight
	if foot_r != null:
		foot_r.rotation.z = foot_swing
	if foot_l != null:
		foot_l.rotation.z = -foot_swing

	var head_wobble: float = sin(anim_t * 0.8) * 0.16 * moving_weight
	if head != null:
		head.rotation.x = base_head_rot.x + head_wobble

	var shoot_recoil: float = _get_shoot_recoil()
	if snout2 != null:
		snout2.rotation.x = base_snout_rot.x + (-0.35 * shoot_recoil)

	var charge_timer: float = _get_movement_value("charge_timer", 0.0)
	var charge_time: float = _get_movement_value("charge_time", 1.0)

	var squash: float = 0.0
	if charge_timer > 0.0 and body.is_on_floor():
		var prog: float = 1.0 - (charge_timer / charge_time)
		squash = 0.18 + prog * 0.10

	var target_scale: Vector3 = base_body_scale
	target_scale.y = base_body_scale.y * (1.0 - squash)
	target_scale.x = base_body_scale.x * (1.0 + squash)
	target_scale.z = base_body_scale.z * (1.0 + squash)
	body_node.scale = body_node.scale.lerp(target_scale, 12.0 * delta)

	var hover_timer: float = _get_movement_value("hover_timer", 0.0)
	var boost_timer: float = _get_movement_value("boost_timer", 0.0)

	var spin_speed: float = 0.0
	if not body.is_on_floor():
		spin_speed = prop_spin_fall
	if hover_timer > 0.0:
		spin_speed = prop_spin_hover
	if boost_timer > 0.0:
		spin_speed = prop_spin_boost
	if charge_timer > 0.0 and body.is_on_floor():
		spin_speed = lerp(0.0, prop_spin_hover, 1.0 - (charge_timer / charge_time))

	if prop != null:
		prop.rotation.y += spin_speed * delta

	if boost_timer > 0.0:
		spin_speed = prop_spin_boost
	elif charge_timer > 0.0 and body.is_on_floor():
		spin_speed = lerp(0.0, prop_spin_charge_max, 1.0 - (charge_timer / charge_time))

	if prop != null:
		prop.rotation.y += spin_speed * delta

func _get_movement_value(prop_name: String, fallback: float) -> float:
	if movement == null:
		return fallback
	var value = movement.get(prop_name)
	if value == null:
		return fallback
	return float(value)

func _get_shoot_recoil() -> float:
	if shooter == null:
		return 0.0
	var value = shooter.get("shoot_recoil")
	if value == null:
		return 0.0
	return float(value)

func _get_body() -> CharacterBody3D:
	if body_path != NodePath(""):
		return get_node_or_null(body_path) as CharacterBody3D
	if get_parent() is CharacterBody3D:
		return get_parent() as CharacterBody3D
	return get_node_or_null("..") as CharacterBody3D

func _get_node(path: NodePath) -> Node:
	if path != NodePath(""):
		return get_node_or_null(path)
	return null

func _get_node3d(path: NodePath, fallback: String) -> Node3D:
	if path != NodePath(""):
		return get_node_or_null(path) as Node3D
	return get_node_or_null(fallback) as Node3D
