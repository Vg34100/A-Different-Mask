extends Area3D

@export var active_color: Color = Color(0.2, 0.9, 0.4, 1)
@export var inactive_color: Color = Color(0.6, 0.6, 0.6, 1)

@onready var mesh: MeshInstance3D = $MeshInstance3D
var activated: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_update_color()

func _on_body_entered(body: Node) -> void:
	if activated:
		return
	if body.is_in_group("controllable"):
		activated = true
		_update_color()
		var game: Node = _get_game()
		if game != null and game.has_method("set_checkpoint"):
			game.call("set_checkpoint", global_transform)

func _update_color() -> void:
	if mesh == null:
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = active_color if activated else inactive_color
	mesh.material_override = mat

func _get_game() -> Node:
	var games: Array = get_tree().get_nodes_in_group("game_manager")
	return games[0] if games.size() > 0 else null
