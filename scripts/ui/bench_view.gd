class_name BenchView
extends SubViewportContainer
## The workbench scene seen through a viewport: a rock in a vise, tools on the table.
## Left-drag paints, right-drag turns the rock. Emits UV points; the window decides what to paint.

signal paint_requested(uv: Vector2)
signal paint_batch_done

const ROCK_DISPLAY_SIZE := 0.9

var painting_enabled := false

var _camera: Camera3D
var _scene_root: Node3D
var _pivot: Node3D
var _holder: Node3D
var _rock_view: RockView
var _data: RockData
var _painter: RockPainter
var _painting := false
var _rotating := false
var _last_paint_position := Vector2.ZERO
var _tool: MeshInstance3D
var _tool_tween: Tween


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(460.0, 360.0)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.14, 0.11, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.68, 0.6)
	environment.ambient_light_energy = 0.7
	var world := World3D.new()
	world.environment = environment

	var viewport := SubViewport.new()
	viewport.world_3d = world
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)

	_scene_root = Node3D.new()
	viewport.add_child(_scene_root)

	_camera = Camera3D.new()
	_camera.fov = 32.0
	var camera_position := Vector3(0.0, 1.0, 2.5)
	_camera.transform = Transform3D(Basis.looking_at(Vector3(0.0, 0.45, 0.0) - camera_position, Vector3.UP), camera_position)
	_scene_root.add_child(_camera)

	var key_light := DirectionalLight3D.new()
	key_light.transform = Transform3D(Basis.looking_at(Vector3(-0.3, -1.0, -0.5), Vector3.UP), Vector3.ZERO)
	key_light.light_energy = 0.9
	_scene_root.add_child(key_light)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.6, 0.6)
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 1.5
	lamp.omni_range = 5.0
	_scene_root.add_child(lamp)

	_build_bench()

	_pivot = Node3D.new()
	_pivot.position = Vector3(0.0, 0.5, 0.0)
	_scene_root.add_child(_pivot)
	_holder = Node3D.new()
	_pivot.add_child(_holder)
	_rock_view = RockView.new()
	_rock_view.visible = false
	_holder.add_child(_rock_view)


func set_rock(data: RockData) -> void:
	_data = data
	_rock_view.show_rock(data)
	_rock_view.visible = true
	_holder.scale = Vector3.ONE * (ROCK_DISPLAY_SIZE / data.largest_dimension())
	_pivot.rotation = Vector3(0.35, 0.0, 0.0)
	_painter = RockPainter.new(_rock_view.mesh as ArrayMesh, data.largest_dimension())


func clear_rock() -> void:
	_data = null
	_painter = null
	_painting = false
	_rock_view.visible = false


func refresh_rock_paint() -> void:
	if _data != null:
		_rock_view.refresh_paint(_data)


func play_tool(tool_color: Color) -> void:
	stop_tool()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_color = tool_color
	_tool = MeshInstance3D.new()
	_tool.mesh = box
	_tool.material_override = material
	_tool.position = Vector3(-0.5, 1.0, 0.25)
	_scene_root.add_child(_tool)

	_tool_tween = create_tween().set_loops()
	_tool_tween.tween_property(_tool, "position", Vector3(0.5, 0.8, 0.25), 0.25)
	_tool_tween.tween_property(_tool, "position", Vector3(-0.5, 1.0, 0.25), 0.25)


func stop_tool() -> void:
	if _tool_tween != null and _tool_tween.is_valid():
		_tool_tween.kill()
	if _tool != null:
		_tool.queue_free()
		_tool = null


func _gui_input(event: InputEvent) -> void:
	if _data == null:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_painting = button.pressed and painting_enabled
			if _painting:
				_last_paint_position = button.position
				_paint_at(button.position)
				paint_batch_done.emit()
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			_rotating = button.pressed
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _rotating:
			_pivot.global_rotate(Vector3.UP, motion.relative.x * 0.01)
			_pivot.global_rotate(Vector3.RIGHT, motion.relative.y * 0.01)
		elif _painting and painting_enabled:
			_paint_stroke(motion.position)


func _paint_stroke(to: Vector2) -> void:
	var steps := clampi(ceili(_last_paint_position.distance_to(to) / 4.0), 1, 8)
	for step in range(1, steps + 1):
		_paint_at(_last_paint_position.lerp(to, float(step) / float(steps)))
	_last_paint_position = to
	paint_batch_done.emit()


func _paint_at(position_in_view: Vector2) -> void:
	var origin := _camera.project_ray_origin(position_in_view)
	var direction := _camera.project_ray_normal(position_in_view)
	var to_local := _rock_view.global_transform.affine_inverse()
	var uv := _painter.pick_uv(to_local * origin, to_local.basis * direction)
	if uv.x >= 0.0:
		paint_requested.emit(uv)


func _build_bench() -> void:
	var wood := _material(Color(0.45, 0.3, 0.18))
	var dark_wood := _material(Color(0.28, 0.19, 0.12))
	var steel := _material(Color(0.4, 0.42, 0.45))
	var wall := _material(Color(0.22, 0.17, 0.13))

	_add_box(Vector3(4.0, 2.5, 0.1), Vector3(0.0, 0.9, -0.9), wall)
	_add_box(Vector3(3.2, 0.2, 1.6), Vector3(0.0, -0.1, 0.2), wood)
	_add_box(Vector3(0.2, 0.3, 0.5), Vector3(-0.78, 0.15, 0.0), steel)
	_add_box(Vector3(0.2, 0.3, 0.5), Vector3(0.78, 0.15, 0.0), steel)
	_add_box(Vector3(1.8, 0.04, 0.4), Vector3(0.0, 0.02, 0.0), dark_wood)

	_add_box(Vector3(0.05, 0.05, 0.3), Vector3(-1.2, 0.025, 0.65), steel)
	_add_cylinder(0.1, 0.08, Vector3(-0.65, 0.04, 0.7), _material(Color(0.7, 0.7, 0.72)))
	_add_cylinder(0.13, 0.1, Vector3(-0.05, 0.05, 0.7), _material(Color(0.5, 0.33, 0.22)))
	_add_box(Vector3(0.05, 0.05, 0.28), Vector3(0.5, 0.025, 0.65), steel)
	_add_cylinder(0.1, 0.07, Vector3(1.0, 0.035, 0.7), _material(Color(0.6, 0.55, 0.3)))


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


func _add_box(size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_scene_root.add_child(instance)


func _add_cylinder(radius: float, height: float, at: Vector3, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_scene_root.add_child(instance)
