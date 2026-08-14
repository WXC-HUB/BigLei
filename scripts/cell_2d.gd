class_name Cell2D
extends Button

signal left_clicked(coord: Vector2i)
signal right_clicked(coord: Vector2i)
signal chord_clicked(coord: Vector2i)
signal chord_released(coord: Vector2i)

var coord := Vector2i.ZERO
var _left_down := false
var _right_down := false
var _chorded := false
var _icon := TextureRect.new()
var force_covered := false
var _cell_revealed := false

const NUMBER_COLORS := [Color("#e8e3d8"), Color("#1769d1"), Color("#18833d"), Color("#c33128"), Color("#743bb2"), Color("#9a5b0c"), Color("#b72d6e"), Color("#087e8b"), Color("#24201b")]
const FLAG_TEXTURE := preload("res://assets/art/items/flag.svg")
const ITEM_TEXTURES := {
	MinefieldModel.BuriedType.MINE: preload("res://assets/art/items/bomb.png"),
	MinefieldModel.BuriedType.DISGUISED_MINE: preload("res://assets/art/items/drill.png"),
	MinefieldModel.BuriedType.MOVING_MINE: preload("res://assets/art/items/rocket.png"),
	MinefieldModel.BuriedType.DETECTOR: preload("res://assets/art/items/detector.png"),
	MinefieldModel.BuriedType.DRONE: preload("res://assets/art/items/drone.png"),
}

func setup(cell_coord: Vector2i) -> void:
	coord = cell_coord
	name = "Cell_%02d_%02d" % [coord.x, coord.y]
	custom_minimum_size = Vector2(68, 68)
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "左键翻开 · 右键标记 · 双键推理"
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.visible = false
	add_child(_icon)

func refresh(cell: Dictionary, highlighted: bool, game_over: bool) -> void:
	disabled = game_over
	_cell_revealed = cell.revealed
	_icon.visible = false
	_icon.modulate = Color.WHITE
	modulate = Color.WHITE
	var font_color := Color("#fff7df")
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(7)
	style.set_border_width_all(2)
	style.border_color = Color("#ffe27b") if highlighted else Color("#5c4633")
	if force_covered or not cell.revealed:
		style.bg_color = Color("#f0c75f") if highlighted else Color("#9c845f")
		text = ""
		if cell.flagged:
			_icon.texture = FLAG_TEXTURE
			_icon.visible = true
	else:
		style.bg_color = Color("#ead7a7")
		var buried_type: MinefieldModel.BuriedType = cell.buried_type
		if buried_type == MinefieldModel.BuriedType.NONE:
			var displayed: int = cell.display_adjacent
			text = "?" if cell.corrupted else str(displayed) if displayed > 0 else ""
			font_color = Color("#6e3fa0") if cell.corrupted else NUMBER_COLORS[mini(displayed, NUMBER_COLORS.size() - 1)] if displayed > 0 else Color("#514634")
		else:
			text = ""
			_icon.texture = ITEM_TEXTURES[buried_type]
			_icon.visible = true
	add_theme_stylebox_override("normal", style)
	add_theme_stylebox_override("hover", style)
	add_theme_stylebox_override("pressed", style)
	add_theme_stylebox_override("disabled", style)
	for color_name in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_disabled_color"]:
		add_theme_color_override(color_name, font_color)

func play_reveal() -> void:
	scale = Vector2(0.72, 0.72)
	pivot_offset = size * 0.5
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.04).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT and event.button_index != MOUSE_BUTTON_RIGHT:
		return
	if event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_left_down = true
		else:
			_right_down = true
		if _left_down and _right_down and not _chorded:
			_chorded = true
			if _cell_revealed:
				chord_clicked.emit(coord)
			accept_event()
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		_left_down = false
	else:
		_right_down = false
	if not _left_down and not _right_down:
		if _chorded:
			chord_released.emit(coord)
		elif not _cell_revealed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				left_clicked.emit(coord)
			else:
				right_clicked.emit(coord)
		_chorded = false
	accept_event()
