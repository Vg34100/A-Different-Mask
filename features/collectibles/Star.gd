extends Area3D

@export var value: int = 1
@export var spin_speed: float = 1.5
@export var bob_height: float = 0.12
@export var bob_speed: float = 1.6

@onready var model: Node3D = $Model
var base_y: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if model != null:
		base_y = model.position.y

func _process(delta: float) -> void:
	if model == null:
		return
	model.rotate_y(spin_speed * delta)
	model.position.y = base_y + sin(Time.get_ticks_msec() * 0.001 * bob_speed) * bob_height

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("controllable"):
		var game: Node = _get_game()
		if game != null and game.has_method("add_star"):
			game.call("add_star", value)
		_play_sfx("play_star")
		queue_free()

func _get_game() -> Node:
	var games: Array = get_tree().get_nodes_in_group("game_manager")
	return games[0] if games.size() > 0 else null

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)
