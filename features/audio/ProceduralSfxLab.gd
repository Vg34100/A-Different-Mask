extends Control

@onready var list: VBoxContainer = $Panel/VBox
var sfx: ProceduralSfx

func _ready() -> void:
	sfx = ProceduralSfx.new()
	add_child(sfx)
	_add_button("Coin", func(): sfx.play_coin())
	_add_button("Star", func(): sfx.play_star())
	_add_button("Jump", func(): sfx.play_jump())
	_add_button("Hit", func(): sfx.play_hit())
	_add_button("Ding", func(): sfx.play_ding())
	_add_button("Break", func(): sfx.play_break())
	_add_button("Boost", func(): sfx.play_boost())
	_add_button("Roll", func(): sfx.play_roll())
	_add_button("Bounce", func(): sfx.play_bounce())
	_add_button("Wind Toggle", func(): _toggle_wind())

func _add_button(label_text: String, fn: Callable) -> void:
	var b := Button.new()
	b.text = label_text
	b.pressed.connect(fn)
	list.add_child(b)

func _toggle_wind() -> void:
	if sfx.wind_active:
		sfx.stop_wind()
	else:
		sfx.start_wind()
