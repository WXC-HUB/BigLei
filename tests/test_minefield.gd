extends SceneTree

var failures := 0

func _init() -> void:
	_test_distribution_has_five_types()
	_test_left_click_mine_hurts_player()
	_test_right_click_mine_hurts_boss()
	_test_safe_flag_does_not_hurt_boss()
	_test_disguised_mine_corrupts_numbers()
	_test_moving_mine_updates_numbers()
	_test_revealed_tools_auto_activate()
	_test_consumed_reveal_sequence_does_not_replay()
	_test_unknown_cell_cannot_chord()
	_test_unique_chord_auto_flags()
	_test_event_bus_order()
	if failures == 0:
		print("PASS: 2D minesweeper rules 11/11")
	else:
		push_error("FAIL: %d assertions" % failures)
	quit(failures)

func _test_distribution_has_five_types() -> void:
	var model := _new_model(101)
	_assert(MinefieldModel.ITEM_COUNTS.size() == 5, "exactly five buried types")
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

func _test_disguised_mine_corrupts_numbers() -> void:
	var model := _empty_model(105)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.DISGUISED_MINE
	model._calculate_adjacent_buried_counts()
	var neighbor := model.cell_at(Vector2i(4, 5))
	_assert(neighbor.corrupted and neighbor.display_adjacent != neighbor.adjacent_buried, "disguised mine corrupts nearby number")

func _test_moving_mine_updates_numbers() -> void:
	var model := _empty_model(106)
	model.cell_at(Vector2i(0, 0)).buried_type = MinefieldModel.BuriedType.MOVING_MINE
	model._calculate_adjacent_buried_counts()
	var before: int = model.cell_at(Vector2i(1, 1)).adjacent_buried
	model.flag_cell(Vector2i(8, 8))
	var after: int = model.cell_at(Vector2i(1, 1)).adjacent_buried
	_assert(before != after, "moving mine refreshes opened-number data")

func _test_revealed_tools_auto_activate() -> void:
	var model := _empty_model(107)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.DETECTOR
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(4, 4))
	_assert(model.cell_at(Vector2i(5, 4)).revealed, "detector automatically resolves its 3x3 area")

func _test_consumed_reveal_sequence_does_not_replay() -> void:
	var model := _empty_model(108)
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	var counter := {"value": 0}
	model.reveal_sequence_requested.connect(func(_coords): counter.value += 1)
	model.reveal_cell(Vector2i(4, 4))
	model.inspect_cell(Vector2i(4, 4))
	_assert(counter.value == 1, "number refresh does not replay old reveal animation")

func _test_unknown_cell_cannot_chord() -> void:
	var model := _empty_model(109)
	model.cell_at(Vector2i(4, 4)).revealed = true
	model.cell_at(Vector2i(4, 4)).adjacent_buried = 1
	model.cell_at(Vector2i(4, 4)).display_adjacent = 2
	model.cell_at(Vector2i(4, 4)).corrupted = true
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	var candidates := model.inspect_cell(Vector2i(4, 4))
	_assert(candidates.is_empty() and not model.cell_at(Vector2i(5, 4)).flagged, "unknown cells cannot run chord inference")

func _test_unique_chord_auto_flags() -> void:
	var model := _empty_model(110)
	model.cell_at(Vector2i(4, 4)).revealed = true
	model.cell_at(Vector2i(4, 4)).adjacent_buried = 1
	model.cell_at(Vector2i(4, 4)).display_adjacent = 1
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
