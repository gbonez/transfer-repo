class_name WorkbenchWindow
extends ModalWindow
## Workbench: put one rock in the vise, draw on it, and improve up to two hidden stats (permanent).
## Drawings live on the RockData immediately, so closing for any reason keeps them.

const PALETTE := [
	Color(0.86, 0.16, 0.16),
	Color(0.95, 0.50, 0.10),
	Color(0.96, 0.85, 0.20),
	Color(0.20, 0.65, 0.25),
	Color(0.10, 0.60, 0.60),
	Color(0.15, 0.35, 0.85),
	Color(0.55, 0.25, 0.75),
	Color(0.95, 0.50, 0.70),
	Color(0.45, 0.28, 0.15),
	Color(0.97, 0.97, 0.97),
	Color(0.50, 0.50, 0.50),
	Color(0.05, 0.05, 0.05),
]
const BRUSH_NAMES := ["Small", "Medium", "Large"]
const BRUSH_SIZES := [5.0, 10.0, 18.0]
const REFINEMENTS := [
	{"stat": "smoothness", "name": "Chisel", "text": "smoother skips", "color": Color(0.7, 0.72, 0.75)},
	{"stat": "lightness", "name": "Rock Polish", "text": "throws farther", "color": Color(0.9, 0.9, 0.6)},
	{"stat": "handiness", "name": "Clay Coat", "text": "steadier aim", "color": Color(0.6, 0.4, 0.28)},
	{"stat": "coolness", "name": "Spin Grooves", "text": "better tricks", "color": Color(0.5, 0.7, 0.9)},
	{"stat": "balance", "name": "Balance Putty", "text": "steadier spin", "color": Color(0.7, 0.6, 0.3)},
	{"stat": "curl", "name": "Curl Wax", "text": "bends farther", "color": Color(0.55, 0.85, 0.75)},
]
const LIST_COLUMNS := 4
const LIST_SLOT := 64.0
const REFINE_SECONDS := 2.0
const REFINE_MIN_GAIN := 20
const REFINE_MAX_GAIN := 30

var _bench: BenchView
var _rock_grid: GridContainer
var _status_label: Label
var _refine_header: Label
var _progress: ProgressBar
var _take_out_button: Button
var _refine_buttons: Array[Button] = []
var _swatches: Array[Button] = []
var _brush_buttons: Array[Button] = []
var _rock: RockData
var _rock_index := -1
var _busy := false
var _color_index := 0
var _brush_index := 1
var _refine_tween: Tween


func _init() -> void:
	window_title = "Workbench"


func close() -> void:
	_return_rock()
	super.close()


func _build_content(body: VBoxContainer) -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	body.add_child(columns)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	columns.add_child(left)

	_bench = BenchView.new()
	_bench.paint_requested.connect(_on_paint_requested)
	_bench.paint_batch_done.connect(_on_paint_batch_done)
	left.add_child(_bench)

	_status_label = Label.new()
	_status_label.custom_minimum_size = Vector2(0.0, 48.0)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_status_label)

	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0.0, 12.0)
	left.add_child(_progress)

	left.add_child(_make_palette())
	left.add_child(_make_brush_row())

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(320.0, 0.0)
	columns.add_child(right)

	var list_header := Label.new()
	list_header.text = "Pockets: click a rock to put it in the vise"
	right.add_child(list_header)

	_rock_grid = GridContainer.new()
	_rock_grid.columns = LIST_COLUMNS
	_rock_grid.add_theme_constant_override("h_separation", 6)
	_rock_grid.add_theme_constant_override("v_separation", 6)
	right.add_child(_rock_grid)

	_take_out_button = Button.new()
	_take_out_button.text = "Take rock out of the vise"
	_take_out_button.pressed.connect(_on_take_out_pressed)
	right.add_child(_take_out_button)

	right.add_child(HSeparator.new())

	_refine_header = Label.new()
	_refine_header.text = "Improve (permanent, two per rock)"
	right.add_child(_refine_header)

	for i in range(REFINEMENTS.size()):
		var option: Dictionary = REFINEMENTS[i]
		var button := Button.new()
		button.text = "%s: %s" % [option["name"], option["text"]]
		button.custom_minimum_size = Vector2(0.0, 34.0)
		button.pressed.connect(_on_refine_pressed.bind(i))
		right.add_child(button)
		_refine_buttons.append(button)

	var leave := Button.new()
	leave.text = "Leave workbench"
	leave.custom_minimum_size = Vector2(0.0, 36.0)
	leave.pressed.connect(close)
	right.add_child(leave)

	Inventory.changed.connect(_refresh_rock_list)
	_refresh_rock_list()
	_update_swatches()
	_update_controls()
	_set_status("Pick a rock from your pockets to put it in the vise.")


func _make_palette() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 12
	grid.add_theme_constant_override("h_separation", 4)
	for i in range(PALETTE.size()):
		var color: Color = PALETTE[i]
		var swatch := Button.new()
		swatch.toggle_mode = true
		swatch.custom_minimum_size = Vector2(34.0, 28.0)
		swatch.add_theme_stylebox_override("normal", _swatch_style(color, false))
		swatch.add_theme_stylebox_override("hover", _swatch_style(color, false))
		swatch.add_theme_stylebox_override("pressed", _swatch_style(color, true))
		swatch.add_theme_stylebox_override("hover_pressed", _swatch_style(color, true))
		swatch.pressed.connect(_on_swatch_pressed.bind(i))
		grid.add_child(swatch)
		_swatches.append(swatch)
	return grid


func _make_brush_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.text = "Brush:"
	row.add_child(label)
	for i in range(BRUSH_NAMES.size()):
		var button := Button.new()
		button.toggle_mode = true
		button.text = BRUSH_NAMES[i]
		button.button_pressed = i == _brush_index
		button.pressed.connect(_on_brush_pressed.bind(i))
		row.add_child(button)
		_brush_buttons.append(button)
	var hint := Label.new()
	hint.text = "  Left drag: draw   Right drag: turn the rock"
	hint.modulate = Color(1.0, 1.0, 1.0, 0.6)
	row.add_child(hint)
	return row


func _swatch_style(color: Color, selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	style.set_border_width_all(3 if selected else 1)
	style.border_color = Color.WHITE if selected else Color(0.0, 0.0, 0.0, 0.6)
	return style


func _refresh_rock_list() -> void:
	for child in _rock_grid.get_children():
		_rock_grid.remove_child(child)
		child.queue_free()

	if Inventory.count() == 0:
		var empty := Label.new()
		empty.text = "No rocks in your pockets."
		_rock_grid.add_child(empty)
		return

	for i in range(Inventory.SLOT_COUNT):
		var rock := Inventory.slots[i]
		if rock == null:
			continue
		var button := Button.new()
		button.custom_minimum_size = Vector2(LIST_SLOT, LIST_SLOT)
		_rock_grid.add_child(button)
		var preview := RockPreview.new(int(LIST_SLOT) - 8)
		preview.show_rock(rock)
		button.add_child(preview)
		preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if _busy:
			button.disabled = true
		else:
			if not rock.can_refine():
				button.tooltip_text = "Fully improved (you can still draw on it)"
			button.mouse_entered.connect(preview.set_spinning.bind(true))
			button.mouse_exited.connect(preview.set_spinning.bind(false))
			button.pressed.connect(_insert_rock.bind(i))


func _update_swatches() -> void:
	for i in range(_swatches.size()):
		_swatches[i].set_pressed_no_signal(i == _color_index)
	for i in range(_brush_buttons.size()):
		_brush_buttons[i].set_pressed_no_signal(i == _brush_index)


func _update_controls() -> void:
	var has_rock := _rock != null
	var can_refine := has_rock and _rock.can_refine()
	for button in _refine_buttons:
		button.disabled = _busy or not can_refine
	_take_out_button.disabled = _busy or not has_rock
	_bench.painting_enabled = has_rock and not _busy
	if has_rock:
		_refine_header.text = "Improve (permanent). Improvements left on this rock: %d" % _rock.refinements_left()
	else:
		_refine_header.text = "Improve (permanent, two per rock)"


func _set_status(text: String) -> void:
	_status_label.text = text


func _insert_rock(index: int) -> void:
	if _busy:
		return
	var rock := Inventory.slots[index]
	if rock == null:
		return
	Inventory.remove_at(index)
	_return_rock()
	_rock = rock
	_rock_index = index
	_bench.set_rock(rock)
	_update_controls()
	_set_status("%s\nDraw on the rock, or improve it. Improving is permanent." % rock.hint())


func _return_rock() -> void:
	if _refine_tween != null and _refine_tween.is_valid():
		_refine_tween.kill()
	_busy = false
	if _bench != null:
		_bench.stop_tool()
		_bench.clear_rock()
	if _progress != null:
		_progress.value = 0.0
	if _rock == null:
		return
	var rock := _rock
	var index := _rock_index
	_rock = null
	_rock_index = -1
	Inventory.put_back(rock, index)


func _on_take_out_pressed() -> void:
	if _busy:
		return
	_return_rock()
	_update_controls()
	_set_status("Pick a rock from your pockets to put it in the vise.")


func _on_swatch_pressed(index: int) -> void:
	_color_index = index
	_update_swatches()


func _on_brush_pressed(index: int) -> void:
	_brush_index = index
	_update_swatches()


func _on_paint_requested(uv: Vector2) -> void:
	if _rock == null or _busy:
		return
	var first_stroke := _rock.paint_image == null
	_rock.ensure_paint()
	if first_stroke:
		_bench.refresh_rock_paint()
	RockPainter.stamp(_rock.paint_image, uv, PALETTE[_color_index], BRUSH_SIZES[_brush_index])


func _on_paint_batch_done() -> void:
	if _rock != null and _rock.paint_texture != null:
		_rock.paint_texture.update(_rock.paint_image)


func _on_refine_pressed(option_index: int) -> void:
	if _busy:
		return
	if _rock == null:
		_set_status("Put a rock in the vise first.")
		return
	var dialog := ConfirmDialog.new(
		"Improve this rock?",
	"This is permanent. Each rock can be improved twice, and the improvement is random in size. Finish any drawing first.",
		"Improve it",
		"Not yet",
	)
	dialog.confirmed.connect(_start_refinement.bind(option_index))
	get_parent().add_child(dialog)


func _start_refinement(option_index: int) -> void:
	if _rock == null or _busy:
		return
	var option: Dictionary = REFINEMENTS[option_index]
	_busy = true
	_update_controls()
	_refresh_rock_list()
	_set_status("%s..." % option["name"])
	_progress.value = 0.0
	_bench.play_tool(option["color"])

	_refine_tween = create_tween()
	_refine_tween.tween_property(_progress, "value", 100.0, REFINE_SECONDS)
	_refine_tween.tween_callback(_finish_refinement.bind(option_index))
	_refine_tween.tween_interval(1.4)
	_refine_tween.tween_callback(_eject_refined_rock)


func _finish_refinement(option_index: int) -> void:
	var option: Dictionary = REFINEMENTS[option_index]
	_rock.apply_refinement(option["stat"], randi_range(REFINE_MIN_GAIN, REFINE_MAX_GAIN))
	_bench.stop_tool()
	_set_status("The rock feels different...")


func _eject_refined_rock() -> void:
	if _rock != null and _rock.can_refine():
		_busy = false
		_progress.value = 0.0
		_refresh_rock_list()
		_update_controls()
		_set_status("%s\nYou can improve this rock once more." % _rock.hint())
		return
	_return_rock()
	_update_controls()
	_set_status("Pick another rock, or leave the workbench.")
