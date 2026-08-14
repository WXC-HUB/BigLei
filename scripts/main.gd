extends Node3D

const BOARD_SIZE := 9
const ITEM_ORDER := [
	MinefieldModel.BuriedType.ROCKET,
	MinefieldModel.BuriedType.BOMB,
	MinefieldModel.BuriedType.DRILL,
	MinefieldModel.BuriedType.BARREL,
	MinefieldModel.BuriedType.DETECTOR,
	MinefieldModel.BuriedType.DRONE,
	MinefieldModel.BuriedType.SUPPLY,
]
const ITEM_SHORT := {
	MinefieldModel.BuriedType.ROCKET: "火箭 ▲",
	MinefieldModel.BuriedType.BOMB: "炸弹 ●",
	MinefieldModel.BuriedType.DRILL: "钻头 ▼",
	MinefieldModel.BuriedType.BARREL: "炸药 ▣",
	MinefieldModel.BuriedType.DETECTOR: "探测 ◎",
	MinefieldModel.BuriedType.DRONE: "无人机 ◆",
	MinefieldModel.BuriedType.SUPPLY: "补给",
}

var model: MinefieldModel
var event_bus: MinefieldEventBus
var cell_views: Dictionary = {}
var minefield_root: Node3D
var effects_root: Node3D
var boss_health_bar: ProgressBar
var boss_health_label: Label
var digs_label: Label
var status_label: Label
var item_labels: Dictionary = {}
var boss_sprite: Sprite3D

func _ready() -> void:
	_build_background()
	event_bus = MinefieldEventBus.new()
	event_bus.name = "MinefieldEventBus"
	add_child(event_bus)
	event_bus.event_started.connect(_on_resolution_event)
	_build_world()
	_build_hud()
	start_new_game()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		start_new_game()

func start_new_game() -> void:
	if model == null:
		model = MinefieldModel.new(BOARD_SIZE, BOARD_SIZE)
		model.set_event_bus(event_bus)
		model.changed.connect(_refresh_board)
		model.game_finished.connect(_on_game_finished)
	else:
		model.reset()
	for child in minefield_root.get_children(): child.queue_free()
	for child in effects_root.get_children(): child.queue_free()
	cell_views.clear()
	for y in BOARD_SIZE:
		for x in BOARD_SIZE:
			var coord := Vector2i(x, y)
			var view := CellView.new()
			view.setup(coord)
			view.position = Vector3(x - 4.0, 0.2, y - 4.0)
			view.cell_input.connect(_on_cell_input)
			minefield_root.add_child(view)
			cell_views[coord] = view
	status_label.text = "点击棋盘，挖出武器攻击玉面王！"
	status_label.modulate = Color("#f7e1ae")
	_refresh_board()

func reveal_cell(coord: Vector2i) -> void:
	model.reveal_cell(coord)

func _on_cell_input(coord: Vector2i) -> void:
	if not event_bus.is_busy():
		reveal_cell(coord)

func _refresh_board() -> void:
	var game_over := model.state == MinefieldModel.GameState.WON or model.state == MinefieldModel.GameState.LOST
	for coord in cell_views:
		cell_views[coord].update_from(model.cell_at(coord), game_over)
	boss_health_bar.value = model.boss_hp
	boss_health_label.text = "%d / %d" % [model.boss_hp, MinefieldModel.BOSS_MAX_HP]
	digs_label.text = "⛏  无限挖掘"
	for buried_type in ITEM_ORDER:
		item_labels[buried_type].text = "%s  ×%d" % [ITEM_SHORT[buried_type], model.found_count(buried_type)]
	if model.state == MinefieldModel.GameState.PLAYING and not model.last_event.is_empty():
		status_label.text = model.last_event

func _on_game_finished(won: bool) -> void:
	status_label.text = "玉面王败退！" if won else "铁铲用尽，玉面王逃走了"
	status_label.modulate = Color("#8cf2a8") if won else Color("#ff8a87")

func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	layer.name = "BossBackdrop"
	add_child(layer)
	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color("#17151f")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(background)
	var spotlight := Polygon2D.new()
	spotlight.polygon = PackedVector2Array([Vector2(305, 0), Vector2(595, 0), Vector2(760, 780), Vector2(140, 780)])
	spotlight.color = Color("#c8ad7330")
	layer.add_child(spotlight)
	for side in [-1, 1]:
		var curtain := Polygon2D.new()
		curtain.polygon = PackedVector2Array([
			Vector2(0 if side < 0 else 900, 0),
			Vector2(185 if side < 0 else 715, 0),
			Vector2(105 if side < 0 else 795, 720),
			Vector2(0 if side < 0 else 900, 815),
		])
		curtain.color = Color("#4a1723")
		layer.add_child(curtain)

func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff0d1")
	env.ambient_light_energy = 0.72
	environment.environment = env
	add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-58, -32, 0)
	light.light_energy = 0.9
	light.shadow_enabled = true
	add_child(light)
	var camera := Camera3D.new()
	camera.name = "GameCamera"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 45.0
	camera.v_offset = 1.2
	camera.position = Vector3(0.0, 11.0, 21.0)
	camera.look_at_from_position(camera.position, Vector3.ZERO, Vector3.UP)
	add_child(camera)
	boss_sprite = Sprite3D.new()
	boss_sprite.name = "JadeBoss"
	boss_sprite.texture = load("res://assets/art/jade_boss_outlined.png")
	boss_sprite.position = Vector3(0.0, 4.9, -4.65)
	boss_sprite.pixel_size = 0.024
	boss_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	boss_sprite.shaded = false
	boss_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	add_child(boss_sprite)
	var float_tween := create_tween().set_loops()
	float_tween.tween_property(boss_sprite, "position:y", 5.12, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	float_tween.tween_property(boss_sprite, "position:y", 4.9, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var ground := MeshInstance3D.new()
	ground.name = "GroundPlane"
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(10.2, 0.28, 10.2)
	ground.mesh = ground_mesh
	ground.position.y = -0.17
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#51493e")
	material.roughness = 1.0
	ground.material_override = material
	add_child(ground)
	minefield_root = Node3D.new()
	minefield_root.name = "MinefieldRoot"
	add_child(minefield_root)
	effects_root = Node3D.new()
	effects_root.name = "EffectsRoot"
	add_child(effects_root)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.name = "BattleHUD"
	add_child(layer)
	var boss_panel := PanelContainer.new()
	boss_panel.position = Vector2(38, 26)
	boss_panel.size = Vector2(824, 112)
	boss_panel.add_theme_stylebox_override("panel", _panel_style(Color("#171615e8"), Color("#d6aa5b"), 3, 18))
	layer.add_child(boss_panel)
	var boss_box := VBoxContainer.new()
	boss_box.add_theme_constant_override("separation", 4)
	boss_panel.add_child(boss_box)
	var boss_title := Label.new()
	boss_title.text = "☠  玉 面 王  BOSS"
	boss_title.add_theme_font_size_override("font_size", 27)
	boss_title.modulate = Color("#ff6a5f")
	boss_box.add_child(boss_title)
	boss_health_bar = ProgressBar.new()
	boss_health_bar.max_value = MinefieldModel.BOSS_MAX_HP
	boss_health_bar.show_percentage = false
	boss_health_bar.custom_minimum_size.y = 30
	boss_health_bar.add_theme_stylebox_override("background", _flat_style(Color("#201b1b"), 10))
	boss_health_bar.add_theme_stylebox_override("fill", _flat_style(Color("#c83e3e"), 10))
	boss_box.add_child(boss_health_bar)
	boss_health_label = Label.new()
	boss_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_health_label.add_theme_font_size_override("font_size", 18)
	boss_box.add_child(boss_health_label)

	var dig_badge := PanelContainer.new()
	dig_badge.position = Vector2(52, 900)
	dig_badge.size = Vector2(330, 64)
	dig_badge.add_theme_stylebox_override("panel", _panel_style(Color("#211d19e8"), Color("#d7b873"), 2, 14))
	layer.add_child(dig_badge)
	digs_label = Label.new()
	digs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	digs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	digs_label.add_theme_font_size_override("font_size", 24)
	dig_badge.add_child(digs_label)

	status_label = Label.new()
	status_label.position = Vector2(400, 902)
	status_label.size = Vector2(450, 62)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 19)
	layer.add_child(status_label)

	var tray := PanelContainer.new()
	tray.position = Vector2(28, 978)
	tray.size = Vector2(844, 188)
	tray.add_theme_stylebox_override("panel", _panel_style(Color("#d8c7a5f2"), Color("#312a23"), 5, 18))
	layer.add_child(tray)
	var tray_box := VBoxContainer.new()
	tray_box.add_theme_constant_override("separation", 8)
	tray.add_child(tray_box)
	var tray_title := Label.new()
	tray_title.text = "本局发现的道具"
	tray_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tray_title.modulate = Color("#342c25")
	tray_title.add_theme_font_size_override("font_size", 21)
	tray_box.add_child(tray_title)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 7)
	tray_box.add_child(grid)
	for buried_type in ITEM_ORDER:
		var label := Label.new()
		label.custom_minimum_size = Vector2(190, 42)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.modulate = Color("#2c2823")
		label.add_theme_font_size_override("font_size", 17)
		grid.add_child(label)
		item_labels[buried_type] = label

func _on_resolution_event(event: Dictionary) -> void:
	await _play_resolution_event(event)
	event_bus.complete_current()

func _play_resolution_event(event: Dictionary) -> void:
	var kind: StringName = event.kind
	var payload: Dictionary = event.payload
	match kind:
		&"dig_batch", &"detector_batch", &"drone_dig":
			await _play_batch(payload.origin, payload.coords)
		&"item_reveal":
			var view: CellView = cell_views.get(payload.coord)
			if view: await view.play_flip(0.0, 0.1)
		&"detector": await _play_detector_pulse(payload.coord)
		&"drone": await _play_drone_flight(payload.coord, payload.target)
		&"supply": await _play_supply(payload.coord)
		&"rocket", &"bomb", &"drill", &"barrel": await _play_attack(kind, payload.coord)
		_: await get_tree().process_frame

func _play_batch(origin: Vector2i, coords: Array) -> void:
	var max_delay := 0.0
	for value in coords:
		var coord: Vector2i = value
		var distance: int = absi(coord.x - origin.x) + absi(coord.y - origin.y)
		var delay: float = minf(distance * 0.03, 0.12)
		max_delay = maxf(max_delay, delay)
		var view: CellView = cell_views.get(coord)
		if view: view.play_flip(delay, 0.1)
	await get_tree().create_timer(max_delay + 0.12).timeout

func _play_attack(kind: StringName, coord: Vector2i) -> void:
	var colors := {&"rocket": Color("#ff6145"), &"bomb": Color("#29272c"), &"drill": Color("#57a7d2"), &"barrel": Color("#f09a39")}
	var projectile := _make_particle(colors[kind], 0.18 if kind != &"barrel" else 0.28)
	projectile.position = _cell_world_position(coord) + Vector3.UP * 0.5
	effects_root.add_child(projectile)
	var target := boss_sprite.global_position + Vector3(0.0, 0.2, 0.25)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(projectile, "position", target, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(projectile, "scale", Vector3(1.8, 1.8, 1.8), 0.48)
	await tween.finished
	projectile.queue_free()
	await _play_boss_hit(colors[kind])

func _play_boss_hit(color: Color) -> void:
	var origin := boss_sprite.global_position + Vector3(0.0, 0.2, 0.25)
	boss_sprite.modulate = Color.WHITE
	boss_sprite.position.x = 0.0
	boss_sprite.scale = Vector3.ONE
	var hit_tween := create_tween()
	hit_tween.tween_property(boss_sprite, "modulate", Color("#ff655f"), 0.055)
	hit_tween.parallel().tween_property(boss_sprite, "position:x", -0.22, 0.055)
	hit_tween.parallel().tween_property(boss_sprite, "scale", Vector3(1.1, 0.9, 1.0), 0.055)
	hit_tween.tween_property(boss_sprite, "position:x", 0.2, 0.065)
	hit_tween.tween_property(boss_sprite, "position:x", -0.1, 0.055)
	hit_tween.tween_property(boss_sprite, "position:x", 0.0, 0.06)
	hit_tween.parallel().tween_property(boss_sprite, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK)
	hit_tween.parallel().tween_property(boss_sprite, "modulate", Color.WHITE, 0.1)
	for i in 16:
		var mote := _make_particle(color, 0.1)
		mote.position = origin
		effects_root.add_child(mote)
		var angle := TAU * i / 16.0
		var target := origin + Vector3(cos(angle), sin(angle), sin(angle * 2.0)) * 1.2
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(mote, "position", target, 0.3)
		tween.tween_property(mote, "scale", Vector3.ZERO, 0.3)
		tween.finished.connect(mote.queue_free)
	await hit_tween.finished
	await get_tree().create_timer(0.08).timeout

func _play_detector_pulse(coord: Vector2i) -> void:
	var pulse := _make_particle(Color("#58c7ff80"), 0.45)
	pulse.position = _cell_world_position(coord) + Vector3.UP * 0.22
	pulse.scale = Vector3(0.15, 0.08, 0.15)
	effects_root.add_child(pulse)
	var tween := create_tween()
	tween.tween_property(pulse, "scale", Vector3(5.0, 0.12, 5.0), 0.42)
	await tween.finished
	pulse.queue_free()

func _play_drone_flight(from: Vector2i, target: Vector2i) -> void:
	var start := _cell_world_position(from) + Vector3.UP * 0.65
	var finish := _cell_world_position(target) + Vector3.UP * 0.35
	for i in 7:
		var mote := _make_particle(Color("#b99cff"), 0.09)
		mote.position = start
		effects_root.add_child(mote)
		var tween := create_tween()
		tween.tween_interval(i * 0.03)
		tween.tween_property(mote, "position", finish, 0.3)
		tween.finished.connect(mote.queue_free)
	await get_tree().create_timer(0.52).timeout

func _play_supply(coord: Vector2i) -> void:
	var origin := _cell_world_position(coord)
	for i in 8:
		var mote := _make_particle(Color("#72efa0"), 0.1)
		mote.position = origin + Vector3((i % 3 - 1) * 0.15, 0.2, (i / 3 - 1) * 0.15)
		effects_root.add_child(mote)
		var tween := create_tween()
		tween.tween_property(mote, "position:y", mote.position.y + 1.0, 0.38)
		tween.finished.connect(mote.queue_free)
	await get_tree().create_timer(0.42).timeout

func _cell_world_position(coord: Vector2i) -> Vector3:
	var view: CellView = cell_views.get(coord)
	return view.global_position if view else Vector3.ZERO

func _make_particle(color: Color, radius: float) -> MeshInstance3D:
	var particle := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	particle.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = Color(color.r, color.g, color.b)
	material.emission_energy_multiplier = 2.4
	if color.a < 1.0: material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particle.material_override = material
	return particle

func _panel_style(color: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := _flat_style(color, radius)
	style.border_color = border
	style.set_border_width_all(width)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _flat_style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style
