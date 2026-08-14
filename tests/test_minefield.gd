extends SceneTree

var failures := 0

func _init() -> void:
	_test_distribution_has_three_item_types()
	_test_numbered_click_reveals_one_cell()
	_test_zero_region_floods_without_items()
	_test_zero_flood_reveals_auxiliary_items()
	_test_number_counts_nearby_mines()
	_test_neighboring_item_stays_covered()
	_test_detector_can_reveal_and_trigger_item()
	_test_drone_reveals_remote_cell()
	_test_auxiliary_items_chain_reveal()
	_test_mine_damage()
	_test_boss_defeat()
	_test_event_bus_order()
	if failures == 0:
		print("PASS: Boss finder rules 12/12")
	else:
		push_error("FAIL: %d assertions" % failures)
	quit(failures)

func _test_distribution_has_three_item_types() -> void:
	var model := _new_model(101)
	_assert(MinefieldModel.ITEM_COUNTS.size() == 3, "exactly three buried item types")
	for buried_type in MinefieldModel.ITEM_COUNTS:
		_assert(_count_type(model, buried_type) == MinefieldModel.ITEM_COUNTS[buried_type], "configured item count")
	_assert(_count_type(model, MinefieldModel.BuriedType.MINE) > 0, "ordinary mines are placed")

func _test_numbered_click_reveals_one_cell() -> void:
	var model := _new_model(102)
	_clear_items(model)
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(4, 4))
	_assert(_revealed_count(model) == 1, "numbered click reveals exactly one cell")
	_assert(model.digs_remaining == MinefieldModel.STARTING_DIGS, "digging is unlimited")

func _test_zero_region_floods_without_items() -> void:
	var model := _new_model(122)
	_clear_items(model)
	model.cell_at(Vector2i(0, 0)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(8, 8))
	_assert(_revealed_count(model) > 1, "zero region reveals a connected area")
	_assert(not model.cell_at(Vector2i(0, 0)).revealed, "flood reveal never opens normal mines")

func _test_zero_flood_reveals_auxiliary_items() -> void:
	var model := _new_model(123)
	_clear_items(model)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.DETECTOR
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.DRONE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(8, 8))
	_assert(model.cell_at(Vector2i(4, 4)).revealed, "zero flood reveals detectors")
	_assert(model.cell_at(Vector2i(5, 4)).revealed, "zero flood reveals drones")

func _test_number_counts_nearby_mines() -> void:
	var model := _new_model(103)
	_clear_items(model)
	model.cell_at(Vector2i(3, 3)).buried_type = MinefieldModel.BuriedType.MINE
	model.cell_at(Vector2i(4, 3)).buried_type = MinefieldModel.BuriedType.DETECTOR
	model.cell_at(Vector2i(5, 5)).buried_type = MinefieldModel.BuriedType.DRONE
	model._calculate_adjacent_buried_counts()
	_assert(model.cell_at(Vector2i(4, 4)).adjacent_buried == 1, "number counts only nearby mines")

func _test_neighboring_item_stays_covered() -> void:
	var model := _new_model(104)
	_clear_items(model)
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(4, 4))
	_assert(not model.cell_at(Vector2i(5, 4)).revealed, "nearby buried item is not automatically revealed")

func _test_detector_can_reveal_and_trigger_item() -> void:
	var model := _new_model(105)
	_clear_items(model)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.DETECTOR
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model._calculate_adjacent_buried_counts()
	model.reveal_cell(Vector2i(4, 4))
	_assert(model.cell_at(Vector2i(5, 4)).revealed, "detector reveals neighboring buried item")
	_assert(model.boss_hp == MinefieldModel.BOSS_MAX_HP - MinefieldModel.ITEM_DAMAGE[MinefieldModel.BuriedType.MINE], "detector-revealed mine damages the boss")

func _test_drone_reveals_remote_cell() -> void:
	var model := _new_model(106)
	_clear_items(model)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.DRONE
	model.reveal_cell(Vector2i(4, 4))
	_assert(_revealed_count(model) == 2, "drone adds one remote reveal")

func _test_auxiliary_items_chain_reveal() -> void:
	var model := _new_model(107)
	_clear_items(model)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.DETECTOR
	model.cell_at(Vector2i(5, 4)).buried_type = MinefieldModel.BuriedType.DRONE
	model.cell_at(Vector2i(3, 3)).buried_type = MinefieldModel.BuriedType.MINE
	model.reveal_cell(Vector2i(4, 4))
	_assert(model.cell_at(Vector2i(5, 4)).revealed, "detector chains into nearby drone")
	_assert(model.cell_at(Vector2i(3, 3)).revealed, "detector opens every cell in its 3x3 area, including mines")

func _test_mine_damage() -> void:
	var model := _new_model(108)
	_clear_items(model)
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model.reveal_cell(Vector2i(4, 4))
	_assert(model.boss_hp == MinefieldModel.BOSS_MAX_HP - MinefieldModel.ITEM_DAMAGE[MinefieldModel.BuriedType.MINE], "ordinary mine damages the boss")

func _test_boss_defeat() -> void:
	var model := _new_model(120)
	_clear_items(model)
	model.boss_hp = MinefieldModel.ITEM_DAMAGE[MinefieldModel.BuriedType.MINE]
	model.cell_at(Vector2i(4, 4)).buried_type = MinefieldModel.BuriedType.MINE
	model.reveal_cell(Vector2i(4, 4))
	_assert(model.state == MinefieldModel.GameState.WON and model.boss_hp == 0, "zero boss hp wins")

func _test_event_bus_order() -> void:
	var bus := MinefieldEventBus.new()
	root.add_child(bus)
	var order: Array[String] = []
	bus.event_started.connect(func(event): order.append("start_" + str(event.kind)))
	bus.event_completed.connect(func(event): order.append("done_" + str(event.kind)))
	bus.enqueue(&"one", {}, func(): order.append("resolve_one"))
	bus.enqueue(&"two", {}, func(): order.append("resolve_two"))
	_assert(order == ["resolve_one", "start_one"], "event waits for animation completion")
	bus.complete_current()
	bus.complete_current()
	_assert(order == ["resolve_one", "start_one", "done_one", "resolve_two", "start_two", "done_two"], "events resolve in order")
	bus.free()

func _new_model(seed_value: int) -> MinefieldModel:
	var model := MinefieldModel.new(9, 9, seed_value)
	var bus := MinefieldEventBus.new()
	bus.auto_complete = true
	root.add_child(bus)
	model.set_event_bus(bus)
	return model

func _clear_items(model: MinefieldModel) -> void:
	for cell in model.cells:
		cell.buried_type = MinefieldModel.BuriedType.NONE
		cell.revealed = false
		cell.adjacent_buried = 0

func _count_type(model: MinefieldModel, buried_type: MinefieldModel.BuriedType) -> int:
	return model.cells.filter(func(cell): return cell.buried_type == buried_type).size()

func _revealed_count(model: MinefieldModel) -> int:
	return model.cells.filter(func(cell): return cell.revealed).size()

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
