extends Area3D

signal picked_up(mask: Node)

@export var form_id: StringName = &"dart"
@export var model_scene: PackedScene

@onready var model_root: Node3D = _get_model_root()
@onready var placeholder: Node3D = _get_placeholder()
var spawn_transform: Transform3D

func _ready() -> void:
	add_to_group("mask_pickup")
	spawn_transform = global_transform
	body_entered.connect(_on_body_entered)
	_spawn_model()

func _on_body_entered(body: Node) -> void:
	# We only want the controlled character to pick it up.
	# We will mark that with a group: "controllable"
	if body.is_in_group("controllable"):
		picked_up.emit(self)

func _spawn_model() -> void:
	if model_scene == null or model_root == null:
		return

	var model: Node = model_scene.instantiate()
	model_root.add_child(model)

	if placeholder != null:
		placeholder.visible = false

func _get_model_root() -> Node3D:
	if has_node("ModelRoot"):
		return $ModelRoot as Node3D
	return self

func _get_placeholder() -> Node3D:
	if has_node("MeshInstance3D"):
		return $MeshInstance3D as Node3D
	return null

func get_spawn_transform() -> Transform3D:
	return spawn_transform
