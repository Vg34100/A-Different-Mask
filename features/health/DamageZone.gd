extends Area3D

@export var damage: int = 1
@export var cooldown: float = 0.8

var can_hit: bool = true

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if not can_hit:
		return
	if body.is_in_group("controllable"):
		can_hit = false
		var game: Node = _get_game()
		if game != null and game.has_method("damage_active"):
			game.call("damage_active", damage)
		await get_tree().create_timer(cooldown).timeout
		can_hit = true

func _get_game() -> Node:
	var games: Array = get_tree().get_nodes_in_group("game_manager")
	return games[0] if games.size() > 0 else null
