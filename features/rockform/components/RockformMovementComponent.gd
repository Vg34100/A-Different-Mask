extends Node

@export var body_path: NodePath
@export var camera_path: NodePath
@export var model_root_path: NodePath
@export var torso_path: NodePath
@export var shake_path: NodePath

@export var move_speed: float = 3.0
@export var accel: float = 14.0
@export var air_accel: float = 6.0
@export var turn_speed: float = 6.0
@export var model_yaw_offset_deg: float = 180.0

@export var charge_time: float = 0.75
@export var roll_duration: float = 0.6
@export var roll_speed: float = 10.0
@export var roll_spin_speed: float = 18.0
@export var roll_bounce_speed: float = 6.0
@export var roll_stun_time: float = 0.25

@export var pound_lift_velocity: float = 4.5
@export var pound_down_speed: float = 18.0
@export var pound_cooldown: float = 0.5
@export var pound_anim_speed: float = 14.0
@export var pound_spin_speed: float = 18.0
@export var pound_shake_strength: float = 0.08
@export var pound_shake_time: float = 0.2

var charge_timer: float = 0.0
var roll_timer: float = 0.0
var pound_timer: float = 0.0
var pound_cooldown_timer: float = 0.0
var roll_stun_timer: float = 0.0
var pound_damage_timer: float = 0.0
var was_airborne: bool = false
var was_grounded: bool = false
var pound_state: int = 0 # 0 idle, 1 rising, 2 falling
var roll_angle: float = 0.0

var roll_dir: Vector3 = Vector3.ZERO
var walk_sfx_on: bool = false
var roll_sfx_on: bool = false

@onready var body: CharacterBody3D = _get_body()
@onready var cam: Camera3D = _get_camera()
var cam_override: Camera3D
var current_cam: Camera3D
@onready var model_root: Node3D = _get_model_root()
@onready var torso: Node3D = _get_torso()
@onready var shaker: Node = _get_shaker()

func _physics_process(delta: float) -> void:
	current_cam = cam_override if cam_override != null else cam
	if body == null or current_cam == null:
		return

	pound_cooldown_timer = max(pound_cooldown_timer - delta, 0.0)
	roll_stun_timer = max(roll_stun_timer - delta, 0.0)
	pound_damage_timer = max(pound_damage_timer - delta, 0.0)

	# gravity
	if not body.is_on_floor():
		body.velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta

	_update_charge_and_roll(delta)
	_update_pound(delta)
	_update_roll_group()
	_update_pound_group()

	_update_roll_sfx()

	if roll_timer <= 0.0 and roll_stun_timer <= 0.0:
		_apply_walk_move(delta)
	else:
		body.velocity.x = roll_dir.x * roll_speed
		body.velocity.z = roll_dir.z * roll_speed

	body.move_and_slide()
	_handle_roll_collisions()
	_update_roll_anim(delta)
	_update_pound_anim(delta)
	was_grounded = body.is_on_floor()

	if model_root != null:
		var hspeed: float = Vector2(body.velocity.x, body.velocity.z).length()
		_update_walk_sfx(hspeed)
		if hspeed > 0.05:
			var target_yaw: float = atan2(body.velocity.x, body.velocity.z) + deg_to_rad(model_yaw_offset_deg)
			model_root.rotation.y = lerp_angle(model_root.rotation.y, target_yaw, turn_speed * delta)
	else:
		var hspeed2: float = Vector2(body.velocity.x, body.velocity.z).length()
		_update_walk_sfx(hspeed2)

func _update_roll_group() -> void:
	if body == null:
		return
	if roll_timer > 0.0:
		if not body.is_in_group("damage_roll"):
			body.add_to_group("damage_roll")
	else:
		if body.is_in_group("damage_roll"):
			body.remove_from_group("damage_roll")

func _update_pound_group() -> void:
	if body == null:
		return
	# Keep damage active during fall AND for a moment after landing
	if pound_state == 2 or pound_damage_timer > 0.0:
		if not body.is_in_group("damage_pound"):
			body.add_to_group("damage_pound")
	else:
		if body.is_in_group("damage_pound"):
			body.remove_from_group("damage_pound")

func _apply_walk_move(delta: float) -> void:
	var input_vec: Vector2 = Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	)
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	var cam_forward: Vector3 = -current_cam.global_transform.basis.z
	cam_forward.y = 0.0
	cam_forward = cam_forward.normalized()

	var cam_right: Vector3 = current_cam.global_transform.basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()

	var move_dir: Vector3 = (cam_right * input_vec.x + cam_forward * input_vec.y)
	if move_dir.length() > 0.0:
		move_dir = move_dir.normalized()

	var target_hvel: Vector3 = move_dir * move_speed
	var current_hvel: Vector3 = Vector3(body.velocity.x, 0.0, body.velocity.z)
	var use_accel: float = accel if body.is_on_floor() else air_accel

	current_hvel = current_hvel.move_toward(target_hvel, use_accel * delta)
	body.velocity.x = current_hvel.x
	body.velocity.z = current_hvel.z

	if move_dir.length() > 0.0:
		roll_dir = move_dir

func _update_charge_and_roll(delta: float) -> void:
	if roll_timer > 0.0:
		roll_timer -= delta
		if roll_timer < 0.0:
			roll_timer = 0.0
		return

	if body.is_on_floor() and Input.is_action_just_pressed("ability_charge"):
		charge_timer = charge_time

	if charge_timer > 0.0:
		charge_timer -= delta
		if Input.is_action_just_released("ability_charge") or charge_timer <= 0.0:
			charge_timer = 0.0
			roll_timer = roll_duration
			roll_stun_timer = 0.0
			if roll_dir == Vector3.ZERO:
				roll_dir = -model_root.global_transform.basis.z if model_root != null else Vector3.FORWARD

func _update_pound(delta: float) -> void:
	if pound_timer > 0.0:
		pound_timer -= delta
		if pound_timer < 0.0:
			pound_timer = 0.0

	if Input.is_action_just_pressed("ability_shoot") and pound_cooldown_timer <= 0.0:
		pound_cooldown_timer = pound_cooldown
		pound_timer = 0.25
		was_airborne = false
		pound_state = 1
		if body.is_on_floor():
			body.velocity.y = pound_lift_velocity
		else:
			body.velocity.y = -pound_down_speed

	if pound_state == 1 and not body.is_on_floor():
		was_airborne = true
		if body.velocity.y <= 0.0:
			pound_state = 2
			body.velocity.y = -pound_down_speed
	elif pound_state == 2:
			body.velocity.y = min(body.velocity.y, -pound_down_speed)
			if body.is_on_floor() or was_grounded:  # Check if we just landed
				pound_state = 0
				pound_timer = 0.0
				pound_damage_timer = 0.35  # Increased from 0.25 to give more time
				if shaker != null and shaker.has_method("shake"):
					shaker.call("shake", pound_shake_time, pound_shake_strength)
				_play_sfx("play_rock_slam")

func _handle_roll_collisions() -> void:
	if roll_timer <= 0.0:
		return
	var count: int = body.get_slide_collision_count()
	if count <= 0:
		return
	for i in range(count):
		var col: KinematicCollision3D = body.get_slide_collision(i)
		if col == null:
			continue
		var n: Vector3 = col.get_normal()
		if abs(n.y) < 0.2:
			roll_timer = 0.0
			roll_stun_timer = roll_stun_time
			body.velocity = (-n * roll_bounce_speed) + Vector3(0.0, 2.0, 0.0)
			if torso != null:
				torso.rotation.x = deg_to_rad(82.0)
			return

func _update_roll_anim(delta: float) -> void:
	if torso == null:
		return
	if roll_timer > 0.0:
		# Roll forward like a wheel (around local X)
		var spin_dir: float = sign(body.velocity.dot(model_root.global_transform.basis.z))
		if spin_dir == 0.0:
			spin_dir = 1.0
		roll_angle += roll_spin_speed * delta * spin_dir
		torso.rotation.x = roll_angle
	elif roll_stun_timer <= 0.0:
		roll_angle = lerp(roll_angle, 0.0, 8.0 * delta)
		torso.rotation.x = roll_angle

func _update_pound_anim(delta: float) -> void:
	if torso == null:
		return
	if pound_state > 0:
		# Spin forward while in the air, then reset on landing
		if not body.is_on_floor():
			torso.rotation.x += pound_spin_speed * delta
		elif was_airborne:
			torso.rotation.x = lerp(torso.rotation.x, 0.0, pound_anim_speed * delta)
	elif roll_timer <= 0.0 and roll_stun_timer <= 0.0:
		torso.rotation.x = lerp(torso.rotation.x, 0.0, 8.0 * delta)

func _update_walk_sfx(hspeed: float) -> void:
	var should_walk: bool = body.is_on_floor() and hspeed > 0.2 and roll_timer <= 0.0
	if should_walk and not walk_sfx_on:
		_play_sfx("start_rock_walk")
		walk_sfx_on = true
	elif not should_walk and walk_sfx_on:
		_play_sfx("stop_rock_walk")
		walk_sfx_on = false

func _update_roll_sfx() -> void:
	if roll_timer > 0.0 and not roll_sfx_on:
		_play_sfx("play_rock_roll_start")
		roll_sfx_on = true
	elif roll_timer <= 0.0 and roll_sfx_on:
		_play_sfx("play_rock_roll_stop")
		roll_sfx_on = false

func _get_body() -> CharacterBody3D:
	if body_path != NodePath(""):
		return get_node_or_null(body_path) as CharacterBody3D
	if get_parent() is CharacterBody3D:
		return get_parent() as CharacterBody3D
	return get_node_or_null("..") as CharacterBody3D

func _get_camera() -> Camera3D:
	if camera_path != NodePath(""):
		return get_node_or_null(camera_path) as Camera3D
	return get_node_or_null("../SpringArm3D/Camera3D") as Camera3D

func set_camera_override(new_cam: Camera3D) -> void:
	cam_override = new_cam

func _get_model_root() -> Node3D:
	if model_root_path != NodePath(""):
		return get_node_or_null(model_root_path) as Node3D
	return get_node_or_null("../Model/Node") as Node3D

func _get_torso() -> Node3D:
	if torso_path != NodePath(""):
		return get_node_or_null(torso_path) as Node3D
	return get_node_or_null("../Model/Node/body/torso") as Node3D

func _get_shaker() -> Node:
	if shake_path != NodePath(""):
		return get_node_or_null(shake_path)
	var nodes: Array = get_tree().get_nodes_in_group("camera_shake")
	return nodes[0] if nodes.size() > 0 else null

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
