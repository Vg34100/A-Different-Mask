extends Control

@onready var list: VBoxContainer = $Panel/VBox
var sfx: ProceduralSfx

func _ready() -> void:
	sfx = ProceduralSfx.new()
	add_child(sfx)
	_add_label("Player")
	_add_button("Walk (toggle)", func(): sfx.toggle_player_walk())
	_add_button("Punch", func(): sfx.play_player_punch())
	_add_button("Jump", func(): sfx.play_player_jump())
	_add_button("Revert", func(): sfx.play_player_revert())
	_add_button("Damage", func(): sfx.play_player_damage())

	_add_label("Dart")
	_add_button("Walk (toggle)", func(): sfx.toggle_dart_walk())
	_add_button("Shoot", func(): sfx.play_dart_shoot())
	_add_button("Hover (toggle)", func(): sfx.toggle_hover())
	_add_button("Boost", func(): sfx.play_dart_boost())
	_add_button("Damage", func(): sfx.play_dart_damage())

	_add_label("Rockform")
	_add_button("Walk (toggle)", func(): sfx.toggle_rock_walk())
	_add_button("Roll (toggle)", func(): sfx.toggle_roll())
	_add_button("Slam", func(): sfx.play_rock_slam())
	_add_button("Damage", func(): sfx.play_rock_damage())

	_add_label("Mechanics")
	_add_button("Wind (toggle)", func(): sfx.toggle_wind())
	_add_button("Switch Ding", func(): sfx.play_switch_ding())
	_add_button("Seed Summon", func(): sfx.play_seed_summon())
	_add_button("Bounce", func(): sfx.play_bounce())
	_add_button("Breakable", func(): sfx.play_breakable())
	_add_button("Mask Pickup", func(): sfx.play_mask_pickup())
	_add_button("Coin Pickup", func(): sfx.play_coin())
	_add_button("Star Pickup", func(): sfx.play_star())

func _add_label(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	list.add_child(l)

func _add_button(label_text: String, fn: Callable) -> void:
	var b := Button.new()
	b.text = label_text
	b.pressed.connect(fn)
	list.add_child(b)
