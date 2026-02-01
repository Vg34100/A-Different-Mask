extends CharacterBody3D

@export var move_speed: float = 3.5
@export var accel: float = 10.0
@export var gravity: float = 18.0
@export var detection_range: float = 8.0
@export var fov_deg: float = 90.0
@export var hit_cooldown: float = 1.5
@export var stomp_bounce: float = 6.0
@export var hit_radius: float = 0.9

@onready var stomp_area: Area3D = $StompArea
@onready var body_area: Area3D = $BodyArea
@onready var model: Node3D = $Model

var target: CharacterBody3D
var aggro: bool = false
var hit_timer: float = 0.0
var dead: bool = false
var stomp_height: float = 0.4

func _ready() -> void:
	add_to_group("enemy")
	stomp_area.body_entered.connect(_on_stomped)
	body_area.body_entered.connect(_on_body_hit)

func _physics_process(delta: float) -> void:
	if dead:
		return

	hit_timer = max(hit_timer - delta, 0.0)
	target = _get_player()

	if target != null and _can_see_target():
		aggro = true
	elif hit_timer > 0.0:
		aggro = false

	if not is_on_floor():
		velocity.y -= gravity * delta

	if aggro and target != null:
		var to_target: Vector3 = target.global_position - global_position
		to_target.y = 0.0
		if to_target.length() > 0.2:
			var dir: Vector3 = to_target.normalized()
			var target_vel: Vector3 = dir * move_speed
			var current_hvel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
			current_hvel = current_hvel.move_toward(target_vel, accel * delta)
			velocity.x = current_hvel.x
			velocity.z = current_hvel.z
			look_at(global_position + dir, Vector3.UP)
		else:
			velocity.x = move_toward(velocity.x, 0.0, accel * delta)
			velocity.z = move_toward(velocity.z, 0.0, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, accel * delta)
		velocity.z = move_toward(velocity.z, 0.0, accel * delta)

	move_and_slide()
	_check_damage_radius()

func _can_see_target() -> bool:
	if target == null:
		return false
	var to_target: Vector3 = target.global_position - global_position
	if to_target.length() > detection_range:
		return false
	var dir: Vector3 = to_target.normalized()
	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var dot_val: float = forward.dot(dir)
	var fov_cos: float = cos(deg_to_rad(fov_deg * 0.5))
	if dot_val < fov_cos:
		return false

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var params := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, target.global_position + Vector3.UP * 0.5)
	params.exclude = [self]
	var result: Dictionary = space.intersect_ray(params)
	if result.is_empty():
		return true
	return result.get("collider") == target

func _on_body_hit(body: Node) -> void:
	if dead:
		return
	if hit_timer > 0.0:
		return
	if body.is_in_group("controllable"):
		hit_timer = hit_cooldown
		aggro = false
		var game: Node = _get_game()
		if game != null and game.has_method("damage_active"):
			game.call("damage_active", 1)

func _on_stomped(body: Node) -> void:
	if dead:
		return
	if body.is_in_group("controllable"):
		if _is_stomp_candidate(body):
			dead = true
			if body is CharacterBody3D:
				(body as CharacterBody3D).velocity.y = stomp_bounce
			model.scale.y = 0.2
			await get_tree().create_timer(0.25).timeout
			queue_free()

func _get_player() -> CharacterBody3D:
	var nodes: Array = get_tree().get_nodes_in_group("controllable")
	if nodes.size() == 0:
		return null
	return nodes[0] as CharacterBody3D

func _get_game() -> Node:
	var games: Array = get_tree().get_nodes_in_group("game_manager")
	if games.size() == 0:
		return null
	return games[0]

func _check_damage_radius() -> void:
	if dead or hit_timer > 0.0 or target == null:
		return
	var offset: Vector3 = target.global_position - global_position
	offset.y = 0.0
	if offset.length() <= hit_radius:
		if _is_stomp_candidate(target):
			_on_stomped(target)
		else:
			_on_body_hit(target)

func _is_stomp_candidate(body: Node) -> bool:
	if not (body is CharacterBody3D):
		return false
	var cb := body as CharacterBody3D
	if cb.velocity.y >= -0.1:
		return false
	return cb.global_position.y > global_position.y + stomp_height
