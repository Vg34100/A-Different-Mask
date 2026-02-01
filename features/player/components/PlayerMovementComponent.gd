extends Node

@export var body_path: NodePath
@export var camera_path: NodePath
@export var model_root_path: NodePath

@export var move_speed: float = 7.0
@export var accel: float = 25.0
@export var air_accel: float = 10.0

@export var jump_velocity: float = 7.0
@export var turn_speed: float = 12.0
@export var model_yaw_offset_deg: float = 180.0

@export var coyote_time: float = 0.10
@export var jump_buffer: float = 0.10
@export var jump_cut: float = 0.5

var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0

@onready var body: CharacterBody3D = _get_body()
@onready var cam: Camera3D = _get_camera()
var cam_override: Camera3D
var current_cam: Camera3D
@onready var model_root: Node3D = _get_model_root()
var walk_sfx_on: bool = false

func _physics_process(delta: float) -> void:
	current_cam = cam_override if cam_override != null else cam
	if body == null or current_cam == null:
		return

	if body.is_on_floor():
		coyote_timer = coyote_time
	else:
		coyote_timer = max(coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer
	else:
		jump_buffer_timer = max(jump_buffer_timer - delta, 0.0)

	if not body.is_on_floor():
		body.velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta

	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		body.velocity.y = jump_velocity
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		_play_sfx("play_player_jump")
	if Input.is_action_just_released("jump") and body.velocity.y > 0.0:
		body.velocity.y *= jump_cut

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

	body.move_and_slide()

	if model_root != null:
		var hspeed: float = Vector2(body.velocity.x, body.velocity.z).length()
		_update_walk_sfx(hspeed)
		if hspeed > 0.05:
			var target_yaw: float = atan2(body.velocity.x, body.velocity.z) + deg_to_rad(model_yaw_offset_deg)
			model_root.rotation.y = lerp_angle(model_root.rotation.y, target_yaw, turn_speed * delta)
	else:
		var hspeed2: float = Vector2(body.velocity.x, body.velocity.z).length()
		_update_walk_sfx(hspeed2)

func _update_walk_sfx(hspeed: float) -> void:
	var should_walk: bool = body.is_on_floor() and hspeed > 0.2
	if should_walk and not walk_sfx_on:
		_play_sfx("start_player_walk")
		walk_sfx_on = true
	elif not should_walk and walk_sfx_on:
		_play_sfx("stop_player_walk")
		walk_sfx_on = false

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

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
