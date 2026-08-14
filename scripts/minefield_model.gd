class_name MinefieldModel
extends RefCounted

signal changed
signal game_finished(won: bool)

enum GameState { READY, PLAYING, WON, LOST }
enum BuriedType { NONE, DETECTOR, DRONE, SUPPLY, ROCKET, BOMB, DRILL, BARREL }

const STARTING_DIGS := 8
const BOSS_MAX_HP := 5000
const ITEM_COUNTS := {
	BuriedType.DETECTOR: 2,
	BuriedType.DRONE: 2,
	BuriedType.SUPPLY: 1,
	BuriedType.ROCKET: 2,
	BuriedType.BOMB: 2,
	BuriedType.DRILL: 1,
	BuriedType.BARREL: 1,
}
const ITEM_DAMAGE := {
	BuriedType.ROCKET: 600,
	BuriedType.BOMB: 450,
	BuriedType.DRILL: 800,
	BuriedType.BARREL: 1000,
}

var width: int
var height: int
var state := GameState.READY
var cells: Array[Dictionary] = []
var digs_remaining := STARTING_DIGS
var boss_hp := BOSS_MAX_HP
var found_items := {}
var last_event := ""
var event_bus: MinefieldEventBus
var _scheduled := {}
var _rng := RandomNumberGenerator.new()

func _init(board_width := 9, board_height := 9, seed_value := 0) -> void:
	width = board_width
	height = board_height
	_set_seed(seed_value)
	_reset_round()

func set_event_bus(bus: MinefieldEventBus) -> void:
	if event_bus and event_bus.queue_drained.is_connected(_on_event_queue_drained):
		event_bus.queue_drained.disconnect(_on_event_queue_drained)
	event_bus = bus
	if event_bus:
		event_bus.queue_drained.connect(_on_event_queue_drained)

func reset(seed_value := 0) -> void:
	if event_bus:
		event_bus.reset()
	_set_seed(seed_value)
	_reset_round()
	changed.emit()

func _reset_round() -> void:
	state = GameState.READY
	digs_remaining = STARTING_DIGS
	boss_hp = BOSS_MAX_HP
	last_event = ""
	_scheduled.clear()
	found_items.clear()
	for buried_type in ITEM_COUNTS:
		found_items[buried_type] = 0
	cells.clear()
	for index in width * height:
		cells.append({"buried_type": BuriedType.NONE, "revealed": false, "adjacent_buried": 0})
	_place_items()
	_calculate_adjacent_buried_counts()

func _set_seed(seed_value: int) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value

func is_valid(coord: Vector2i) -> bool:
	return coord.x >= 0 and coord.y >= 0 and coord.x < width and coord.y < height

func cell_at(coord: Vector2i) -> Dictionary:
	return cells[_index(coord)]

func found_count(buried_type: BuriedType) -> int:
	return found_items.get(buried_type, 0)

func reveal_cell(coord: Vector2i) -> bool:
	if event_bus == null or event_bus.is_busy() or not is_valid(coord):
		return false
	if state == GameState.WON or state == GameState.LOST or cell_at(coord).revealed:
		return false
	state = GameState.PLAYING
	last_event = "挥下铁铲！"
	_queue_player_dig(coord)
	changed.emit()
	return true

func _queue_player_dig(start: Vector2i) -> void:
	if cell_at(start).buried_type != BuriedType.NONE:
		_queue_dig_area(start, 0, &"dig_batch")
		return
	var coords: Array[Vector2i] = []
	var pending: Array[Vector2i] = [start]
	var visited := {}
	while not pending.is_empty():
		var coord: Vector2i = pending.pop_front()
		if visited.has(coord) or not is_valid(coord):
			continue
		visited[coord] = true
		var cell := cell_at(coord)
		if cell.revealed or cell.buried_type != BuriedType.NONE:
			continue
		_scheduled[coord] = true
		coords.append(coord)
		if cell.adjacent_buried == 0:
			for offset_y in range(-1, 2):
				for offset_x in range(-1, 2):
					if offset_x != 0 or offset_y != 0:
						pending.append(coord + Vector2i(offset_x, offset_y))
	if not coords.is_empty():
		event_bus.enqueue(&"dig_batch", {"origin": start, "coords": coords}, _resolve_dig_batch.bind(coords))

func _queue_dig_area(center: Vector2i, radius: int, kind: StringName) -> void:
	var coords: Array[Vector2i] = []
	for offset_y in range(-radius, radius + 1):
		for offset_x in range(-radius, radius + 1):
			var coord := center + Vector2i(offset_x, offset_y)
			if is_valid(coord) and not cell_at(coord).revealed and not _scheduled.has(coord):
				_scheduled[coord] = true
				coords.append(coord)
	if coords.is_empty():
		return
	event_bus.enqueue(kind, {"origin": center, "coords": coords}, _resolve_dig_batch.bind(coords))

func _resolve_dig_batch(coords: Array[Vector2i]) -> void:
	var items: Array[Vector2i] = []
	for coord in coords:
		_scheduled.erase(coord)
		var cell := cell_at(coord)
		if cell.revealed:
			continue
		if cell.buried_type == BuriedType.NONE:
			cell.revealed = true
		else:
			items.append(coord)
	for coord in items:
		_queue_item_reveal(coord)
	changed.emit()

func _queue_item_reveal(coord: Vector2i) -> void:
	if _scheduled.has(coord) or cell_at(coord).revealed:
		return
	_scheduled[coord] = true
	event_bus.enqueue(&"item_reveal", {"coord": coord}, _resolve_item_reveal.bind(coord))

func _resolve_item_reveal(coord: Vector2i) -> void:
	_scheduled.erase(coord)
	var cell := cell_at(coord)
	if cell.revealed:
		return
	cell.revealed = true
	var buried_type: BuriedType = cell.buried_type
	found_items[buried_type] = found_count(buried_type) + 1
	match buried_type:
		BuriedType.DETECTOR:
			event_bus.enqueue(&"detector", {"coord": coord}, _resolve_detector.bind(coord))
		BuriedType.DRONE:
			_queue_drone(coord)
		BuriedType.SUPPLY:
			event_bus.enqueue(&"supply", {"coord": coord}, _resolve_supply)
		BuriedType.ROCKET, BuriedType.BOMB, BuriedType.DRILL, BuriedType.BARREL:
			var kind := _attack_kind(buried_type)
			event_bus.enqueue(kind, {"coord": coord, "damage": ITEM_DAMAGE[buried_type]}, _resolve_attack.bind(buried_type))
	changed.emit()

func _resolve_detector(coord: Vector2i) -> void:
	last_event = "探测器：扩大搜索区域"
	_queue_dig_area(coord, 1, &"detector_batch")
	changed.emit()

func _queue_drone(origin: Vector2i) -> void:
	var candidates: Array[Vector2i] = []
	for y in height:
		for x in width:
			var coord := Vector2i(x, y)
			if not cell_at(coord).revealed and not _scheduled.has(coord):
				candidates.append(coord)
	if candidates.is_empty():
		return
	var target := candidates[_rng.randi_range(0, candidates.size() - 1)]
	event_bus.enqueue(&"drone", {"coord": origin, "target": target}, _resolve_drone.bind(target))

func _resolve_drone(target: Vector2i) -> void:
	last_event = "无人机：发现远处目标"
	_queue_dig_area(target, 0, &"drone_dig")
	changed.emit()

func _resolve_supply() -> void:
	last_event = "补给已收集：挖掘不限次数"
	changed.emit()

func _resolve_attack(buried_type: BuriedType) -> void:
	var damage: int = ITEM_DAMAGE[buried_type]
	boss_hp = maxi(0, boss_hp - damage)
	last_event = "%s 命中！Boss -%d" % [_item_name(buried_type), damage]
	changed.emit()

func _on_event_queue_drained() -> void:
	if boss_hp <= 0:
		state = GameState.WON
		game_finished.emit(true)
	changed.emit()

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

func _calculate_adjacent_buried_counts() -> void:
	for y in height:
		for x in width:
			var coord := Vector2i(x, y)
			var count := 0
			for offset_y in range(-1, 2):
				for offset_x in range(-1, 2):
					if offset_x == 0 and offset_y == 0:
						continue
					var neighbor := coord + Vector2i(offset_x, offset_y)
					if is_valid(neighbor) and cell_at(neighbor).buried_type != BuriedType.NONE:
						count += 1
			cell_at(coord).adjacent_buried = count

func _shuffle(values: Array[Vector2i]) -> void:
	for i in range(values.size() - 1, 0, -1):
		var swap_index := _rng.randi_range(0, i)
		var temporary := values[i]
		values[i] = values[swap_index]
		values[swap_index] = temporary

func _attack_kind(buried_type: BuriedType) -> StringName:
	match buried_type:
		BuriedType.ROCKET: return &"rocket"
		BuriedType.BOMB: return &"bomb"
		BuriedType.DRILL: return &"drill"
		_: return &"barrel"

func _item_name(buried_type: BuriedType) -> String:
	match buried_type:
		BuriedType.ROCKET: return "火箭"
		BuriedType.BOMB: return "炸弹"
		BuriedType.DRILL: return "钻头"
		BuriedType.BARREL: return "炸药桶"
		BuriedType.DETECTOR: return "探测器"
		BuriedType.DRONE: return "无人机"
		BuriedType.SUPPLY: return "补给"
		_: return "道具"

func _index(coord: Vector2i) -> int:
	return coord.y * width + coord.x
