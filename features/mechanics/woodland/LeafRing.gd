extends Area3D

@export var extra_hover_time: float = 2.5
@export var cooldown: float = 0.4

var cooldown_timer: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	cooldown_timer = max(cooldown_timer - delta, 0.0)

func _on_body_entered(body: Node) -> void:
	if cooldown_timer > 0.0:
		return
	if not body.is_in_group("controllable"):
		return
	cooldown_timer = cooldown
	_call_dart_method(body, "add_hover_time", extra_hover_time)

func _call_dart_method(body: Node, method: StringName, arg1 = null) -> void:
	if body == null:
		return
	var nodes := body.find_children("*", "Node", true, false)
	for n in nodes:
		if n.has_method(method):
			if arg1 == null:
				n.call(method)
			else:
				n.call(method, arg1)
			return
