extends StaticBody3D
class_name HeavyGateMechanic

@onready var mesh: Node3D = $MeshInstance3D
@onready var collider: CollisionShape3D = $CollisionShape3D

func set_active(active: bool) -> void:
	if mesh != null:
		mesh.visible = active
	if collider != null:
		collider.disabled = not active
