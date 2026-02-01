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
@export var mask_pickup_grace: float = 0.4

@onready var holder: Node3D = $CharacterHolder
@onready var spawn: Marker3D = $Spawn
@onready var camera_rig: Node3D = _get_camera_rig()
@onready var health: Node = $Health

var active: CharacterBody3D
var active_form_id: StringName = &"player"
var form_scenes: Dictionary = {}
var mask_models: Dictionary = {}
var mask_spawn_xforms: Dictionary = {}
var mask_form_by_id: Dictionary = {}
var last_mask_id_for_form: Dictionary = {}
var coins: int = 0
var stars: int = 0
var respawn_xform: Transform3D
var blink_tween: Tween
var mask_pickup_timer: float = 0.0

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

	var existing_masks: Array = get_tree().get_nodes_in_group("mask_pickup")
	if existing_masks.is_empty():
		if auto_spawn_default_mask:
			_spawn_mask(default_mask_form)
	else:
		for mask in existing_masks:
			if mask.get("model_scene") == null:
				_assign_mask(mask, default_mask_form)
			_register_mask_spawn(mask)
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
	mask_pickup_timer = max(mask_pickup_timer - delta, 0.0)
	if health != null:
		var invuln: float = float(health.get("invuln_timer"))
		if invuln <= 0.0:
			_stop_blink()

func _spawn_player(spawn_xform: Transform3D) -> void:
	_set_active(player_scene, spawn_xform, &"player")

func _spawn_form(form_id: StringName, spawn_xform: Transform3D) -> void:
	var key: String = String(form_id)
	if not form_scenes.has(key):
		return
	_set_active(form_scenes[key], spawn_xform, form_id)

func _set_active(scene: PackedScene, spawn_xform: Transform3D, form_id: StringName) -> void:
	var old_active: CharacterBody3D = active
	var old_velocity: Vector3 = Vector3.ZERO
	var old_form_id: StringName = active_form_id
	_stop_all_sfx_loops()
	if old_active != null:
		old_velocity = old_active.velocity
		old_active.queue_free()

	active = scene.instantiate() as CharacterBody3D
	holder.add_child(active)
	active.global_transform = spawn_xform
	active.velocity = old_velocity
	active_form_id = form_id
	mask_pickup_timer = mask_pickup_grace
	_snap_active_to_floor()

	if not active.is_in_group("controllable"):
		active.add_to_group("controllable")

	_disable_character_cameras(active)
	_override_movement_camera(active)
	if camera_rig != null:
		camera_rig.global_position = active.global_position + camera_target_offset

	if old_form_id != &"player":
		_respawn_mask(old_form_id)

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
	_set_active(player_scene, respawn_xform, &"player")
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
	var mask: Node = mask_scene.instantiate()
	_assign_mask(mask, form_id)
	add_child(mask)
	mask.global_position = spawn.global_position + mask_offset
	_register_mask_spawn(mask)
	_connect_mask(mask)

func _assign_mask(mask: Node, form_id: StringName) -> void:
	if mask == null:
		return
	mask.set("form_id", form_id)

	var key: String = String(form_id)
	if mask_models.has(key):
		mask.set("model_scene", mask_models[key])

func _register_mask_spawn(mask: Node) -> void:
	if mask == null:
		return
	var form_id = mask.get("form_id")
	if form_id == null:
		return
	var mask_id: String = ""
	if mask.has_method("get_mask_id"):
		mask_id = String(mask.call("get_mask_id"))
	elif mask.has_method("get") and mask.get("mask_id") != null:
		mask_id = String(mask.get("mask_id"))
	if mask_id == "":
		mask_id = String(mask.get_path())
	if mask.has_method("get_spawn_transform"):
		mask_spawn_xforms[mask_id] = mask.call("get_spawn_transform")
	else:
		mask_spawn_xforms[mask_id] = mask.global_transform
	mask_form_by_id[mask_id] = String(form_id)

func _connect_mask(mask: Node) -> void:
	if mask != null and mask.has_signal("picked_up"):
		var callable := Callable(self, "_on_mask_picked")
		if not mask.picked_up.is_connected(callable):
			mask.picked_up.connect(callable)

func _on_mask_picked(mask_node: Node) -> void:
	var spawn_xform: Transform3D = active.global_transform if active != null else spawn.global_transform
	var form_id: StringName = default_mask_form

	if mask_node != null:
		var value = mask_node.get("form_id")
		if value != null:
			form_id = value
		if form_id == active_form_id:
			return
		var mask_id: String = ""
		if mask_node.has_method("get_mask_id"):
			mask_id = String(mask_node.call("get_mask_id"))
		elif mask_node.has_method("get") and mask_node.get("mask_id") != null:
			mask_id = String(mask_node.get("mask_id"))
		if mask_id == "":
			mask_id = String(mask_node.get_path())
		last_mask_id_for_form[String(form_id)] = mask_id

	mask_node.queue_free()
	_play_sfx("play_mask_pickup")
	_spawn_form(form_id, spawn_xform)

func _transform_back() -> void:
	if active == null:
		return

	var spawn_xform: Transform3D = active.global_transform
	var old_form_id: StringName = active_form_id
	_play_sfx("play_player_revert")
	_spawn_player(spawn_xform)
	if old_form_id != &"player":
		_respawn_mask(old_form_id)

func _respawn_mask(form_id: StringName) -> void:
	var form_key: String = String(form_id)
	if not last_mask_id_for_form.has(form_key):
		return
	var mask_id: String = String(last_mask_id_for_form[form_key])
	if not mask_spawn_xforms.has(mask_id):
		return
	var target_xform: Transform3D = mask_spawn_xforms[mask_id]
	var existing: Array = get_tree().get_nodes_in_group("mask_pickup")
	for m in existing:
		if m != null and m.get("form_id") == form_id:
			var pos: Vector3 = (m as Node3D).global_transform.origin
			if pos.distance_to(target_xform.origin) < 0.2:
				return
	var mask: Node = mask_scene.instantiate()
	_assign_mask(mask, form_id)
	if mask.has_method("set") and mask.get("mask_id") != null:
		mask.set("mask_id", mask_id)
	add_child(mask)
	mask.global_transform = target_xform
	_connect_mask(mask)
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

func can_pick_mask() -> bool:
	return mask_pickup_timer <= 0.0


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
