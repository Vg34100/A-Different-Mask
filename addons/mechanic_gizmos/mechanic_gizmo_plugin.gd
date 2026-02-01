@tool
extends EditorNode3DGizmoPlugin

const SEGMENTS := 24

func _init() -> void:
	create_material("main", Color(0.2, 0.9, 1.0, 0.8), false, true)
	create_material("accent", Color(1.0, 0.8, 0.2, 0.8), false, true)
	create_material("danger", Color(1.0, 0.3, 0.3, 0.8), false, true)

func _has_gizmo(node: Node3D) -> bool:
	return node is MovingPlatformMechanic \
		or node is PressurePlateMechanic \
		or node is BreakablePropMechanic \
		or node is BouncePadMechanic \
		or node is WoodlandWindColumn \
		or node is WoodlandSeedSwitch \
		or node is WoodlandSeedPod \
		or node is WoodlandTempPlatform \
		or node is WoodlandLeafRing

func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()
	var node := gizmo.get_node_3d()
	if node == null:
		return

	if node is MovingPlatformMechanic:
		_draw_moving_platform(gizmo, node)
	elif node is PressurePlateMechanic:
		_draw_collision_box(gizmo, node, "CollisionShape3D", "accent")
	elif node is BreakablePropMechanic:
		_draw_collision_box(gizmo, node, "HitArea/CollisionShape3D", "danger")
	elif node is BouncePadMechanic:
		_draw_collision_box(gizmo, node, "CollisionShape3D", "accent")
		_draw_bounce_arrow(gizmo, node)
	elif node is WoodlandWindColumn:
		_draw_wind_column(gizmo, node)
	elif node is WoodlandSeedSwitch:
		_draw_collision_box(gizmo, node, "CollisionShape3D", "accent")
	elif node is WoodlandSeedPod:
		_draw_collision_sphere(gizmo, node, "CollisionShape3D", "accent")
		_draw_seed_pod_spawn(gizmo, node)
	elif node is WoodlandTempPlatform:
		_draw_collision_box(gizmo, node, "CollisionShape3D", "accent")
	elif node is WoodlandLeafRing:
		_draw_leaf_ring(gizmo, node)

func _draw_moving_platform(gizmo: EditorNode3DGizmo, node: MovingPlatformMechanic) -> void:
	var offset := node.move_offset
	if offset.length() > 0.001:
		_add_line(gizmo, Vector3.ZERO, offset, "main")
		_add_box_at(gizmo, offset, Vector3(1.0, 0.2, 1.0), "main")
	_draw_collision_box(gizmo, node, "CollisionShape3D", "accent")

func _draw_bounce_arrow(gizmo: EditorNode3DGizmo, node: BouncePadMechanic) -> void:
	var length := max(0.5, node.bounce_strength * 0.1)
	_add_line(gizmo, Vector3.ZERO, Vector3(0, length, 0), "main")

func _draw_seed_pod_spawn(gizmo: EditorNode3DGizmo, node: WoodlandSeedPod) -> void:
	var offset := node.spawn_offset
	_add_line(gizmo, Vector3.ZERO, offset, "main")
	_add_box_at(gizmo, offset, Vector3(2.0, 0.4, 2.0), "main")

func _draw_leaf_ring(gizmo: EditorNode3DGizmo, node: WoodlandLeafRing) -> void:
	_draw_collision_cylinder(gizmo, node, "CollisionShape3D", "main")
	_draw_leaf_ring_boost(gizmo, node)
	_draw_leaf_ring_charge_height(gizmo, node)

func _draw_leaf_ring_boost(gizmo: EditorNode3DGizmo, node: WoodlandLeafRing) -> void:
	var dir := Vector3.ZERO
	match node.boost_mode:
		WoodlandLeafRing.BoostMode.PLAYER_FORWARD:
			dir = -node.global_transform.basis.z
		WoodlandLeafRing.BoostMode.RING_FORWARD:
			dir = -node.global_transform.basis.z
		WoodlandLeafRing.BoostMode.CUSTOM_DIRECTION:
			dir = node.boost_direction
	if dir == Vector3.ZERO:
		return
	dir.y = 0.0
	if dir.length() == 0.0:
		return
	dir = dir.normalized()
	_add_line(gizmo, Vector3.ZERO, dir * 1.5, "accent")

func _draw_leaf_ring_charge_height(gizmo: EditorNode3DGizmo, node: WoodlandLeafRing) -> void:
	var height := node.charge_height_override
	if height <= 0.0:
		var g := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
		height = (node.charge_velocity_hint * node.charge_velocity_hint) / (2.0 * max(0.1, g))
	if height <= 0.0:
		return
	_add_line(gizmo, Vector3.ZERO, Vector3(0, -height, 0), "danger")

func _draw_collision_box(gizmo: EditorNode3DGizmo, node: Node3D, path: String, mat: String) -> void:
	var shape := node.get_node_or_null(path)
	if shape == null:
		return
	if shape is CollisionShape3D:
		var col := shape as CollisionShape3D
		if col.shape is BoxShape3D:
			var box := col.shape as BoxShape3D
			_add_box(gizmo, col.transform, box.size, mat)

func _draw_collision_sphere(gizmo: EditorNode3DGizmo, node: Node3D, path: String, mat: String) -> void:
	var shape := node.get_node_or_null(path)
	if shape == null:
		return
	if shape is CollisionShape3D:
		var col := shape as CollisionShape3D
		if col.shape is SphereShape3D:
			var sph := col.shape as SphereShape3D
			_add_sphere(gizmo, col.transform, sph.radius, mat)

func _draw_collision_cylinder(gizmo: EditorNode3DGizmo, node: Node3D, path: String, mat: String) -> void:
	var shape := node.get_node_or_null(path)
	if shape == null:
		return
	if shape is CollisionShape3D:
		var col := shape as CollisionShape3D
		if col.shape is CylinderShape3D:
			var cyl := col.shape as CylinderShape3D
			_add_cylinder(gizmo, col.transform, cyl.radius, cyl.height, mat)

func _draw_wind_column(gizmo: EditorNode3DGizmo, node: WoodlandWindColumn) -> void:
	var shape := node.get_node_or_null("CollisionShape3D")
	if shape == null:
		return
	if shape is CollisionShape3D and shape.shape is CylinderShape3D:
		var col := shape as CollisionShape3D
		var cyl := col.shape as CylinderShape3D
		var height := max(0.1, node.lift_height)
		_add_cylinder(gizmo, col.transform, cyl.radius, height, "main")
		_add_line(gizmo, Vector3.ZERO, Vector3(0, height, 0), "accent")

func _add_box(gizmo: EditorNode3DGizmo, xform: Transform3D, size: Vector3, mat: String) -> void:
	var he := size * 0.5
	var pts := [
		Vector3(-he.x, -he.y, -he.z),
		Vector3(he.x, -he.y, -he.z),
		Vector3(he.x, -he.y, he.z),
		Vector3(-he.x, -he.y, he.z),
		Vector3(-he.x, he.y, -he.z),
		Vector3(he.x, he.y, -he.z),
		Vector3(he.x, he.y, he.z),
		Vector3(-he.x, he.y, he.z)
	]
	for i in range(pts.size()):
		pts[i] = xform * pts[i]
	var edges := [
		[0,1],[1,2],[2,3],[3,0],
		[4,5],[5,6],[6,7],[7,4],
		[0,4],[1,5],[2,6],[3,7]
	]
	var lines := PackedVector3Array()
	for e in edges:
		lines.append(pts[e[0]])
		lines.append(pts[e[1]])
	gizmo.add_lines(lines, get_material(mat, gizmo))

func _add_box_at(gizmo: EditorNode3DGizmo, center: Vector3, size: Vector3, mat: String) -> void:
	var xform := Transform3D(Basis(), center)
	_add_box(gizmo, xform, size, mat)

func _add_line(gizmo: EditorNode3DGizmo, a: Vector3, b: Vector3, mat: String) -> void:
	var lines := PackedVector3Array([a, b])
	gizmo.add_lines(lines, get_material(mat, gizmo))

func _add_sphere(gizmo: EditorNode3DGizmo, xform: Transform3D, radius: float, mat: String) -> void:
	_add_circle(gizmo, xform, radius, Vector3(1, 0, 0), Vector3(0, 0, 1), mat)
	_add_circle(gizmo, xform, radius, Vector3(0, 1, 0), Vector3(0, 0, 1), mat)
	_add_circle(gizmo, xform, radius, Vector3(1, 0, 0), Vector3(0, 1, 0), mat)

func _add_cylinder(gizmo: EditorNode3DGizmo, xform: Transform3D, radius: float, height: float, mat: String) -> void:
	var half := height * 0.5
	_add_circle(gizmo, xform * Transform3D(Basis(), Vector3(0, half, 0)), radius, Vector3(1, 0, 0), Vector3(0, 0, 1), mat)
	_add_circle(gizmo, xform * Transform3D(Basis(), Vector3(0, -half, 0)), radius, Vector3(1, 0, 0), Vector3(0, 0, 1), mat)
	var dirs := [Vector3(radius, 0, 0), Vector3(-radius, 0, 0), Vector3(0, 0, radius), Vector3(0, 0, -radius)]
	for d in dirs:
		_add_line(gizmo, xform * Vector3(d.x, half, d.z), xform * Vector3(d.x, -half, d.z), mat)

func _add_circle(gizmo: EditorNode3DGizmo, xform: Transform3D, radius: float, axis_x: Vector3, axis_y: Vector3, mat: String) -> void:
	var lines := PackedVector3Array()
	for i in range(SEGMENTS):
		var t0 := (float(i) / SEGMENTS) * TAU
		var t1 := (float(i + 1) / SEGMENTS) * TAU
		var p0 := (axis_x * cos(t0) + axis_y * sin(t0)) * radius
		var p1 := (axis_x * cos(t1) + axis_y * sin(t1)) * radius
		lines.append(xform * p0)
		lines.append(xform * p1)
	gizmo.add_lines(lines, get_material(mat, gizmo))
