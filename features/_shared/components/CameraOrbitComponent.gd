extends Node

@export var spring_arm_path: NodePath
@export var cam_sens: float = 0.003
@export var cam_pitch_min: float = deg_to_rad(-50.0)
@export var cam_pitch_max: float = deg_to_rad(15.0)
@export var zoom_min: float = 2.5
@export var zoom_max: float = 10.0
@export var zoom_step: float = 0.6
@export var stick_sens: float = 2.6
@export var invert_stick_y: bool = false
@export var rotation_lag: float = 10.0

var cam_yaw: float = 0.0
var cam_pitch: float = 0.0
var target_yaw: float = 0.0
var target_pitch: float = 0.0

@onready var spring_arm: SpringArm3D = _get_spring_arm()

func _ready() -> void:
	if spring_arm != null:
		cam_yaw = spring_arm.rotation.y
		cam_pitch = spring_arm.rotation.x
		target_yaw = cam_yaw
		target_pitch = cam_pitch

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_adjust_zoom(-zoom_step)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_adjust_zoom(zoom_step)

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		target_yaw -= event.relative.x * cam_sens
		target_pitch -= event.relative.y * cam_sens
		target_pitch = clamp(target_pitch, cam_pitch_min, cam_pitch_max)

func _process(delta: float) -> void:
	var x: float = Input.get_action_strength("camera_right") - Input.get_action_strength("camera_left")
	var y: float = Input.get_action_strength("camera_down") - Input.get_action_strength("camera_up")
	if invert_stick_y:
		y = -y

	if absf(x) > 0.01 or absf(y) > 0.01:
		target_yaw -= x * stick_sens * delta
		target_pitch -= y * stick_sens * delta
		target_pitch = clamp(target_pitch, cam_pitch_min, cam_pitch_max)

	if Input.is_action_just_pressed("camera_zoom_in"):
		_adjust_zoom(-zoom_step)
	if Input.is_action_just_pressed("camera_zoom_out"):
		_adjust_zoom(zoom_step)
	if spring_arm != null:
		var lag: float = max(0.0, rotation_lag)
		if lag <= 0.0:
			cam_yaw = target_yaw
			cam_pitch = target_pitch
		else:
			cam_yaw = lerp_angle(cam_yaw, target_yaw, lag * delta)
			cam_pitch = lerp(cam_pitch, target_pitch, lag * delta)
		spring_arm.rotation.y = cam_yaw
		spring_arm.rotation.x = cam_pitch

func _adjust_zoom(delta: float) -> void:
	if spring_arm == null:
		return
	var next_len: float = clamp(spring_arm.spring_length + delta, zoom_min, zoom_max)
	spring_arm.spring_length = next_len

func _get_spring_arm() -> SpringArm3D:
	if spring_arm_path != NodePath(""):
		return get_node_or_null(spring_arm_path) as SpringArm3D
	if get_parent() is SpringArm3D:
		return get_parent() as SpringArm3D
	return get_node_or_null("../SpringArm3D") as SpringArm3D
