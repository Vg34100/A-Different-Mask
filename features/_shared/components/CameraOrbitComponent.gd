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

var cam_yaw: float = 0.0
var cam_pitch: float = 0.0

@onready var spring_arm: SpringArm3D = _get_spring_arm()

func _ready() -> void:
	if spring_arm != null:
		cam_yaw = spring_arm.rotation.y
		cam_pitch = spring_arm.rotation.x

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
		cam_yaw -= event.relative.x * cam_sens
		cam_pitch -= event.relative.y * cam_sens
		cam_pitch = clamp(cam_pitch, cam_pitch_min, cam_pitch_max)

		if spring_arm != null:
			spring_arm.rotation.y = cam_yaw
			spring_arm.rotation.x = cam_pitch

func _process(delta: float) -> void:
	var x: float = Input.get_action_strength("camera_right") - Input.get_action_strength("camera_left")
	var y: float = Input.get_action_strength("camera_down") - Input.get_action_strength("camera_up")
	if invert_stick_y:
		y = -y

	if absf(x) > 0.01 or absf(y) > 0.01:
		cam_yaw -= x * stick_sens * delta
		cam_pitch -= y * stick_sens * delta
		cam_pitch = clamp(cam_pitch, cam_pitch_min, cam_pitch_max)
		if spring_arm != null:
			spring_arm.rotation.y = cam_yaw
			spring_arm.rotation.x = cam_pitch

	if Input.is_action_just_pressed("camera_zoom_in"):
		_adjust_zoom(-zoom_step)
	if Input.is_action_just_pressed("camera_zoom_out"):
		_adjust_zoom(zoom_step)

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
