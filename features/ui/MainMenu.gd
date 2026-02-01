extends Control

@onready var main_panel: Control = $Root/MainPanel
@onready var level_panel: Control = $Root/LevelPanel
@onready var info_panel: Control = $Root/InfoPanel

@onready var title_label: Label = $Root/MainPanel/Center/VBox/Title
@onready var subtitle_label: Label = $Root/MainPanel/Center/VBox/Subtitle

@onready var load_button: Button = $Root/MainPanel/Center/VBox/Buttons/LoadButton
@onready var info_button: Button = $Root/MainPanel/Center/VBox/Buttons/InfoButton
@onready var exit_button: Button = $Root/MainPanel/Center/VBox/Buttons/ExitButton

@onready var level_cards: HBoxContainer = $Root/LevelPanel/Margin/VBox/LevelScroll/LevelCards
@onready var back_levels: Button = $Root/LevelPanel/Margin/VBox/BackButton

@onready var info_cards: HBoxContainer = $Root/InfoPanel/Margin/VBox/InfoScroll/InfoCards
@onready var info_text: RichTextLabel = $Root/InfoPanel/Margin/VBox/TextScroll/InfoText
@onready var back_info: Button = $Root/InfoPanel/Margin/VBox/BackButton

var rotators: Array = []

func _ready() -> void:
	_show_main()
	_apply_styles()
	_build_level_cards()
	_build_info_cards()
	info_text.text = _build_info_text()

func _process(delta: float) -> void:
	for r in rotators:
		if r is Node3D:
			(r as Node3D).rotation.y += delta * 0.6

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

func _apply_styles() -> void:
	title_label.add_theme_font_size_override("font_size", 52)
	title_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
	subtitle_label.add_theme_font_size_override("font_size", 16)
	subtitle_label.add_theme_color_override("font_color", Color(0.78, 0.74, 0.68))

	_style_button(load_button, Color(0.25, 0.6, 0.45))
	_style_button(info_button, Color(0.35, 0.4, 0.55))
	_style_button(exit_button, Color(0.55, 0.3, 0.32))

	_style_button(back_levels, Color(0.25, 0.6, 0.45))
	_style_button(back_info, Color(0.25, 0.6, 0.45))

	info_text.add_theme_color_override("default_color", Color(0.92, 0.9, 0.86))
	info_text.scroll_active = false
	info_text.fit_content = false
	info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_text.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _style_button(btn: Button, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", sb)
	var sb_hover := sb.duplicate()
	sb_hover.bg_color = color.lightened(0.15)
	btn.add_theme_stylebox_override("hover", sb_hover)
	var sb_pressed := sb.duplicate()
	sb_pressed.bg_color = color.darkened(0.1)
	btn.add_theme_stylebox_override("pressed", sb_pressed)
	btn.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	btn.add_theme_font_size_override("font_size", 18)
	btn.custom_minimum_size = Vector2(260, 48)
	btn.focus_mode = Control.FOCUS_NONE

func _build_level_cards() -> void:
	_level_card("Zoo (Test)", "res://features/game/Game.tscn", "res://features/player/PlayerModel.tscn", Color(0.25, 0.6, 0.45), false)
	_level_card("Woodland", "res://features/game/world/woodland.tscn", "res://features/dart/dart.glb", Color(0.28, 0.5, 0.35), false)
	_level_card("Volcano", "res://features/game/world/volcano.tscn", "res://features/rockform/rockform.glb", Color(0.4, 0.25, 0.2), false)
	_level_card("Jungle / Mountain (TBD)", "", "res://features/gecko/gecko.glb", Color(0.22, 0.42, 0.28), true)
	_level_card("Snowcap / Iceberg (TBD)", "", "res://features/penguin/penguin.glb", Color(0.32, 0.38, 0.55), true)

func _level_card(title: String, scene_path: String, model_path: String, color: Color, disabled: bool) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(240, 340)
	var sb := StyleBoxFlat.new()
	sb.bg_color = color.darkened(0.15)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	panel.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(v)

	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(label)

	var vp := _make_viewport_card(model_path)
	v.add_child(vp)

	var btn := Button.new()
	btn.text = "Select" if not disabled else "Coming Soon"
	btn.disabled = disabled
	_style_button(btn, color)
	v.add_child(btn)
	if not disabled:
		btn.pressed.connect(func(): get_tree().change_scene_to_file(scene_path))

	level_cards.add_child(panel)

func _build_info_cards() -> void:
	_info_card("The Player", "Base form", "Punch, jump, revert", "res://features/player/PlayerModel.tscn")
	_info_card("Dart Mask", "Transforms into Dart", "Hover, boost, shoot", "res://features/dart/dartmask.glb")
	_info_card("Rock Mask", "Transforms into Rockform", "Roll, ground pound", "res://features/rockform/rockformmask.glb")
	_info_card("Gecko Mask (TBD)", "Transforms into Gecko", "Wall climb, cling, lunge", "res://features/gecko/geckomask.glb")
	_info_card("Penguin Mask (TBD)", "Transforms into Penguin", "Belly slide, spin push, air lift", "res://features/penguin/penguinmask.glb")

func _info_card(title: String, subtitle: String, abilities: String, model_path: String) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(260, 360)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.2, 0.2, 0.85)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	panel.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(v)

	var vp := _make_viewport_card(model_path)
	v.add_child(vp)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	var s := Label.new()
	s.text = subtitle
	s.add_theme_font_size_override("font_size", 12)
	s.add_theme_color_override("font_color", Color(0.72, 0.7, 0.66))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)

	var a := Label.new()
	a.text = abilities
	a.add_theme_font_size_override("font_size", 12)
	a.add_theme_color_override("font_color", Color(0.86, 0.84, 0.8))
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(a)

	info_cards.add_child(panel)

func _make_viewport_card(model_path: String) -> SubViewportContainer:
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(220, 200)
	svc.stretch = true
	var vp := SubViewport.new()
	vp.size = Vector2i(220, 200)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.transparent_bg = true
	svc.add_child(vp)

	var root := Node3D.new()
	vp.add_child(root)

	var light := DirectionalLight3D.new()
	light.light_energy = 1.6
	light.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(light)

	var cam := Camera3D.new()
	var cam_pos := Vector3(0, 1.1, 2.1)
	cam.transform = Transform3D(Basis(), cam_pos)
	cam.look_at_from_position(cam_pos, Vector3(0, 1.0, 0), Vector3.UP)
	root.add_child(cam)

	var scene := load(model_path)
	if scene is PackedScene:
		var inst := (scene as PackedScene).instantiate()
		var model_root := _extract_model_root(inst)
		if model_root:
			root.add_child(model_root)
			model_root.position = Vector3.ZERO
			model_root.scale = Vector3(1.6, 1.6, 1.6)
			rotators.append(model_root)

	return svc

func _extract_model_root(inst: Node) -> Node3D:
	if inst is Node3D:
		var n3 := inst as Node3D
		var model_child := n3.get_node_or_null("Model")
		if model_child is Node3D:
			var model := model_child as Node3D
			if model.get_parent():
				model.get_parent().remove_child(model)
			n3.free()
			return model
		return n3
	return null

func _build_info_text() -> String:
	return """
PLAYER
- Move / Jump
- Punch (Ability Shoot)
- Revert to player (Q)

MASKS
- Masks transform you when collected
- Dart Mask: hover, boost, shoot
- Rock Mask: roll, ground pound

WOODLAND
- Wind columns lift and refresh hover
- Seed switches toggle blockers
- Seed pods spawn temporary platforms
- Leaf rings boost travel
""".strip_edges()
