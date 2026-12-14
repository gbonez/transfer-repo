class_name Interactable
extends StaticBody3D
## A solid object the player can click while looking at it. Subclasses set prompt_text and build their look.

signal activated

var prompt_text := ""


func _init() -> void:
	collision_layer = WorldShape.LAYER_INTERACTABLE | WorldShape.LAYER_WORLD
	collision_mask = 0


func activate() -> void:
	activated.emit()


func add_box(size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add_mesh(mesh, at, color)


func add_cylinder(radius: float, height: float, at: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	_add_mesh(mesh, at, color)


func add_box_collision(size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	add_child(collision)


func _add_mesh(mesh: Mesh, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
