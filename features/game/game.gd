extends Node3D

@export var player_scene: PackedScene
@export var dart_scene: PackedScene
@export var rockform_scene: PackedScene
@export var mask_scene: PackedScene
@export var dart_mask_scene: PackedScene
@export var rockform_mask_scene: PackedScene
@export var default_mask_form: StringName = &"dart"
@export var mask_offset: Vector3 = Vector3(2, 0.5, 0)
@export var camera_blend_time: float = 0.25

@onready var holder: Node3D = $CharacterHolder
@onready var spawn: Marker3D = $Spawn

var active: CharacterBody3D
var form_scenes: Dictionary = {}
var mask_models: Dictionary = {}

func _ready() -> void:
	if player_scene == null:
		player_scene = preload("res://features/player/Player.tscn")
	if dart_scene == null:
		dart_scene = preload("res://features/dart/Dart.tscn")
	if rockform_scene == null:
		rockform_scene = preload("res://features/rockform/Rockform.tscn")
	if mask_scene == null:
		mask_scene = preload("res://features/mask/Mask.tscn")
	if dart_mask_scene == null:
		dart_mask_scene = preload("res://features/dart/dartmask.glb")
	if rockform_mask_scene == null:
		rockform_mask_scene = preload("res://features/rockform/rockformmask.glb")

	form_scenes = {
		"dart": dart_scene,
		"rockform": rockform_scene,
	}
	mask_models = {
		"dart": dart_mask_scene,
		"rockform": rockform_mask_scene,
	}

	_spawn_player(spawn.global_transform)

	var existing_masks := get_tree().get_nodes_in_group("mask_pickup")
	if existing_masks.is_empty():
		_spawn_mask(default_mask_form)
	else:
		for mask in existing_masks:
			if mask.get("model_scene") == null:
				_assign_mask(mask, default_mask_form)
			_connect_mask(mask)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("transform_back"):
		_transform_back()

func _spawn_player(spawn_xform: Transform3D) -> void:
	_set_active(player_scene, spawn_xform)

func _spawn_form(form_id: StringName, spawn_xform: Transform3D) -> void:
	var key := String(form_id)
	if not form_scenes.has(key):
		return
	_set_active(form_scenes[key], spawn_xform)

func _set_active(scene: PackedScene, spawn_xform: Transform3D) -> void:
	var old_active := active
	var old_cam := _find_camera(old_active)
	var old_velocity := Vector3.ZERO
	if old_active != null:
		old_velocity = old_active.velocity
		old_active.queue_free()

	active = scene.instantiate() as CharacterBody3D
	holder.add_child(active)
	active.global_transform = spawn_xform
	active.velocity = old_velocity

	if not active.is_in_group("controllable"):
		active.add_to_group("controllable")

	var new_cam := _find_camera(active)
	_blend_camera(old_cam, new_cam)

func _spawn_mask(form_id: StringName) -> void:
	var mask := mask_scene.instantiate()
	add_child(mask)
	mask.global_position = spawn.global_position + mask_offset

	_assign_mask(mask, form_id)
	_connect_mask(mask)

func _assign_mask(mask: Node, form_id: StringName) -> void:
	if mask == null:
		return
	mask.set("form_id", form_id)

	var key := String(form_id)
	if mask_models.has(key):
		mask.set("model_scene", mask_models[key])

func _connect_mask(mask: Node) -> void:
	if mask != null and mask.has_signal("picked_up"):
		mask.picked_up.connect(_on_mask_picked)

func _on_mask_picked(mask_node: Node) -> void:
	var spawn_xform := active.global_transform if active != null else spawn.global_transform
	var form_id := default_mask_form

	if mask_node != null:
		var value = mask_node.get("form_id")
		if value != null:
			form_id = value

	mask_node.queue_free()
	_spawn_form(form_id, spawn_xform)

func _transform_back() -> void:
	if active == null:
		return

	var spawn_xform := active.global_transform
	_spawn_player(spawn_xform)
	_spawn_mask(default_mask_form)

func _find_camera(node: Node) -> Camera3D:
	if node == null:
		return null
	for child in node.get_children():
		if child is Camera3D:
			return child
	var cam := node.find_child("", true, false) as Camera3D
	if cam != null:
		return cam
	return null

func _blend_camera(old_cam: Camera3D, new_cam: Camera3D) -> void:
	if old_cam == null or new_cam == null:
		if new_cam != null:
			new_cam.current = true
		return

	if old_cam == new_cam:
		old_cam.current = true
		return

	var blend_cam := Camera3D.new()
	add_child(blend_cam)
	blend_cam.current = true
	blend_cam.global_transform = old_cam.global_transform
	new_cam.current = false

	var tween := create_tween()
	tween.tween_property(blend_cam, "global_transform", new_cam.global_transform, camera_blend_time)
	tween.tween_callback(func():
		new_cam.current = true
		blend_cam.queue_free()
	)
