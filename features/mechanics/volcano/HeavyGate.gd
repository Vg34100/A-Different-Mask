extends StaticBody3D
class_name HeavyGateMechanic

@onready var mesh: Node3D = $MeshInstance3D
@onready var collider: CollisionShape3D = $CollisionShape3D

func set_active(active: bool) -> void:
	# "active" means gate is open (hidden + non-solid)
	if mesh != null:
		mesh.visible = not active
	if collider != null:
		collider.set_deferred("disabled", active)
