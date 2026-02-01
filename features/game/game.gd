extends Node3D

@export var player_scene: PackedScene
@export var dart_scene: PackedScene
@export var mask_scene: PackedScene

@onready var holder: Node3D = $CharacterHolder
@onready var spawn: Marker3D = $Spawn

var active: CharacterBody3D
var stored_mask_scene: PackedScene

func _ready() -> void:
	if player_scene == null:
		player_scene = preload("res://features/player/Player.tscn")
	if dart_scene == null:
		dart_scene = preload("res://features/dart/Dart.tscn")
	if mask_scene == null:
		mask_scene = preload("res://features/mask/Mask.tscn")

	_spawn_player()
	_spawn_mask()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("transform_back"):
		_transform_back()

func _spawn_player() -> void:
	_set_active(player_scene)

func _spawn_dart() -> void:
	_set_active(dart_scene)

func _set_active(scene: PackedScene) -> void:
	if active != null:
		active.queue_free()

	active = scene.instantiate() as CharacterBody3D
	holder.add_child(active)
	active.global_transform = spawn.global_transform

	# mark as controllable so masks detect it
	if not active.is_in_group("controllable"):
		active.add_to_group("controllable")

func _spawn_mask() -> void:
	var mask := mask_scene.instantiate()
	add_child(mask)
	mask.global_position = spawn.global_position + Vector3(2, 0.5, 0)

	if mask.has_signal("picked_up"):
		mask.picked_up.connect(_on_mask_picked)

func _on_mask_picked(mask_node: Node) -> void:
	# remove mask from world
	mask_node.queue_free()

	# switch character
	_spawn_dart()

func _transform_back() -> void:
	# Only transform back if we are currently the dart
	if active == null:
		return
	if active.scene_file_path.ends_with("Dart.tscn"):
		_spawn_player()
		_spawn_mask()
