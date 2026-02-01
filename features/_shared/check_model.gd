extends CharacterBody3D

@onready var model: Node3D = $Model

func _ready() -> void:
	print("MODEL PATH: ", model.get_path())
	model.print_tree_pretty()
