class_name Woods
extends Node3D
## Pines and broadleaf trees scattered with a fixed seed, kept out of the playable area, the cabin and the island.

const PINE_COUNT := 450
const BROADLEAF_COUNT := 120
const MIN_GROUND_HEIGHT := 0.6
const CABIN_CLEARANCE := 7.0
const ISLAND_CLEARANCE := 9.0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 424242
	var keep_out := WorldShape.expanded_boundary(3.0)
	var pine_transforms := _scatter(PINE_COUNT, keep_out)
	var broadleaf_transforms := _scatter(BROADLEAF_COUNT, keep_out)
	pine_transforms.append_array(_island_trees(2, 0.55))
	broadleaf_transforms.append_array(_island_trees(3, 0.5))

	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.3, 0.2, 0.12)
	trunk_material.roughness = 0.95

	_add_trees(pine_transforms, _pine_trunk(), trunk_material, _pine_foliage(), _foliage_material(Color(0.1, 0.27, 0.14)))
	_add_trees(broadleaf_transforms, _broadleaf_trunk(), trunk_material, _broadleaf_foliage(), _foliage_material(Color(0.2, 0.38, 0.12)))


func _scatter(count: int, keep_out: PackedVector2Array) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var near_window := Rect2(-70.0, 12.0, 140.0, 60.0)
	var far_window := Rect2(-112.0, -132.0, 224.0, 224.0)
	var attempts := 0
	var clearing := WorldShape.stick_polygon()
	while result.size() < count and attempts < count * 30:
		attempts += 1
		var window := near_window if _rng.randf() < 0.55 else far_window
		var x := _rng.randf_range(window.position.x, window.end.x)
		var z := _rng.randf_range(window.position.y, window.end.y)
		var ground := WorldShape.height_at(x, z)
		if ground < MIN_GROUND_HEIGHT:
			continue
		var point := Vector2(x, z)
		if Geometry2D.is_point_in_polygon(point, keep_out):
			continue
		if Geometry2D.is_point_in_polygon(point, clearing):
			continue
		if point.distance_to(WorldShape.CABIN_POSITION) < CABIN_CLEARANCE:
			continue
		if point.distance_to(WorldShape.ISLAND_CENTER) < ISLAND_CLEARANCE:
			continue
		var scale_factor := _rng.randf_range(0.8, 1.6)
		var rotation_basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale_factor)
		result.append(Transform3D(rotation_basis, Vector3(x, ground - 0.15, z)))
	return result


## A few small trees ringing the island's green top, leaving the middle clear for landing.
func _island_trees(count: int, base_scale: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var attempts := 0
	while result.size() < count and attempts < 60:
		attempts += 1
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(2.4, 3.6)
		var x := WorldShape.ISLAND_CENTER.x + cos(angle) * radius
		var z := WorldShape.ISLAND_CENTER.y + sin(angle) * radius
		var ground := WorldShape.height_at(x, z)
		if ground < 0.3:
			continue
		var scale_factor := base_scale * _rng.randf_range(0.85, 1.2)
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale_factor)
		result.append(Transform3D(basis, Vector3(x, ground - 0.1, z)))
	return result


func _add_trees(transforms: Array[Transform3D], trunk_mesh: Mesh, trunk_material: Material, foliage_mesh: Mesh, foliage_material: Material) -> void:
	if transforms.is_empty():
		return

	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = transforms.size()

	var foliage := MultiMesh.new()
	foliage.transform_format = MultiMesh.TRANSFORM_3D
	foliage.use_colors = true
	foliage.mesh = foliage_mesh
	foliage.instance_count = transforms.size()

	for i in range(transforms.size()):
		trunks.set_instance_transform(i, transforms[i])
		foliage.set_instance_transform(i, transforms[i])
		var tint := _rng.randf_range(0.8, 1.15)
		foliage.set_instance_color(i, Color(tint, tint * _rng.randf_range(0.95, 1.1), tint * 0.95, 1.0))

	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.multimesh = trunks
	trunk_instance.material_override = trunk_material
	add_child(trunk_instance)

	var foliage_instance := MultiMeshInstance3D.new()
	foliage_instance.multimesh = foliage
	foliage_instance.material_override = foliage_material
	add_child(foliage_instance)


func _foliage_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/foliage.gdshader")
	material.set_shader_parameter("base_color", color)
	return material


func _lifted(source: Mesh, lift: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.append_from(source, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, lift, 0.0)))
	return surface.commit()


func _pine_trunk() -> ArrayMesh:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.2
	trunk.height = 4.0
	trunk.radial_segments = 6
	trunk.rings = 1
	return _lifted(trunk, 2.0)


func _pine_foliage() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in range(3):
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.6 - float(layer) * 0.4
		cone.height = 2.2
		cone.radial_segments = 8
		cone.rings = 1
		cone.cap_top = false
		surface.append_from(cone, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.2 + float(layer) * 1.3, 0.0)))
	return surface.commit()


func _broadleaf_trunk() -> ArrayMesh:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.15
	trunk.bottom_radius = 0.24
	trunk.height = 3.2
	trunk.radial_segments = 6
	trunk.rings = 1
	return _lifted(trunk, 1.6)


func _broadleaf_foliage() -> ArrayMesh:
	var crown := SphereMesh.new()
	crown.radius = 1.7
	crown.height = 3.0
	crown.radial_segments = 8
	crown.rings = 4
	return _lifted(crown, 3.8)
