extends Area3D

@export var speed: float = 18.0
@export var life_time: float = 2.0

var dir: Vector3 = Vector3.FORWARD
var shooter: Node = null

func setup(new_dir: Vector3, new_shooter: Node) -> void:
	dir = new_dir.normalized()
	shooter = new_shooter

func _ready() -> void:
	add_to_group("damage_projectile")
	monitoring = false
	await get_tree().process_frame
	monitoring = true
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	global_position += dir * speed * delta
	life_time -= delta
	if life_time <= 0.0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if body == shooter:
		return
	queue_free()
