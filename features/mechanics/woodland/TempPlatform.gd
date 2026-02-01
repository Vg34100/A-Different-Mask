extends StaticBody3D
class_name WoodlandTempPlatform

@export var life_time: float = 5.0
@export var blink_time: float = 1.2
@export var blink_rate: float = 0.12

var timer: float = 0.0
var blink_timer: float = 0.0
var blink_on: bool = true

@onready var mesh: MeshInstance3D = $MeshInstance3D

func _ready() -> void:
	timer = life_time

func _process(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		queue_free()
		return
	if timer <= blink_time:
		blink_timer -= delta
		if blink_timer <= 0.0:
			blink_timer = blink_rate
			blink_on = not blink_on
			if mesh != null:
				mesh.visible = blink_on

func set_lifetime(new_time: float) -> void:
	life_time = new_time
	timer = new_time
