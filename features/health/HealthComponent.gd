extends Node

signal health_changed(current: int, max_hp: int)
signal died
signal damaged(current: int)

@export var max_hp: int = 3
@export var invuln_time: float = 1.0

var current_hp: int = 3
var invuln_timer: float = 0.0

func _ready() -> void:
	current_hp = max_hp

func _process(delta: float) -> void:
	if invuln_timer > 0.0:
		invuln_timer = max(invuln_timer - delta, 0.0)

func damage(amount: int = 1) -> void:
	if invuln_timer > 0.0:
		return
	current_hp = max(current_hp - amount, 0)
	invuln_timer = invuln_time
	health_changed.emit(current_hp, max_hp)
	damaged.emit(current_hp)
	if current_hp <= 0:
		died.emit()

func heal(amount: int = 1) -> void:
	current_hp = min(current_hp + amount, max_hp)
	health_changed.emit(current_hp, max_hp)

func reset_full() -> void:
	current_hp = max_hp
	invuln_timer = 0.0
	health_changed.emit(current_hp, max_hp)
