extends Area3D

signal picked_up(mask: Node)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	# We only want the controlled character to pick it up.
	# We will mark that with a group: "controllable"
	if body.is_in_group("controllable"):
		picked_up.emit(self)
