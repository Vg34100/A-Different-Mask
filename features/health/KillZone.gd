extends Area3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("controllable"):
		var game: Node = _get_game()
		if game != null and game.has_method("respawn"):
			game.call("respawn")

func _get_game() -> Node:
	var games: Array = get_tree().get_nodes_in_group("game_manager")
	return games[0] if games.size() > 0 else null
