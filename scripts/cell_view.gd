class_name CellView
extends StaticBody3D

signal cell_input(coord: Vector2i)

var coord := Vector2i.ZERO
var _mesh := MeshInstance3D.new()
var _label := Label3D.new()
var _item_sprite := Sprite3D.new()
var _material := StandardMaterial3D.new()
var _can_hover := true

const COVERED := Color("#5c5a52")
const HOVERED := Color("#887b62")
const REVEALED := Color("#817765")
const COLORS := {
	MinefieldModel.BuriedType.DETECTOR: Color("#48a9c5"),
	MinefieldModel.BuriedType.DRONE: Color("#8671c9"),
	MinefieldModel.BuriedType.SUPPLY: Color("#5ea66d"),
	MinefieldModel.BuriedType.ROCKET: Color("#d8553d"),
	MinefieldModel.BuriedType.BOMB: Color("#34333a"),
	MinefieldModel.BuriedType.DRILL: Color("#4b83a6"),
	MinefieldModel.BuriedType.BARREL: Color("#b84a35"),
}
const ITEM_TEXTURES := {
	MinefieldModel.BuriedType.DETECTOR: preload("res://assets/art/items/detector.png"),
	MinefieldModel.BuriedType.DRONE: preload("res://assets/art/items/drone.png"),
	MinefieldModel.BuriedType.SUPPLY: preload("res://assets/art/items/supply.png"),
	MinefieldModel.BuriedType.ROCKET: preload("res://assets/art/items/rocket.png"),
	MinefieldModel.BuriedType.BOMB: preload("res://assets/art/items/bomb.png"),
	MinefieldModel.BuriedType.DRILL: preload("res://assets/art/items/drill.png"),
	MinefieldModel.BuriedType.BARREL: preload("res://assets/art/items/barrel.png"),
}
const NUMBER_COLORS := [Color.WHITE, Color("#3f84d8"), Color("#42a66a"), Color("#d15b4d"), Color("#8c62c7"), Color("#d69c3c"), Color("#d34f85"), Color("#3ba8a1"), Color("#252525")]

func setup(cell_coord: Vector2i) -> void:
	coord = cell_coord
	name = "Cell_%02d_%02d" % [coord.x, coord.y]
	input_ray_pickable = true
	var box := BoxMesh.new()
	box.size = Vector3(0.94, 0.34, 0.94)
	_mesh.mesh = box
	_material.albedo_color = COVERED
	_material.roughness = 0.9
	_mesh.material_override = _material
	add_child(_mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	add_child(shape)
	_label.position = Vector3(0, 0.24, 0)
	_label.rotation_degrees = Vector3(-90, 0, 0)
	_label.font_size = 76
	_label.modulate = Color("#fff4d6")
	_label.outline_size = 8
	_label.outline_modulate = Color("#211d1a")
	_label.no_depth_test = true
	add_child(_label)
	_item_sprite.position = Vector3(0, 0.52, 0)
	_item_sprite.pixel_size = 0.0038
	_item_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_item_sprite.shaded = false
	_item_sprite.no_depth_test = true
	_item_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_item_sprite.visible = false
	add_child(_item_sprite)
	mouse_entered.connect(func():
		if _can_hover: _material.albedo_color = HOVERED
	)
	mouse_exited.connect(func():
		if _can_hover: _material.albedo_color = COVERED
	)
	input_event.connect(_on_input_event)

func update_from(cell: Dictionary, game_over: bool) -> void:
	_can_hover = not cell.revealed and not game_over
	_label.text = ""
	_item_sprite.visible = false
	_mesh.position.y = 0.0
	if not cell.revealed:
		_material.albedo_color = COVERED
		return
	_mesh.position.y = -0.13
	var buried_type: MinefieldModel.BuriedType = cell.buried_type
	_material.albedo_color = COLORS.get(buried_type, REVEALED)
	if buried_type == MinefieldModel.BuriedType.NONE:
		var nearby: int = cell.get("adjacent_buried", 0)
		if nearby > 0:
			_label.text = str(nearby)
			_label.modulate = NUMBER_COLORS[mini(nearby, NUMBER_COLORS.size() - 1)]
	else:
		_item_sprite.texture = ITEM_TEXTURES[buried_type]
		_item_sprite.visible = true

func play_flip(delay := 0.0, duration := 0.1) -> void:
	var tween := create_tween()
	if delay > 0.0: tween.tween_interval(delay)
	tween.tween_property(self, "scale:y", 0.15, duration * 0.4)
	tween.tween_property(self, "scale:y", 1.0, duration * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished

func _on_input_event(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		cell_input.emit(coord)
