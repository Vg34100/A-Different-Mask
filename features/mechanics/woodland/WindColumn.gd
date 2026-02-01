extends Area3D
class_name WoodlandWindColumn

@export var lift_velocity: float = 6.5
@export var refresh_rate: float = 0.1
@export var visual_height: float = 4.0

var active_body: Node = null
var refresh_timer: float = 0.0

func _ready() -> void:
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	if active_body == null:
		return
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = refresh_rate
		_call_dart_method(active_body, "refresh_hover")
	_call_dart_method(active_body, "set_wind", true, lift_velocity)

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("controllable"):
		return
	active_body = body
	refresh_timer = 0.0

func _on_body_exited(body: Node) -> void:
	if body == active_body:
		_call_dart_method(active_body, "set_wind", false, 0.0)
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
