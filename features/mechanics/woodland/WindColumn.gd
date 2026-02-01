@tool
extends Area3D
class_name WoodlandWindColumn

@export var lift_velocity: float = 6.5
@export var refresh_rate: float = 0.1
@export var lift_height: float = 4.0: set = set_lift_height

var active_body: Node = null
var refresh_timer: float = 0.0
var base_y: float = 0.0
@onready var shape: CollisionShape3D = $CollisionShape3D

func _ready() -> void:
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_update_shape()
	base_y = global_transform.origin.y

func _process(delta: float) -> void:
	if active_body == null:
		return
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = refresh_rate
		_call_dart_method(active_body, "refresh_hover")
	if _is_within_height(active_body):
		_call_dart_method(active_body, "set_wind", true, lift_velocity)
	else:
		_call_dart_method(active_body, "set_wind", false, 0.0)

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("controllable"):
		return
	active_body = body
	refresh_timer = 0.0
	_play_sfx("play_wind_start")
	if lift_height <= 0.0:
		base_y = global_transform.origin.y

func _on_body_exited(body: Node) -> void:
	if body == active_body:
		_call_dart_method(active_body, "set_wind", false, 0.0)
		_play_sfx("play_wind_stop")
		active_body = null

func _call_dart_method(body: Node, method: StringName, arg1 = null, arg2 = null) -> void:
	if body == null:
		return
	var direct := body.get_node_or_null("Movement")
	if direct != null and direct.has_method(method):
		if arg1 == null:
			direct.call(method)
		elif arg2 == null:
			direct.call(method, arg1)
		else:
			direct.call(method, arg1, arg2)
		return
	var nodes := body.find_children("*", "Node", true, false)
	for n in nodes:
		if n.has_method(method):
			if arg1 == null:
				n.call(method)
			elif arg2 == null:
				n.call(method, arg1)
			else:
				n.call(method, arg1, arg2)
			return

func _update_shape() -> void:
	if shape == null or not (shape.shape is CylinderShape3D):
		return
	var cyl: CylinderShape3D = shape.shape as CylinderShape3D
	var h: float = max(0.1, lift_height)
	cyl.height = h
	shape.transform.origin.y = h * 0.5

func _is_within_height(body: Node) -> bool:
	if lift_height <= 0.0:
		return true
	if body is Node3D:
		var y: float = (body as Node3D).global_transform.origin.y
		return y <= base_y + lift_height
	return true

func set_lift_height(value: float) -> void:
	lift_height = value
	_update_shape()

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
