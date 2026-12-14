class_name Workbench
extends Interactable
## A wooden bench with a vise and a few tools on top. Opens the workbench window.


func _ready() -> void:
	prompt_text = "Use workbench [Click]"
	activated.connect(_on_activated)

	var wood := Color(0.5, 0.35, 0.2)
	var dark_wood := Color(0.32, 0.22, 0.14)
	var steel := Color(0.45, 0.47, 0.5)

	add_box(Vector3(2.0, 0.08, 0.9), Vector3(0.0, 0.94, 0.0), wood)
	add_box(Vector3(1.8, 0.05, 0.7), Vector3(0.0, 0.3, 0.0), dark_wood)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.38, 0.38]:
			add_box(Vector3(0.08, 0.9, 0.08), Vector3(x, 0.45, z), dark_wood)

	add_box(Vector3(0.22, 0.16, 0.26), Vector3(0.7, 1.06, 0.0), steel)
	add_cylinder(0.025, 0.3, Vector3(0.7, 1.12, 0.22), steel)
	add_box(Vector3(0.04, 0.03, 0.3), Vector3(-0.5, 1.0, 0.1), steel)
	add_cylinder(0.08, 0.06, Vector3(-0.1, 1.01, -0.15), Color(0.5, 0.33, 0.22))
	add_cylinder(0.06, 0.04, Vector3(-0.75, 1.0, -0.1), Color(0.75, 0.75, 0.78))

	add_box_collision(Vector3(2.0, 1.0, 0.9), Vector3(0.0, 0.5, 0.0))


func _on_activated() -> void:
	EventBus.ui_requested.emit(&"workbench")
