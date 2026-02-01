extends Node

@export var body_path: NodePath
@export var torso_path: NodePath
@export var head_path: NodePath
@export var arm_r_path: NodePath
@export var arm_l_path: NodePath
@export var leg_r_path: NodePath
@export var leg_l_path: NodePath
@export var foot_r_path: NodePath
@export var foot_l_path: NodePath

@export var move_speed: float = 3.0
@export var sway_strength: float = 0.3
@export var bob_amount: float = 0.05
@export var anim_speed_scale: float = 1.6

var anim_t: float = 0.0
var base_torso_y: float = 0.0
var base_head_rot: Vector3

@onready var body: CharacterBody3D = _get_body()
@onready var torso: Node3D = _get_node3d(torso_path, "../Model/Node/body/torso")
@onready var head: Node3D = _get_node3d(head_path, "../Model/Node/body/torso/head")
@onready var arm_r: Node3D = _get_node3d(arm_r_path, "../Model/Node/body/torso/arm_right")
@onready var arm_l: Node3D = _get_node3d(arm_l_path, "../Model/Node/body/torso/arm_left")
@onready var leg_r: Node3D = _get_node3d(leg_r_path, "../Model/Node/body/torso/leg_r")
@onready var leg_l: Node3D = _get_node3d(leg_l_path, "../Model/Node/body/torso/leg_l")
@onready var foot_r: Node3D = _get_node3d(foot_r_path, "../Model/Node/body/torso/leg_r/foot_r")
@onready var foot_l: Node3D = _get_node3d(foot_l_path, "../Model/Node/body/torso/leg_l/foot_l")

func _ready() -> void:
	if torso != null:
		base_torso_y = torso.position.y
	if head != null:
		base_head_rot = head.rotation

func _physics_process(delta: float) -> void:
	if body == null:
		return

	var hspeed: float = Vector2(body.velocity.x, body.velocity.z).length()
	var move_weight: float = clamp(hspeed / max(move_speed, 0.01), 0.0, 1.0) * (1.0 if body.is_on_floor() else 0.0)

	anim_t += delta * max(hspeed, 0.05) * anim_speed_scale

	var sway: float = sin(anim_t) * sway_strength * move_weight
	var bob: float = abs(sin(anim_t)) * bob_amount * move_weight

	if arm_r != null:
		arm_r.rotation.x = sway
	if arm_l != null:
		arm_l.rotation.x = -sway
	if leg_r != null:
		leg_r.rotation.x = -sway
	if leg_l != null:
		leg_l.rotation.x = sway
	if foot_r != null:
		foot_r.rotation.x = -sway * 0.6
	if foot_l != null:
		foot_l.rotation.x = sway * 0.6

	if torso != null:
		torso.position.y = base_torso_y + bob
	if head != null:
		head.rotation.x = base_head_rot.x + (sway * 0.2)

func _get_body() -> CharacterBody3D:
	if body_path != NodePath(""):
		return get_node_or_null(body_path) as CharacterBody3D
	if get_parent() is CharacterBody3D:
		return get_parent() as CharacterBody3D
	return get_node_or_null("..") as CharacterBody3D

func _get_node3d(path: NodePath, fallback: String) -> Node3D:
	if path != NodePath(""):
		return get_node_or_null(path) as Node3D
	return get_node_or_null(fallback) as Node3D
