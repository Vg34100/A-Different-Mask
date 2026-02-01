extends CharacterBody3D

@onready var model := $Model

func _ready() -> void:
	print("MODEL PATH: ", model.get_path())
	model.print_tree_pretty()
