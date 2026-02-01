extends Control

@export var heart_count: int = 3

@onready var hearts: Array = $PanelContainer/MarginContainer/VBoxContainer/Hearts.get_children()
@onready var coin_label: Label = $PanelContainer/MarginContainer/VBoxContainer/Stats/Coins
@onready var star_label: Label = $PanelContainer/MarginContainer/VBoxContainer/Stats/Stars

func _ready() -> void:
	_update_hearts(heart_count, heart_count)
	_update_coins(0)
	_update_stars(0)
	call_deferred("_bind_game")

func _get_game() -> Node:
	var games: Array = get_tree().get_nodes_in_group("game_manager")
	return games[0] if games.size() > 0 else null

func _update_hearts(current: int, max_hp: int) -> void:
	for i in range(hearts.size()):
		var rect: ColorRect = hearts[i] as ColorRect
		if rect == null:
			continue
		rect.visible = i < max_hp
		if i < current:
			rect.color = Color(0.9, 0.2, 0.2, 1)
		else:
			rect.color = Color(0.2, 0.2, 0.2, 1)

func _update_coins(count: int) -> void:
	coin_label.text = "Coins: " + str(count)

func _update_stars(count: int) -> void:
	star_label.text = "Stars: " + str(count)

func _bind_game() -> void:
	var game: Node = _get_game()
	if game == null:
		await get_tree().process_frame
		call_deferred("_bind_game")
		return
	if game.has_signal("coins_changed"):
		game.coins_changed.connect(_update_coins)
	if game.has_signal("stars_changed"):
		game.stars_changed.connect(_update_stars)
	if game.has_signal("health_changed"):
		game.health_changed.connect(_update_hearts)
