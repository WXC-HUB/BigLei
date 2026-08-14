extends SceneTree

var failures := 0

func _init() -> void:
	_test_distribution_has_four_types()
	_test_left_click_mine_hurts_player()
	_test_right_click_mine_hurts_boss()
	_test_safe_flag_does_not_hurt_boss()
	_test_moving_mine_updates_numbers()
	_test_flags_and_chords_do_not_move_mines()
	_test_revealed_tools_auto_activate()
	_test_consumed_reveal_sequence_does_not_replay()
	_test_chord_counts_revealed_mines()
	_test_unique_chord_auto_flags()
	_test_event_bus_order()
	if failures == 0:
		print("PASS: 2D minesweeper rules 11/11")
	else:
		push_error("FAIL: %d assertions" % failures)
	quit(failures)

func _test_distribution_has_four_types() -> void:
	var model := _new_model(101)
	_assert(MinefieldModel.ITEM_COUNTS.size() == 4, "exactly four buried types")
	for buried_type in MinefieldModel.ITEM_COUNTS:
		_assert(_count_type(model, buried_type) == MinefieldModel.ITEM_COUNTS[buried_type], "configured item count")

func _test_left_click_mine_hurts_player() -> void:
	var model := _empty_model(102)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(4, 4))
	_assert(model.player_hp == MinefieldModel.PLAYER_MAX_HP - 1, "left-clicking a mine hurts player")
	_assert(model.boss_hp == MinefieldModel.BOSS_MAX_HP, "left-clicking a mine does not hurt boss")

func _test_right_click_mine_hurts_boss() -> void:
	var model := _empty_model(103)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model.flag_cell(Vector2i(4, 4))
	_assert(model.boss_hp == MinefieldModel.BOSS_MAX_HP - MinefieldModel.ITEM_DAMAGE[MinefieldModel.BuriedType.MINE], "flagging a mine hurts boss")
	_assert(model.player_hp == MinefieldModel.PLAYER_MAX_HP, "flagging a mine does not hurt player")

func _test_safe_flag_does_not_hurt_boss() -> void:
	var model := _empty_model(104)
	model.flag_cell(Vector2i(4, 4))
	_assert(model.boss_hp == MinefieldModel.BOSS_MAX_HP, "safe flag does not hurt boss")

func _test_moving_mine_updates_numbers() -> void:
	var model := _empty_model(106)
	model.cell_at(Vector2i(0, 0)).buried_type = MinefieldModel.BuriedType.MOVING_MINE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(1, 1))
	_assert(model.cell_at(Vector2i(0, 0)).buried_type == MinefieldModel.BuriedType.NONE and _count_type(model, MinefieldModel.BuriedType.MOVING_MINE) == 1, "left reveal moves a moving mine")

func _test_flags_and_chords_do_not_move_mines() -> void:
	var model := _empty_model(107)
	var moving_coord := Vector2i(0, 0)
	model.cell_at(moving_coord).buried_type = MinefieldModel.BuriedType.MOVING_MINE
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.flag_cell(Vector2i(8, 8))
	_assert(model.cell_at(moving_coord).buried_type == MinefieldModel.BuriedType.MOVING_MINE, "right flag does not move mines")
	model.cell_at(Vector2i(4, 4)).revealed = true
	model.inspect_cell(Vector2i(4, 4))
	_assert(model.cell_at(moving_coord).buried_type == MinefieldModel.BuriedType.MOVING_MINE, "chord inference does not move mines")

func _test_revealed_tools_auto_activate() -> void:
	var model := _empty_model(108)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.DETECTOR
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(4, 4))
	_assert(model.cell_at(Vector2i(5, 4)).revealed, "detector automatically resolves its 3x3 area")

func _test_consumed_reveal_sequence_does_not_replay() -> void:
	var model := _empty_model(109)
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	var counter := {"value": 0}
	model.reveal_sequence_requested.connect(func(_coords): counter.value += 1)
	model.reveal_cell(Vector2i(4, 4))
	model.inspect_cell(Vector2i(4, 4))
	_assert(counter.value == 1, "number refresh does not replay old reveal animation")

func _test_chord_counts_revealed_mines() -> void:
	var model := _empty_model(110)
	var center := Vector2i(4, 4)
	var revealed_mine := Vector2i(3, 4)
	var hidden_mine := Vector2i(5, 4)
	var hidden_safe := Vector2i(5, 5)
	model.cell_at(revealed_mine).buried_type = MinefieldModel.BuriedType.MINE
	model.cell_at(revealed_mine).revealed = true
	model.cell_at(hidden_mine).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.cell_at(center).revealed = true
	for neighbor in model._neighbors(center):
		if neighbor != hidden_mine and neighbor != hidden_safe and neighbor != revealed_mine:
			model.cell_at(neighbor).revealed = true
	var candidates := model.inspect_cell(center)
	_assert(candidates.size() == 2 and not model.cell_at(hidden_mine).flagged and not model.cell_at(hidden_safe).flagged, "revealed mine is subtracted before evaluating a non-unique chord")

func _test_unique_chord_auto_flags() -> void:
	var model := _empty_model(112)
	model.cell_at(Vector2i(4, 4)).revealed = true
	model.cell_at(Vector2i(4, 4)).adjacent_buried = 1
	for neighbor in model._neighbors(Vector2i(4, 4)):
		model.cell_at(neighbor).revealed = true
	model.cell_at(Vector2i(5, 4)).revealed = false
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	var candidates := model.inspect_cell(Vector2i(4, 4))
	_assert(candidates.size() == 1 and model.cell_at(Vector2i(5, 4)).flagged, "unique chord auto-flags the only candidate")

func _test_event_bus_order() -> void:
	var bus := MinefieldEventBus.new()
	root.add_child(bus)
	var order: Array[String] = []
	bus.event_started.connect(func(event): order.append("start_" + str(event.kind)))
	bus.enqueue(&"one", {}, func(): order.append("resolve_one"))
	_assert(order == ["resolve_one", "start_one"], "event bus remains usable")
	bus.free()

func _new_model(seed_value: int) -> MinefieldModel:
	return MinefieldModel.new(9, 9, seed_value)

func _empty_model(seed_value: int) -> MinefieldModel:
	var model := _new_model(seed_value)
	for cell in model.cells:
		cell.buried_type = MinefieldModel.BuriedType.NONE
		cell.revealed = false
		cell.flagged = false
	model._calculate_adjacent_buried_counts()
	return model

func _count_type(model: MinefieldModel, buried_type: MinefieldModel.BuriedType) -> int:
	return model.cells.filter(func(cell): return cell.buried_type == buried_type).size()

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
