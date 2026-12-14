class_name World
extends Node3D
## Assembles the lake scene: environment, terrain, water, boundary, structures, vegetation.

var boundary: PlayBoundary
var player: Player
var _opening_parts_left := 0


func _ready() -> void:
	_build_environment()
	_build_sun()

	add_child(LakeTerrain.new())
	add_child(LakeWater.new())
	add_child(ShoreStructures.new())
	add_child(Woods.new())
	add_child(BeachProps.new())
	add_child(AmbientMotes.new())

	boundary = PlayBoundary.new()
	add_child(boundary)

	_place_station(Workbench.new(), WorldShape.WORKBENCH_POSITION)
	_place_station(ContestOfficial.new(), WorldShape.OFFICIAL_POSITION)
	var cpu_bodies := {}
	for index in range(GameManager.players.size()):
		var info := GameManager.players[index]
		if not info.is_human:
			var body := CpuBody.new(info)
			add_child(body)
			body.place_at(WorldShape.OPENING_SPOTS[index])
			cpu_bodies[index] = body

	var spawn := WorldShape.SPAWN_POINT
	player = Player.new()
	player.position = Vector3(spawn.x, WorldShape.height_at(spawn.x, spawn.y) + 0.5, spawn.y)
	add_child(player)
	boundary.tracked_node = player

	var ui := UiController.new()
	add_child(ui)
	var hud := Hud.new()
	add_child(hud)

	var throw_hud := ThrowHud.new()
	add_child(throw_hud)
	var throw_camera := ThrowCamera.new()
	throw_camera.far = 600.0
	add_child(throw_camera)
	var director := RoundDirector.new()
	add_child(director)

	var cinematics := Cinematics.new()
	add_child(cinematics)
	cinematics.setup(player)
	cinematics.started.connect(throw_hud.show_skip_hint.bind(true))
	cinematics.finished.connect(throw_hud.show_skip_hint.bind(false))
	var birds := BirdsEyeView.new()
	add_child(birds)
	var preview := ThrowPreview.new()
	add_child(preview)
	var grove := StickGrove.new()
	add_child(grove)
	grove.setup(player)
	EventBus.phase_changed.connect(_on_phase_changed)
	director.setup(player, cpu_bodies, ui, throw_hud, throw_camera, cinematics, birds, preview)

	# Pan across the contestants, glide into the player's view, then start ready / set / go.
	_opening_parts_left = 2
	hud.announcement_finished.connect(_opening_part_done.bind(hud))
	cinematics.play(CutsceneShots.opening(), _opening_part_done.bind(hud), 1.6)


func _opening_part_done(hud: Hud) -> void:
	_opening_parts_left -= 1
	if _opening_parts_left == 0:
		hud.play_ready_set_go()


func _on_phase_changed(new_phase: int, _old_phase: int) -> void:
	boundary.set_extended(new_phase == GameTypes.Phase.STICKS)


func _place_station(station: Node3D, ground_position: Vector2) -> void:
	station.position = Vector3(ground_position.x, WorldShape.height_at(ground_position.x, ground_position.y), ground_position.y)
	add_child(station)


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.25, 0.45, 0.78)
	sky_material.sky_horizon_color = Color(0.72, 0.80, 0.86)
	sky_material.ground_horizon_color = Color(0.72, 0.78, 0.80)
	sky_material.ground_bottom_color = Color(0.25, 0.30, 0.28)

	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.72, 0.80, 0.86)
	environment.fog_density = 0.003
	environment.glow_enabled = true

	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)


func _build_sun() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30.0, -120.0, 0.0)
	sun.light_color = Color(1.0, 0.9, 0.75)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
