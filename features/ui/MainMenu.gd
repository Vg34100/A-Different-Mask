extends Control

@onready var main_panel: Control = $Root/MainPanel
@onready var level_panel: Control = $Root/LevelPanel
@onready var info_panel: Control = $Root/InfoPanel

@onready var info_text: RichTextLabel = $Root/InfoPanel/Margin/VBox/InfoText

func _ready() -> void:
	_show_main()
	info_text.text = _build_info_text()

func _on_load_pressed() -> void:
	_show_levels()

func _on_info_pressed() -> void:
	_show_info()

func _on_exit_pressed() -> void:
	get_tree().quit()

func _on_back_from_levels() -> void:
	_show_main()

func _on_back_from_info() -> void:
	_show_main()

func _on_play_zoo() -> void:
	get_tree().change_scene_to_file("res://features/game/Game.tscn")

func _on_play_woodland() -> void:
	get_tree().change_scene_to_file("res://features/game/world/woodland.tscn")

func _show_main() -> void:
	main_panel.visible = true
	level_panel.visible = false
	info_panel.visible = false

func _show_levels() -> void:
	main_panel.visible = false
	level_panel.visible = true
	info_panel.visible = false

func _show_info() -> void:
	main_panel.visible = false
	level_panel.visible = false
	info_panel.visible = true

func _build_info_text() -> String:
	return """
PLAYER
- Move / Jump
- Punch (Ability Shoot)
- Revert to player (Q)

DART
- Hover (charge + glide)
- Shoot dart (Ability Shoot)
- Boost lift (Ability Charge)

ROCKFORM
- Roll (Ability Charge)
- Ground Pound (Ability Shoot)
- Heavy movement, low jump

WOODLAND MECHANICS
- Wind Columns: refresh hover and lift
- Seed Switches: toggle blockers
- Seed Pods: spawn temporary platforms
- Leaf Rings: boost travel
""".strip_edges()
