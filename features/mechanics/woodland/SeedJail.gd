extends Node3D

@export var body_path: NodePath
@export var mesh_path: NodePath

@onready var body: StaticBody3D = _get_body()
@onready var mesh: MeshInstance3D = _get_mesh()

func set_active(active: bool) -> void:
	if body != null:
		body.process_mode = PROCESS_MODE_INHERIT if active else PROCESS_MODE_DISABLED
		body.visible = active
		for child in body.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).disabled = not active
	if mesh != null:
		mesh.visible = active

func _get_body() -> StaticBody3D:
	if body_path != NodePath(""):
		return get_node_or_null(body_path) as StaticBody3D
	return get_node_or_null("StaticBody3D") as StaticBody3D

func _get_mesh() -> MeshInstance3D:
	if mesh_path != NodePath(""):
		return get_node_or_null(mesh_path) as MeshInstance3D
	var b := _get_body()
	if b != null:
		return b.get_node_or_null("MeshInstance3D") as MeshInstance3D
	return null
