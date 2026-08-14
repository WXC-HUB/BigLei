class_name MinefieldModel
extends RefCounted

signal changed
signal game_finished(won: bool)
signal effect_triggered(kind: StringName, origin: Vector2i, target: Vector2i)
signal reveal_sequence_requested(coords: Array[Vector2i])

enum GameState { READY, PLAYING, WON, LOST }
enum BuriedType { NONE, MINE, DISGUISED_MINE, MOVING_MINE, DETECTOR, DRONE }

const BOSS_MAX_HP := 5000
const PLAYER_MAX_HP := 3
const ITEM_COUNTS := {
	BuriedType.MINE: 6,
	BuriedType.DISGUISED_MINE: 2,
	BuriedType.MOVING_MINE: 2,
	BuriedType.DETECTOR: 2,
	BuriedType.DRONE: 2,
}
const ITEM_DAMAGE := {
	BuriedType.MINE: 700,
	BuriedType.DISGUISED_MINE: 700,
	BuriedType.MOVING_MINE: 700,
}

var width: int
var height: int
var state := GameState.READY
var cells: Array[Dictionary] = []
var boss_hp := BOSS_MAX_HP
var player_hp := PLAYER_MAX_HP
var found_items := {}
var last_event := ""
var event_bus: MinefieldEventBus
var _rng := RandomNumberGenerator.new()
var _revealed_this_turn: Array[Vector2i] = []

func _init(board_width := 9, board_height := 9, seed_value := 0) -> void:
	width = board_width
	height = board_height
	_set_seed(seed_value)
	_reset_round()

func set_event_bus(bus: MinefieldEventBus) -> void:
	event_bus = bus

func reset(seed_value := 0) -> void:
	_set_seed(seed_value)
	_reset_round()
	changed.emit()

func _reset_round() -> void:
	state = GameState.READY
	boss_hp = BOSS_MAX_HP
	player_hp = PLAYER_MAX_HP
	last_event = ""
	_revealed_this_turn.clear()
	found_items.clear()
	for buried_type in ITEM_COUNTS:
		found_items[buried_type] = 0
	cells.clear()
	for index in width * height:
		cells.append({"buried_type": BuriedType.NONE, "revealed": false, "flagged": false, "detonated": false, "adjacent_buried": 0, "display_adjacent": 0, "corrupted": false})
	_place_items()
	_calculate_adjacent_buried_counts()

func is_valid(coord: Vector2i) -> bool:
	return coord.x >= 0 and coord.y >= 0 and coord.x < width and coord.y < height

func cell_at(coord: Vector2i) -> Dictionary:
	return cells[_index(coord)]

func found_count(buried_type: BuriedType) -> int:
	return found_items.get(buried_type, 0)

func reveal_cell(coord: Vector2i) -> bool:
	if not _can_act(coord) or cell_at(coord).flagged:
		return false
	state = GameState.PLAYING
	_revealed_this_turn.clear()
	var cell := cell_at(coord)
	if _is_mine(cell.buried_type):
		_reveal_mine(coord)
	else:
		_reveal_safe_area(coord)
	_finish_turn()
	return true

func flag_cell(coord: Vector2i, advance_turn := true) -> bool:
	if not _can_act(coord):
		return false
	state = GameState.PLAYING
	var cell := cell_at(coord)
	cell.flagged = not cell.flagged
	if cell.flagged and _is_mine(cell.buried_type) and not cell.detonated:
		cell.detonated = true
		found_items[cell.buried_type] = found_count(cell.buried_type) + 1
		boss_hp = maxi(0, boss_hp - ITEM_DAMAGE[cell.buried_type])
		last_event = "%s已标记，Boss -%d" % [_item_name(cell.buried_type), ITEM_DAMAGE[cell.buried_type]]
		effect_triggered.emit(&"boss_hit", coord, coord)
	elif cell.flagged:
		last_event = "已标记疑似雷区"
	else:
		last_event = "已取消标记"
	if advance_turn:
		_finish_turn()
	else:
		changed.emit()
	return true

func inspect_cell(coord: Vector2i) -> Array[Vector2i]:
	if not is_valid(coord) or not cell_at(coord).revealed:
		return []
	var cell := cell_at(coord)
	if cell.buried_type != BuriedType.NONE or cell.adjacent_buried <= 0 or cell.corrupted:
		return []
	var candidates: Array[Vector2i] = []
	var marked := 0
	for neighbor in _neighbors(coord):
		var nearby := cell_at(neighbor)
		if nearby.flagged:
			marked += 1
		elif not nearby.revealed:
			candidates.append(neighbor)
	var needed: int = cell.display_adjacent - marked
	if needed > 0 and needed == candidates.size():
		for candidate in candidates:
			flag_cell(candidate, false)
		last_event = "唯一解：已自动标记%d格" % candidates.size()
	_finish_turn()
	return candidates

func _reveal_safe_area(start: Vector2i) -> void:
	var pending: Array[Vector2i] = [start]
	var visited := {}
	while not pending.is_empty():
		var coord: Vector2i = pending.pop_front()
		if visited.has(coord) or not is_valid(coord):
			continue
		visited[coord] = true
		var cell := cell_at(coord)
		if cell.revealed or cell.flagged or _is_mine(cell.buried_type):
			continue
		cell.revealed = true
		_record_reveal(coord)
		if cell.buried_type == BuriedType.DETECTOR:
			found_items[BuriedType.DETECTOR] = found_count(BuriedType.DETECTOR) + 1
			last_event = "探测器：翻开周围3×3"
			effect_triggered.emit(&"detector", coord, coord)
			for nearby in _area(coord, 1):
				_reveal_any(nearby)
		elif cell.buried_type == BuriedType.DRONE:
			found_items[BuriedType.DRONE] = found_count(BuriedType.DRONE) + 1
			last_event = "无人机：翻开随机格"
			var target := _random_covered_cell()
			if target != Vector2i(-1, -1):
				effect_triggered.emit(&"drone", coord, target)
				_reveal_any(target)
		if cell.adjacent_buried == 0:
			for neighbor in _neighbors(coord):
				pending.append(neighbor)

func _reveal_any(coord: Vector2i) -> void:
	if not is_valid(coord):
		return
	var cell := cell_at(coord)
	if cell.revealed or cell.flagged:
		return
	if _is_mine(cell.buried_type):
		cell.revealed = true
		_record_reveal(coord)
		last_event = "探测器发现了%s" % _item_name(cell.buried_type)
	else:
		_reveal_safe_area(coord)

func _reveal_mine(coord: Vector2i) -> void:
	var cell := cell_at(coord)
	cell.revealed = true
	_record_reveal(coord)
	cell.detonated = true
	player_hp = maxi(0, player_hp - 1)
	last_event = "%s爆炸！玩家 -1 HP" % _item_name(cell.buried_type)
	effect_triggered.emit(&"player_hit", coord, coord)

func _finish_turn() -> void:
	_move_one_mine()
	_calculate_adjacent_buried_counts()
	if boss_hp <= 0:
		state = GameState.WON
		game_finished.emit(true)
	elif player_hp <= 0:
		state = GameState.LOST
		game_finished.emit(false)
	if not _revealed_this_turn.is_empty():
		reveal_sequence_requested.emit(_revealed_this_turn.duplicate())
		_revealed_this_turn.clear()
	changed.emit()

func _record_reveal(coord: Vector2i) -> void:
	if not _revealed_this_turn.has(coord):
		_revealed_this_turn.append(coord)

func _move_one_mine() -> void:
	var sources: Array[Vector2i] = []
	var targets: Array[Vector2i] = []
	for y in height:
		for x in width:
			var coord := Vector2i(x, y)
			var cell := cell_at(coord)
			if cell.buried_type == BuriedType.MOVING_MINE and not cell.revealed and not cell.flagged:
				sources.append(coord)
			elif cell.buried_type == BuriedType.NONE and not cell.revealed and not cell.flagged:
				targets.append(coord)
	if sources.is_empty() or targets.is_empty():
		return
	var source := sources[_rng.randi_range(0, sources.size() - 1)]
	var target := targets[_rng.randi_range(0, targets.size() - 1)]
	cell_at(target).buried_type = BuriedType.MOVING_MINE
	cell_at(source).buried_type = BuriedType.NONE

func _calculate_adjacent_buried_counts() -> void:
	for y in height:
		for x in width:
			var coord := Vector2i(x, y)
			var mines := 0
			var disguise_nearby := false
			for neighbor in _neighbors(coord):
				var buried_type: BuriedType = cell_at(neighbor).buried_type
				if _is_mine(buried_type):
					mines += 1
				if buried_type == BuriedType.DISGUISED_MINE:
					disguise_nearby = true
			var cell := cell_at(coord)
			cell.adjacent_buried = mines
			cell.corrupted = disguise_nearby
			cell.display_adjacent = mines + (1 if disguise_nearby and mines < 8 else -1 if disguise_nearby else 0)

func _place_items() -> void:
	var candidates: Array[Vector2i] = []
	for y in height:
		for x in width:
			candidates.append(Vector2i(x, y))
	_shuffle(candidates)
	var cursor := 0
	for buried_type in ITEM_COUNTS:
		for count_index in ITEM_COUNTS[buried_type]:
			cell_at(candidates[cursor]).buried_type = buried_type
			cursor += 1

func _can_act(coord: Vector2i) -> bool:
	return is_valid(coord) and state != GameState.WON and state != GameState.LOST and not cell_at(coord).revealed

func _is_mine(buried_type: BuriedType) -> bool:
	return buried_type == BuriedType.MINE or buried_type == BuriedType.DISGUISED_MINE or buried_type == BuriedType.MOVING_MINE

func _neighbors(coord: Vector2i) -> Array[Vector2i]:
	return _area(coord, 1, true)

func _area(center: Vector2i, radius: int, exclude_center := false) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for offset_y in range(-radius, radius + 1):
		for offset_x in range(-radius, radius + 1):
			if exclude_center and offset_x == 0 and offset_y == 0:
				continue
			var coord := center + Vector2i(offset_x, offset_y)
			if is_valid(coord):
				result.append(coord)
	return result

func _random_covered_cell() -> Vector2i:
	var candidates: Array[Vector2i] = []
	for y in height:
		for x in width:
			var coord := Vector2i(x, y)
			var cell := cell_at(coord)
			if not cell.revealed and not cell.flagged:
				candidates.append(coord)
	return Vector2i(-1, -1) if candidates.is_empty() else candidates[_rng.randi_range(0, candidates.size() - 1)]

func _set_seed(seed_value: int) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value

func _shuffle(values: Array[Vector2i]) -> void:
	for i in range(values.size() - 1, 0, -1):
		var swap_index := _rng.randi_range(0, i)
		var temporary := values[i]
		values[i] = values[swap_index]
		values[swap_index] = temporary

func _item_name(buried_type: BuriedType) -> String:
	match buried_type:
		BuriedType.MINE: return "普通雷"
		BuriedType.DISGUISED_MINE: return "伪装雷"
		BuriedType.MOVING_MINE: return "移动雷"
		_: return "雷"

func _index(coord: Vector2i) -> int:
	return coord.y * width + coord.x
