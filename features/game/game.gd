extends Node3D

@export var player_scene: PackedScene
@export var dart_scene: PackedScene
@export var rockform_scene: PackedScene
@export var mask_scene: PackedScene
@export var dart_mask_scene: PackedScene
@export var rockform_mask_scene: PackedScene
@export var default_mask_form: StringName = &"dart"
@export var mask_offset: Vector3 = Vector3(2, 0.5, 0)
@export var camera_rig_path: NodePath = NodePath("CameraRig")
@export var camera_follow_speed: float = 10.0
@export var camera_target_offset: Vector3 = Vector3(0, 1.2, 0)
@export var coin_loss_on_death: int = 10
@export var damage_knockback: float = 6.0
@export var invuln_blink_rate: float = 0.08
@export var auto_spawn_default_mask: bool = false
@export var spawn_floor_snap_height: float = 2.0
@export var spawn_floor_max_drop: float = 6.0
@export var spawn_floor_min_clear: float = 0.05
@export var transform_lift_height: float = 0.3

@onready var holder: Node3D = $CharacterHolder
@onready var spawn: Marker3D = $Spawn
@onready var camera_rig: Node3D = _get_camera_rig()
@onready var health: Node = $Health

var active: CharacterBody3D
var active_form_id: StringName = &"player"
var form_scenes: Dictionary = {}
var mask_models: Dictionary = {}
var mask_registry: Dictionary = {}  # mask_id -> {spawn_xform: Transform3D, form_id: StringName, instance: Node}
var current_mask_id: String = ""  # The mask ID we're currently using (empty if player form)
var coins: int = 0
var stars: int = 0
var respawn_xform: Transform3D
var blink_tween: Tween

signal coins_changed(count: int)
signal stars_changed(count: int)
signal health_changed(current: int, max_hp: int)

func _ready() -> void:
	add_to_group("game_manager")
	respawn_xform = spawn.global_transform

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

	# Register all existing masks in the scene
	var existing_masks: Array = get_tree().get_nodes_in_group("mask_pickup")
	if existing_masks.is_empty():
		if auto_spawn_default_mask:
			_spawn_mask(default_mask_form)
	else:
		for mask in existing_masks:
			if mask.get("model_scene") == null:
				_assign_mask(mask, default_mask_form)
			_register_mask(mask)
			_connect_mask(mask)

	if health != null:
		if health.has_signal("health_changed"):
			health.health_changed.connect(_on_health_changed)
		if health.has_signal("died"):
			health.died.connect(_on_died)
		if health.has_method("reset_full"):
			health.call("reset_full")
		health_changed.emit(health.get("current_hp"), health.get("max_hp"))

	coins_changed.emit(coins)
	stars_changed.emit(stars)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("transform_back"):
		_transform_back()

func _process(delta: float) -> void:
	if active == null or camera_rig == null:
		return
	var target_pos: Vector3 = active.global_position + camera_target_offset
	camera_rig.global_position = camera_rig.global_position.lerp(target_pos, clamp(camera_follow_speed * delta, 0.0, 1.0))
	if health != null:
		var invuln: float = float(health.get("invuln_timer"))
		if invuln <= 0.0:
			_stop_blink()

func _spawn_player(spawn_xform: Transform3D) -> void:
	_set_active(player_scene, spawn_xform, &"player", false)

func _spawn_form(form_id: StringName, spawn_xform: Transform3D) -> void:
	var key: String = String(form_id)
	if not form_scenes.has(key):
		return
	_set_active(form_scenes[key], spawn_xform, form_id, true)

func _set_active(scene: PackedScene, spawn_xform: Transform3D, form_id: StringName, should_lift: bool) -> void:
	var old_active: CharacterBody3D = active
	var old_velocity: Vector3 = Vector3.ZERO
	_stop_all_sfx_loops()

	if old_active != null:
		old_velocity = old_active.velocity
		old_active.queue_free()

	active = scene.instantiate() as CharacterBody3D
	holder.add_child(active)
	active.global_transform = spawn_xform

	# Only lift if we're transforming into a form (not player)
	if should_lift:
		active.global_position += Vector3.UP * transform_lift_height

	active.velocity = old_velocity
	active_form_id = form_id
	_snap_active_to_floor()

	if not active.is_in_group("controllable"):
		active.add_to_group("controllable")
	var form_group: String = "form_" + String(form_id)
	if not active.is_in_group(form_group):
		active.add_to_group(form_group)

	_disable_character_cameras(active)
	_override_movement_camera(active)
	if camera_rig != null:
		camera_rig.global_position = active.global_position + camera_target_offset

func add_coin(amount: int = 1) -> void:
	coins = max(coins + amount, 0)
	coins_changed.emit(coins)

func add_star(amount: int = 1) -> void:
	stars = max(stars + amount, 0)
	stars_changed.emit(stars)

func set_checkpoint(xform: Transform3D) -> void:
	respawn_xform = xform

func damage_active(amount: int = 1) -> void:
	if health != null and health.has_method("damage"):
		_apply_knockback()
		_start_invuln_blink()
		health.call("damage", amount)
		_play_damage_sfx()

func respawn() -> void:
	if active == null:
		return
	coins = max(coins - coin_loss_on_death, 0)
	coins_changed.emit(coins)

	# If we were in a transformed state, respawn that mask
	if current_mask_id != "":
		_respawn_current_mask()
		current_mask_id = ""

	_spawn_player(respawn_xform)
	if health != null and health.has_method("reset_full"):
		health.call("reset_full")
	_stop_blink()

func _on_health_changed(current: int, max_hp: int) -> void:
	health_changed.emit(current, max_hp)

func _on_died() -> void:
	respawn()

func _apply_knockback() -> void:
	if active == null:
		return
	var back: Vector3 = -active.global_transform.basis.z
	back.y = 0.0
	if back.length() < 0.001:
		back = Vector3.BACK
	back = back.normalized()
	active.velocity += back * damage_knockback + Vector3.UP * 2.0

func _start_invuln_blink() -> void:
	_stop_blink()
	var model: Node3D = active.get_node_or_null("Model") as Node3D
	if model == null:
		return
	blink_tween = create_tween()
	blink_tween.set_loops()
	blink_tween.tween_property(model, "visible", false, invuln_blink_rate)
	blink_tween.tween_property(model, "visible", true, invuln_blink_rate)

func _stop_blink() -> void:
	if blink_tween != null:
		blink_tween.kill()
		blink_tween = null
	if active != null:
		var model: Node3D = active.get_node_or_null("Model") as Node3D
		if model != null:
			model.visible = true

func _spawn_mask(form_id: StringName) -> void:
	if mask_scene == null:
		push_error("Mask scene is null, cannot spawn mask")
		return

	var mask: Node = mask_scene.instantiate()
	_assign_mask(mask, form_id)
	add_child(mask)
	mask.global_position = spawn.global_position + mask_offset
	_register_mask(mask)
	_connect_mask(mask)

func _assign_mask(mask: Node, form_id: StringName) -> void:
	if mask == null:
		return
	mask.set("form_id", form_id)

	var key: String = String(form_id)
	if mask_models.has(key):
		mask.set("model_scene", mask_models[key])

func _register_mask(mask: Node) -> void:
	if mask == null:
		return

	var form_id = mask.get("form_id")
	if form_id == null:
		push_error("Mask has no form_id, cannot register")
		return

	# Generate a unique mask ID
	var mask_id: String = _get_mask_id(mask)

	# Store the mask's spawn transform and form
	mask_registry[mask_id] = {
		"spawn_xform": mask.global_transform,
		"form_id": String(form_id),
		"instance": mask
	}

func _get_mask_id(mask: Node) -> String:
	if mask.has_method("get_mask_id"):
		return String(mask.call("get_mask_id"))
	elif mask.get("mask_id") != null:
		return String(mask.get("mask_id"))
	else:
		# Use instance ID as a stable unique identifier
		return "mask_" + str(mask.get_instance_id())

func _connect_mask(mask: Node) -> void:
	if mask != null and mask.has_signal("picked_up"):
		var callable := Callable(self, "_on_mask_picked")
		if not mask.picked_up.is_connected(callable):
			mask.picked_up.connect(callable)

func _on_mask_picked(mask_node: Node) -> void:
	if mask_node == null or active == null:
		return

	var picked_mask_id: String = _get_mask_id(mask_node)

	# Check if this mask is registered
	if not mask_registry.has(picked_mask_id):
		push_error("Picked up unregistered mask: " + picked_mask_id)
		return

	var mask_data: Dictionary = mask_registry[picked_mask_id]
	var new_form_id: StringName = StringName(mask_data["form_id"])

	# If we're already in this form, do nothing (mask stays in world)
	if new_form_id == active_form_id:
		return

	# Mark this mask as picked up (remove from world)
	mask_node.queue_free()
	mask_registry[picked_mask_id]["instance"] = null

	# If we were using a different mask, respawn it
	if current_mask_id != "" and current_mask_id != picked_mask_id:
		_respawn_current_mask()

	# Update to new form
	current_mask_id = picked_mask_id
	var spawn_xform: Transform3D = active.global_transform
	_play_sfx("play_mask_pickup")
	_spawn_form(new_form_id, spawn_xform)

func _transform_back() -> void:
	# Only transform back if we're not already the player
	if active == null or active_form_id == &"player":
		return

	var spawn_xform: Transform3D = active.global_transform
	_play_sfx("play_player_revert")

	# Respawn the current mask
	_respawn_current_mask()
	current_mask_id = ""

	# Transform back to player (no lift)
	_spawn_player(spawn_xform)

func _respawn_current_mask() -> void:
	if current_mask_id == "":
		return

	if not mask_registry.has(current_mask_id):
		push_error("Cannot respawn mask: " + current_mask_id + " - not in registry")
		return

	var mask_data: Dictionary = mask_registry[current_mask_id]

	# Check if mask already exists in the world (shouldn't happen, but safety check)
	if mask_data["instance"] != null and is_instance_valid(mask_data["instance"]):
		return

	# Spawn a new mask at the original location
	if mask_scene == null:
		push_error("Mask scene is null, cannot respawn mask")
		return

	var mask: Node = mask_scene.instantiate()
	var form_id: StringName = StringName(mask_data["form_id"])
	_assign_mask(mask, form_id)

	# CRITICAL: Set the mask_id to match the registry BEFORE adding to tree
	if "mask_id" in mask:
		mask.set("mask_id", current_mask_id)

	add_child(mask)
	mask.global_transform = mask_data["spawn_xform"]

	# Add mask to the pickup group so it can be detected
	if not mask.is_in_group("mask_pickup"):
		mask.add_to_group("mask_pickup")

	# Update registry
	mask_registry[current_mask_id]["instance"] = mask

	# Connect the mask pickup signal
	_connect_mask(mask)

	# Arm pickup after a short delay to prevent immediate re-pickup
	if mask.has_method("arm_pickup"):
		mask.call("arm_pickup", 0.35)

func _disable_character_cameras(node: Node) -> void:
	if node == null:
		return
	var cams: Array = node.find_children("*", "Camera3D", true, false)
	for cam in cams:
		var c: Camera3D = cam as Camera3D
		if c != null:
			c.current = false

func _override_movement_camera(node: Node) -> void:
	if camera_rig == null:
		return
	var rig_cam: Camera3D = camera_rig.find_child("Camera3D", true, false) as Camera3D
	if rig_cam == null:
		return
	var nodes: Array = node.find_children("*", "Node", true, false)
	for n in nodes:
		if n.has_method("set_camera_override"):
			n.call("set_camera_override", rig_cam)
		elif _node_has_property(n, "camera_path"):
			n.set("camera_path", rig_cam.get_path())

func _get_camera_rig() -> Node3D:
	if camera_rig_path != NodePath(""):
		return get_node_or_null(camera_rig_path) as Node3D
	return get_node_or_null("CameraRig") as Node3D

func _node_has_property(node: Node, prop_name: String) -> bool:
	if node == null:
		return false
	var props: Array = node.get_property_list()
	for prop in props:
		if prop.has("name") and prop["name"] == prop_name:
			return true
	return false

func _snap_active_to_floor() -> void:
	if active == null:
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var from: Vector3 = active.global_position + Vector3.UP * spawn_floor_snap_height
	var to: Vector3 = active.global_position - Vector3.UP * spawn_floor_max_drop
	var params := PhysicsRayQueryParameters3D.new()
	params.from = from
	params.to = to
	params.exclude = [active]
	params.collide_with_areas = false
	params.collide_with_bodies = true
	var hit := space.intersect_ray(params)
	if hit.is_empty():
		return
	var floor_y: float = hit.position.y
	var offset: float = _get_body_floor_offset(active)
	var pos := active.global_position
	pos.y = floor_y + offset + spawn_floor_min_clear
	active.global_position = pos

func _get_body_floor_offset(body: CharacterBody3D) -> float:
	var shape_node: CollisionShape3D = body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node == null or shape_node.shape == null:
		return 0.5
	var shape := shape_node.shape
	if shape is CapsuleShape3D:
		var cap := shape as CapsuleShape3D
		return cap.height * 0.5 + cap.radius
	if shape is BoxShape3D:
		var box := shape as BoxShape3D
		return box.size.y * 0.5
	if shape is SphereShape3D:
		var sph := shape as SphereShape3D
		return sph.radius
	return 0.5

func _stop_all_sfx_loops() -> void:
	_play_sfx("stop_player_walk")
	_play_sfx("stop_dart_walk")
	_play_sfx("stop_rock_walk")
	_play_sfx("play_dart_hover_stop")
	_play_sfx("play_rock_roll_stop")
	_play_sfx("play_wind_stop")

func _play_sfx(method: String) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("procedural_sfx")
	if nodes.is_empty():
		return
	var sfx: Node = nodes[0]
	if sfx.has_method(method):
		sfx.call(method)

func _play_damage_sfx() -> void:
	match active_form_id:
		&"player":
			_play_sfx("play_player_damage")
		&"dart":
			_play_sfx("play_dart_damage")
		&"rockform":
			_play_sfx("play_rock_damage")
		_:
			_play_sfx("play_player_damage")
