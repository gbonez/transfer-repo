class_name LakeWater
extends MeshInstance3D
## Flat water plane with the wave shader. Large enough to cover the whole lake with margin.


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(110.0, 120.0)
	plane.subdivide_width = 110
	plane.subdivide_depth = 120
	mesh = plane

	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	material_override = material

	position = Vector3(WorldShape.LAKE_CENTER.x, WorldShape.WATER_LEVEL, WorldShape.LAKE_CENTER.y)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
