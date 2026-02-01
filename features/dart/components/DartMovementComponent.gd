extends Node

@export var body_path: NodePath
@export var camera_path: NodePath
@export var model_root_path: NodePath

@export var move_speed: float = 4.0
@export var accel: float = 18.0
@export var air_accel: float = 18.0

@export var jump_velocity: float = 3.0

@export var model_yaw_offset_deg: float = 180.0

@export var charge_time: float = 0.9
@export var charge_slow_mult: float = 0.35

@export var boost_time: float = 0.25
@export var boost_lift_velocity: float = 7.0

@export var hover_time: float = 3.5
@export var hover_gravity_mult: float = 0.35
@export var hover_terminal_fall: float = 6.0

@export var hover_move_speed: float = 5.5
@export var hover_air_accel: float = 22.0

var hover_timer: float = 0.0
var charge_timer: float = 0.0
var boost_timer: float = 0.0
var hover_mode: bool = false
var wind_active: bool = false
var wind_lift_velocity: float = 0.0
var hover_multiplier: float = 1.0
var hover_mult_timer: float = 0.0
var hover_time_base: float = 0.0
var ring_boost_timer: float = 0.0
var ring_boost_dir: Vector3 = Vector3.ZERO
var ring_boost_speed: float = 0.0
var walk_sfx_on: bool = false
var hover_sfx_on: bool = false
var charge_sfx_on: bool = false

@onready var body: CharacterBody3D = _get_body()
@onready var cam: Camera3D = _get_camera()
var cam_override: Camera3D
var current_cam: Camera3D
@onready var model_root: Node3D = _get_model_root()

func _physics_process(delta: float) -> void:
	current_cam = cam_override if cam_override != null else cam
	if body == null or current_cam == null:
		return
	if hover_time_base <= 0.0:
		hover_time_base = hover_time
	if hover_mult_timer > 0.0:
		hover_mult_timer = max(hover_mult_timer - delta, 0.0)
		if hover_mult_timer <= 0.0:
			hover_multiplier = 1.0
			hover_time = hover_time_base
	if ring_boost_timer > 0.0:
		ring_boost_timer = max(ring_boost_timer - delta, 0.0)
		if ring_boost_timer <= 0.0:
			ring_boost_dir = Vector3.ZERO
			ring_boost_speed = 0.0

	if hover_timer > 0.0 and not body.is_on_floor():
		hover_timer -= delta
	elif body.is_on_floor():
		hover_timer = 0.0
	hover_mode = (hover_timer > 0.0 or wind_active) and not body.is_on_floor()
	if hover_mode and not hover_sfx_on:
		_play_sfx("play_dart_hover_start")
		hover_sfx_on = true
	elif not hover_mode and hover_sfx_on:
		_play_sfx("play_dart_hover_stop")
		hover_sfx_on = false

	if body.is_on_floor():
		hover_mode = false
		boost_timer = 0.0

	_update_charge_and_boost(delta)
	_apply_vertical_physics(delta)

	if body.is_on_floor() and Input.is_action_just_pressed("jump"):
		body.velocity.y = jump_velocity

	var input_vec: Vector2 = Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	)
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()
	var has_move_input: bool = input_vec.length() > 0.05

	var cam_forward: Vector3 = -current_cam.global_transform.basis.z
	cam_forward.y = 0.0
	cam_forward = cam_forward.normalized()

	var cam_right: Vector3 = current_cam.global_transform.basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()

	var move_dir: Vector3 = (cam_right * input_vec.x + cam_forward * input_vec.y)
	if move_dir.length() > 0.0:
		move_dir = move_dir.normalized()

	var slow_mult: float = 1.0
	if charge_timer > 0.0 and body.is_on_floor():
		slow_mult = charge_slow_mult

	var target_speed: float = move_speed * slow_mult
	var target_hvel: Vector3 = move_dir * target_speed

	if hover_mode or boost_timer > 0.0:
		target_hvel = move_dir * hover_move_speed
	if ring_boost_timer > 0.0 and ring_boost_dir != Vector3.ZERO:
		target_hvel += ring_boost_dir * ring_boost_speed

	var current_hvel: Vector3 = Vector3(body.velocity.x, 0.0, body.velocity.z)
	var use_accel: float = accel if body.is_on_floor() else air_accel

	if hover_mode or boost_timer > 0.0:
		use_accel = hover_air_accel

	current_hvel = current_hvel.move_toward(target_hvel, use_accel * delta)
	body.velocity.x = current_hvel.x
	body.velocity.z = current_hvel.z

	body.move_and_slide()

	if model_root != null:
		var hspeed: float = Vector2(body.velocity.x, body.velocity.z).length()
		_update_walk_sfx(hspeed)
		if hspeed > 0.05 and has_move_input:
			var target_yaw: float = atan2(body.velocity.x, body.velocity.z) + deg_to_rad(model_yaw_offset_deg)
			model_root.rotation.y = lerp_angle(model_root.rotation.y, target_yaw, 10.0 * delta)
	else:
		var hspeed2: float = Vector2(body.velocity.x, body.velocity.z).length()
		_update_walk_sfx(hspeed2)

func _update_charge_and_boost(delta: float) -> void:
	if not body.is_on_floor():
		charge_timer = 0.0
		if charge_sfx_on:
			_play_sfx("play_dart_charge_stop")
			charge_sfx_on = false
		return

	if Input.is_action_just_pressed("ability_charge") and charge_timer <= 0.0 and boost_timer <= 0.0 and hover_timer <= 0.0:
		charge_timer = charge_time
		_play_sfx("play_dart_charge")
		charge_sfx_on = true

	if charge_timer > 0.0:
		charge_timer -= delta
		if charge_timer <= 0.0:
			charge_timer = 0.0
			boost_timer = boost_time
			hover_timer = hover_time
			body.velocity.y = boost_lift_velocity
			if charge_sfx_on:
				_play_sfx("play_dart_charge_stop")
				charge_sfx_on = false
			_play_sfx("play_dart_boost")
			_play_sfx("play_dart_boost_liftoff")

	if boost_timer > 0.0:
		boost_timer -= delta
		if boost_timer < 0.0:
			boost_timer = 0.0

func _apply_vertical_physics(delta: float) -> void:
	var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))

	if body.is_on_floor() and not wind_active:
		return

	if wind_active:
		body.velocity.y = max(body.velocity.y, wind_lift_velocity)
	if hover_timer > 0.0:
		body.velocity.y -= gravity * hover_gravity_mult * delta
		if body.velocity.y < -hover_terminal_fall:
			body.velocity.y = -hover_terminal_fall
	else:
		body.velocity.y -= gravity * delta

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

func refresh_hover(new_time: float = -1.0) -> void:
	if new_time < 0.0:
		hover_timer = hover_time
	else:
		hover_timer = max(hover_timer, new_time)

func add_hover_time(amount: float = 1.5) -> void:
	hover_timer = max(hover_timer, 0.0) + amount

func set_wind(active: bool, lift_velocity: float) -> void:
	wind_active = active
	wind_lift_velocity = lift_velocity

func boost_hover(extra_time: float = 2.5, refresh_full: bool = true) -> void:
	if refresh_full:
		hover_timer = max(hover_timer, hover_time) + extra_time
	else:
		hover_timer = max(hover_timer, 0.0) + extra_time

func set_hover_multiplier(mult: float, duration: float = 2.5) -> void:
	hover_multiplier = max(mult, 1.0)
	hover_mult_timer = max(duration, 0.0)
	hover_time = hover_time_base * hover_multiplier

func add_horizontal_boost(strength: float = 7.5, duration: float = 0.6, direction: Vector3 = Vector3.ZERO) -> void:
	var dir: Vector3 = direction
	if dir == Vector3.ZERO:
		var use_cam: Camera3D = cam_override if cam_override != null else cam
		if use_cam != null:
			dir = -use_cam.global_transform.basis.z
		else:
			dir = -body.global_transform.basis.z
	dir.y = 0.0
	if dir.length() == 0.0:
		return
	dir = dir.normalized()
	ring_boost_dir = dir
	ring_boost_speed = strength
	ring_boost_timer = max(duration, 0.0)

func _update_walk_sfx(hspeed: float) -> void:
	var should_walk: bool = body.is_on_floor() and hspeed > 0.2
	if should_walk and not walk_sfx_on:
		_play_sfx("start_dart_walk")
		walk_sfx_on = true
	elif not should_walk and walk_sfx_on:
		_play_sfx("stop_dart_walk")
		walk_sfx_on = false

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)

func _get_model_root() -> Node3D:
	if model_root_path != NodePath(""):
		return get_node_or_null(model_root_path) as Node3D
	return get_node_or_null("../Model/Node") as Node3D
