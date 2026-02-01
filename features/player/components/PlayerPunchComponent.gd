extends Node

@export var area_path: NodePath
@export var animation_path: NodePath
@export var active_time: float = 0.12
@export var cooldown: float = 0.25

var active_timer: float = 0.0
var cooldown_timer: float = 0.0

@onready var hit_area: Area3D = _get_area()
@onready var anim: Node = _get_anim()

func _ready() -> void:
	if hit_area != null:
		hit_area.monitoring = false
		hit_area.add_to_group("damage_punch")

func _physics_process(delta: float) -> void:
	cooldown_timer = max(cooldown_timer - delta, 0.0)
	if active_timer > 0.0:
		active_timer = max(active_timer - delta, 0.0)
		if active_timer <= 0.0 and hit_area != null:
			hit_area.monitoring = false

	if Input.is_action_just_pressed("ability_shoot") and cooldown_timer <= 0.0:
		cooldown_timer = cooldown
		active_timer = active_time
		if hit_area != null:
			hit_area.monitoring = true
		if anim != null and anim.has_method("trigger_punch"):
			anim.call("trigger_punch")
		_play_sfx("play_player_punch")

func _get_area() -> Area3D:
	if area_path != NodePath(""):
		return get_node_or_null(area_path) as Area3D
	return get_node_or_null("../PunchArea") as Area3D

func _get_anim() -> Node:
	if animation_path != NodePath(""):
		return get_node_or_null(animation_path)
	return get_node_or_null("../Animation")

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
