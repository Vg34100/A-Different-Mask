extends Node

@export var body_path: NodePath
@export var torso_path: NodePath
@export var head_path: NodePath
@export var arm_r_path: NodePath
@export var arm_l_path: NodePath
@export var leg_r_path: NodePath
@export var leg_l_path: NodePath

@export var move_speed: float = 7.0
@export var anim_strength: float = 0.6
@export var anim_bob_amount: float = 0.02
@export var anim_speed_scale: float = 2.5
@export var punch_duration: float = 0.18
@export var punch_angle: float = -1.2
@export var punch_lerp_speed: float = 16.0

var anim_t: float = 0.0
var base_torso_y: float = 0.0
var punch_timer: float = 0.0

@onready var body: CharacterBody3D = _get_body()
@onready var torso: Node3D = _get_node3d(torso_path, "../Model/Node/body/torso")
@onready var head: Node3D = _get_node3d(head_path, "../Model/Node/body/head2")
@onready var arm_r: Node3D = _get_node3d(arm_r_path, "../Model/Node/body/torso/arms/right")
@onready var arm_l: Node3D = _get_node3d(arm_l_path, "../Model/Node/body/torso/arms/left")
@onready var leg_r: Node3D = _get_node3d(leg_r_path, "../Model/Node/body/legs/rightleg")
@onready var leg_l: Node3D = _get_node3d(leg_l_path, "../Model/Node/body/legs/leftleg")

func _ready() -> void:
	if torso != null:
		base_torso_y = torso.position.y

func _physics_process(delta: float) -> void:
	if body == null or torso == null or head == null:
		return

	var hspeed: float = Vector2(body.velocity.x, body.velocity.z).length()
	var run_weight: float = clamp(hspeed / move_speed, 0.0, 1.0) * (1.0 if body.is_on_floor() else 0.0)
	var air_weight: float = 0.0 if body.is_on_floor() else 1.0

	anim_t += delta * max(hspeed, 0.05) * anim_speed_scale

	var swing_run: float = sin(anim_t) * anim_strength * run_weight
	var bob: float = abs(sin(anim_t)) * anim_bob_amount * run_weight

	if arm_r != null:
		arm_r.rotation.x = swing_run
	if arm_l != null:
		arm_l.rotation.x = -swing_run
	if leg_r != null:
		leg_r.rotation.x = -swing_run
	if leg_l != null:
		leg_l.rotation.x = swing_run

	torso.position.y = base_torso_y + bob
	head.rotation.x = -swing_run * 0.15

	if air_weight > 0.0:
		var jump_pose_arm: float = -1.2
		var jump_pose_leg: float = 1.0

		var blend: float = 0.35
		if arm_r != null:
			arm_r.rotation.x = lerp(arm_r.rotation.x, jump_pose_arm, blend)
		if arm_l != null:
			arm_l.rotation.x = lerp(arm_l.rotation.x, jump_pose_arm, blend)
		if leg_r != null:
			leg_r.rotation.x = lerp(leg_r.rotation.x, jump_pose_leg, blend)
		if leg_l != null:
			leg_l.rotation.x = lerp(leg_l.rotation.x, jump_pose_leg, blend)

		torso.position.y = lerp(torso.position.y, base_torso_y, blend)

	if punch_timer > 0.0:
		punch_timer = max(punch_timer - delta, 0.0)
		if arm_r != null:
			arm_r.rotation.x = lerp(arm_r.rotation.x, punch_angle, punch_lerp_speed * delta)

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

func trigger_punch() -> void:
	punch_timer = punch_duration
