extends Area3D
class_name BouncePadMechanic

@export var bounce_strength: float = 10.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body is CharacterBody3D:
		var cb: CharacterBody3D = body as CharacterBody3D
		cb.velocity.y = max(cb.velocity.y, bounce_strength)
