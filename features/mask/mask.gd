extends Area3D

signal picked_up(mask: Node)

@export var form_id: StringName = &"dart"
@export var model_scene: PackedScene = null: set = set_model_scene
@export var pickup_grace: float = 0.25
@export var mask_id: StringName = &""

@onready var model_root: Node3D = _get_model_root()
@onready var placeholder: Node3D = _get_placeholder()
var spawn_transform: Transform3D
var _is_ready: bool = false

func _ready() -> void:
	add_to_group("mask_pickup")
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	spawn_transform = global_transform
	body_entered.connect(_on_body_entered)
	_is_ready = true
	_spawn_model()
	if mask_id == &"":
		mask_id = StringName(String(get_path()))
	_connect_game_manager()
	_register_spawn_deferred()
	if pickup_grace > 0.0:
		_arm_pickup(pickup_grace)

func _on_body_entered(body: Node) -> void:
	# We only want the controlled character to pick it up.
	# We will mark that with a group: "controllable"
	if body.is_in_group("controllable"):
		var games: Array = get_tree().get_nodes_in_group("game_manager")
		if not games.is_empty():
			var game: Node = games[0]
			if game.has_method("can_pick_mask") and not game.call("can_pick_mask"):
				return
		picked_up.emit(self)

func _spawn_model() -> void:
	if model_scene == null or model_root == null:
		return

	var model: Node = model_scene.instantiate()
	model_root.add_child(model)

	if placeholder != null:
		placeholder.visible = false

func _clear_model() -> void:
	if model_root == null:
		return
	for child in model_root.get_children():
		child.queue_free()
	if placeholder != null:
		placeholder.visible = true

func set_model_scene(value: PackedScene) -> void:
	model_scene = value
	if _is_ready:
		_clear_model()
		_spawn_model()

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

func get_mask_id() -> StringName:
	return mask_id

func _connect_game_manager() -> void:
	var games: Array = get_tree().get_nodes_in_group("game_manager")
	if games.is_empty():
		return
	var game: Node = games[0]
	if game.has_method("_on_mask_picked"):
		var callable := Callable(game, "_on_mask_picked")
		if not picked_up.is_connected(callable):
			picked_up.connect(callable)
	if game.has_method("_register_mask_spawn"):
		game.call("_register_mask_spawn", self)

func _arm_pickup(delay: float) -> void:
	monitoring = false
	await get_tree().create_timer(delay).timeout
	monitoring = true

func arm_pickup(delay: float = 0.25) -> void:
	_arm_pickup(delay)

func _register_spawn_deferred() -> void:
	await get_tree().process_frame
	var games: Array = get_tree().get_nodes_in_group("game_manager")
	if games.is_empty():
		return
	var game: Node = games[0]
	if game.has_method("_register_mask_spawn"):
		game.call("_register_mask_spawn", self)
