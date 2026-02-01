extends Area3D
class_name WoodlandLeafRing

@export var extra_hover_time: float = 0.0
@export var hover_multiplier: float = 1.0
@export var mult_duration: float = 0.0
@export var horizontal_boost: float = 10.0
@export var horizontal_boost_time: float = 0.6
@export var cooldown: float = 0.4

var cooldown_timer: float = 0.0
var flash_timer: float = 0.0

@onready var mesh: MeshInstance3D = $MeshInstance3D
var base_color: Color = Color(1, 1, 1, 1)
var flash_mat: StandardMaterial3D

func _ready() -> void:
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if mesh != null:
		flash_mat = _get_or_create_material(mesh)
		if flash_mat != null:
			base_color = flash_mat.albedo_color

func _process(delta: float) -> void:
	cooldown_timer = max(cooldown_timer - delta, 0.0)
	if flash_timer > 0.0:
		flash_timer = max(flash_timer - delta, 0.0)
		if flash_timer <= 0.0 and flash_mat != null:
			flash_mat.albedo_color = base_color

func _on_body_entered(body: Node) -> void:
	if cooldown_timer > 0.0:
		return
	if not body.is_in_group("controllable"):
		return
	cooldown_timer = cooldown
	_flash()
	if extra_hover_time > 0.0:
		_call_dart_method(body, "boost_hover", extra_hover_time)
	if hover_multiplier > 1.0 and mult_duration > 0.0:
		_call_dart_method(body, "set_hover_multiplier", hover_multiplier, mult_duration)
	if horizontal_boost > 0.0:
		_call_dart_method(body, "add_horizontal_boost", horizontal_boost, horizontal_boost_time)

func _on_area_entered(area: Area3D) -> void:
	var body := area.get_parent()
	if body == null:
		return
	if body.is_in_group("controllable"):
		_on_body_entered(body)

func _call_dart_method(body: Node, method: StringName, arg1 = null, arg2 = null) -> void:
	if body == null:
		return
	var direct := body.get_node_or_null("Movement")
	if direct != null and direct.has_method(method):
		if arg1 == null:
			direct.call(method)
		elif arg2 == null:
			direct.call(method, arg1)
		else:
			direct.call(method, arg1, arg2)
		return
	var nodes := body.find_children("*", "Node", true, false)
	for n in nodes:
		if n.has_method(method):
			if arg1 == null:
				n.call(method)
			elif arg2 == null:
				n.call(method, arg1)
			else:
				n.call(method, arg1, arg2)
			return

func _flash() -> void:
	if mesh == null:
		return
	if flash_mat != null:
		flash_mat.albedo_color = Color(0.6, 1.2, 0.6, 1.0)
	flash_timer = 0.15

func _get_or_create_material(target: MeshInstance3D) -> StandardMaterial3D:
	if target == null:
		return null
	var mat := target.get_active_material(0)
	if mat is StandardMaterial3D:
		return mat
	var new_mat := StandardMaterial3D.new()
	target.material_override = new_mat
	return new_mat
