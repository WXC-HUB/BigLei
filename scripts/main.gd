extends Control

const BOARD_SIZE := 9
const UI_FONT: FontFile = preload("res://assets/fonts/NotoSansSC-Variable.ttf")
const Cell2DScript = preload("res://scripts/cell_2d.gd")
var model: MinefieldModel
var cell_views: Dictionary = {}
var highlighted: Array[Vector2i] = []
var boss_health_bar: ProgressBar
var boss_health_label: Label
var player_health_bar: ProgressBar
var player_health_label: Label
var status_label: Label
var board: GridContainer
var effects_layer: Control
var resolving := false
var queued_reveal_effects: Dictionary = {}

func _ready() -> void:
	ThemeDB.fallback_font = UI_FONT
	_build_ui()
	model = MinefieldModel.new(BOARD_SIZE, BOARD_SIZE)
	model.changed.connect(_refresh_board)
	model.game_finished.connect(_on_game_finished)
	model.effect_triggered.connect(_on_effect_triggered)
	model.reveal_sequence_requested.connect(_on_reveal_sequence_requested)
	start_new_game()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		start_new_game()

func start_new_game() -> void:
	model.reset()
	highlighted.clear()
	queued_reveal_effects.clear()
	_refresh_board()
	status_label.text = "左键翻开；右键标雷攻击 Boss；双键按数字格推理。"
	status_label.modulate = Color("#f7e1ae")

func _build_ui() -> void:
	var background := TextureRect.new()
	background.texture = preload("res://assets/art/boss_stage.png")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.modulate = Color(1, 1, 1, 0.78)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color("#17231a44")
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var boss_art := TextureRect.new()
	boss_art.texture = preload("res://assets/art/jade_boss_outlined.png")
	boss_art.position = Vector2(560, 24)
	boss_art.size = Vector2(220, 220)
	boss_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boss_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	boss_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_art)
	var player_art := TextureRect.new()
	player_art.texture = preload("res://assets/art/player_gardener.png")
	player_art.position = Vector2(330, 990)
	player_art.size = Vector2(170, 170)
	player_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	player_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	player_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(player_art)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	layout.add_theme_constant_override("separation", 14)
	add_child(layout)
	effects_layer = Control.new()
	effects_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	effects_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(effects_layer)

	var title := Label.new()
	title.text = "玉面扫雷王 · 2D 对局"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.modulate = Color("#f4d89a")
	layout.add_child(title)

	var health_row := HBoxContainer.new()
	health_row.add_theme_constant_override("separation", 8)
	health_row.custom_minimum_size.y = 30
	layout.add_child(health_row)
	var player_title := _health_title("玩家")
	health_row.add_child(player_title)
	player_health_bar = _compact_health_bar(Color("#52ca7b"))
	health_row.add_child(player_health_bar)
	player_health_label = _health_value()
	health_row.add_child(player_health_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	health_row.add_child(spacer)
	var boss_title := _health_title("Boss")
	health_row.add_child(boss_title)
	boss_health_bar = _compact_health_bar(Color("#d84e4a"))
	boss_health_bar.custom_minimum_size.x = 210
	health_row.add_child(boss_health_bar)
	boss_health_label = _health_value()
	health_row.add_child(boss_health_label)

	status_label = Label.new()
	status_label.custom_minimum_size.y = 42
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 18)
	layout.add_child(status_label)

	var board_holder := CenterContainer.new()
	board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(board_holder)
	board = GridContainer.new()
	board.columns = BOARD_SIZE
	board.add_theme_constant_override("h_separation", 4)
	board.add_theme_constant_override("v_separation", 4)
	board_holder.add_child(board)
	for y in BOARD_SIZE:
		for x in BOARD_SIZE:
			var coord := Vector2i(x, y)
			var view = Cell2DScript.new()
			view.setup(coord)
			view.left_clicked.connect(_on_left_clicked)
			view.right_clicked.connect(_on_right_clicked)
			view.chord_clicked.connect(_on_chord_clicked)
			view.chord_released.connect(_on_chord_released)
			board.add_child(view)
			cell_views[coord] = view

func _on_left_clicked(coord: Vector2i) -> void:
	if resolving:
		return
	highlighted.clear()
	model.reveal_cell(coord)

func _on_right_clicked(coord: Vector2i) -> void:
	if resolving:
		return
	highlighted.clear()
	model.flag_cell(coord)

func _on_chord_clicked(coord: Vector2i) -> void:
	if resolving:
		return
	highlighted = model.inspect_cell(coord)
	if highlighted.is_empty():
		status_label.text = "没有可确定的潜在雷区。"
	else:
		status_label.text = "已高亮%d个候选格；唯一解时自动标记。" % highlighted.size()
	_refresh_board()

func _on_chord_released(_coord: Vector2i) -> void:
	highlighted.clear()
	_refresh_board()

func _on_reveal_sequence_requested(coords: Array[Vector2i]) -> void:
	if coords.is_empty():
		return
	resolving = true
	for coord in coords:
		var view: Cell2D = cell_views.get(coord)
		if view:
			view.force_covered = true
	for coord in coords:
		var view: Cell2D = cell_views.get(coord)
		if view:
			view.force_covered = false
			view.refresh(model.cell_at(coord), highlighted.has(coord), false)
			await view.play_reveal()
			for value in queued_reveal_effects.get(coord, []):
				var effect_event: Dictionary = value
				await _play_effect(effect_event.kind, coord, effect_event.target)
			queued_reveal_effects.erase(coord)
			await get_tree().create_timer(0.01).timeout
	resolving = false

func _refresh_board() -> void:
	if model == null:
		return
	var game_over := model.state == MinefieldModel.GameState.WON or model.state == MinefieldModel.GameState.LOST
	for coord in cell_views:
		cell_views[coord].refresh(model.cell_at(coord), highlighted.has(coord), game_over)
	player_health_bar.max_value = MinefieldModel.PLAYER_MAX_HP
	player_health_bar.value = model.player_hp
	player_health_label.text = "%d / %d" % [model.player_hp, MinefieldModel.PLAYER_MAX_HP]
	boss_health_bar.max_value = MinefieldModel.BOSS_MAX_HP
	boss_health_bar.value = model.boss_hp
	boss_health_label.text = "%d / %d" % [model.boss_hp, MinefieldModel.BOSS_MAX_HP]
	if model.state == MinefieldModel.GameState.PLAYING and not model.last_event.is_empty():
		status_label.text = model.last_event

func _on_game_finished(won: bool) -> void:
	status_label.text = "玉面王败退！" if won else "生命耗尽，玉面王逃走了。"
	status_label.modulate = Color("#8cf2a8") if won else Color("#ff8a87")
func _on_effect_triggered(kind: StringName, origin: Vector2i, target: Vector2i) -> void:
	if kind != &"boss_hit":
		var pending: Array = queued_reveal_effects.get(origin, [])
		pending.append({"kind": kind, "target": target})
		queued_reveal_effects[origin] = pending
		return
	_play_effect(kind, origin, target)

func _play_effect(kind: StringName, origin: Vector2i, target: Vector2i) -> void:
	match kind:
		&"player_hit":
			await _play_burst(_cell_effect_position(origin), Color("#ff5d4f"))
			_spawn_float_text("-1 HP", Vector2(390, 1010), Color("#ff6b64"))
		&"boss_hit":
			await _play_icon_flight(preload("res://assets/art/items/bomb.png"), _cell_effect_position(origin), Vector2(680, 150), Color("#ffd463"))
			_spawn_float_text("Boss -700", Vector2(610, 190), Color("#ffd463"))
		&"detector":
			await _play_detector_scan(origin)
		&"drone":
			await _play_icon_flight(preload("res://assets/art/items/drone.png"), _cell_effect_position(origin), _cell_effect_position(target), Color("#b89cff"))
		_:
			await get_tree().process_frame

func _play_icon_flight(texture: Texture2D, from: Vector2, to: Vector2, color: Color) -> void:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.position = from - Vector2(24, 24)
	icon.size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effects_layer.add_child(icon)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(icon, "position", to - Vector2(24, 24), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(icon, "scale", Vector2(1.25, 1.25), 0.24)
	await tween.finished
	icon.queue_free()
	await _play_burst(to, color)

func _play_detector_scan(coord: Vector2i) -> void:
	var center := _cell_effect_position(coord)
	var scan := Panel.new()
	scan.position = center - Vector2(106, 106)
	scan.size = Vector2(212, 212)
	scan.pivot_offset = scan.size * 0.5
	scan.scale = Vector2(0.12, 0.12)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#52d9ff38")
	style.border_color = Color("#8cecff")
	style.set_border_width_all(4)
	style.set_corner_radius_all(16)
	scan.add_theme_stylebox_override("panel", style)
	effects_layer.add_child(scan)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(scan, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(scan, "modulate:a", 0.0, 0.28).set_delay(0.12)
	await tween.finished
	scan.queue_free()

func _play_burst(position: Vector2, color: Color) -> void:
	var burst := Label.new()
	burst.text = "✦"
	burst.position = position - Vector2(18, 24)
	burst.add_theme_font_size_override("font_size", 42)
	burst.add_theme_color_override("font_color", color)
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effects_layer.add_child(burst)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(burst, "scale", Vector2(1.8, 1.8), 0.16).set_trans(Tween.TRANS_BACK)
	tween.tween_property(burst, "modulate:a", 0.0, 0.16)
	await tween.finished
	burst.queue_free()

func _spawn_float_text(text: String, position: Vector2, color: Color) -> void:
	var effect := Label.new()
	effect.text = text
	effect.position = position
	effect.add_theme_font_size_override("font_size", 24)
	effect.add_theme_color_override("font_color", color)
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effects_layer.add_child(effect)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "position:y", position.y - 46.0, 0.55).set_trans(Tween.TRANS_SINE)
	tween.tween_property(effect, "modulate:a", 0.0, 0.55)
	tween.finished.connect(effect.queue_free)

func _cell_effect_position(coord: Vector2i) -> Vector2:
	var view: Control = cell_views.get(coord)
	return view.global_position + view.size * 0.5 if view else Vector2.ZERO

func _compact_health_bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(130, 14)
	bar.add_theme_stylebox_override("background", _flat_style(Color("#2a2625")))
	bar.add_theme_stylebox_override("fill", _flat_style(color))
	return bar

func _health_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.modulate = Color("#f4d89a")
	label.add_theme_font_size_override("font_size", 16)
	return label

func _health_value() -> Label:
	var label := Label.new()
	label.modulate = Color("#f4d89a")
	label.add_theme_font_size_override("font_size", 15)
	return label

func _flat_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(12)
	return style
