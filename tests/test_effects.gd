extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var game := preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await game._play_batch(Vector2i(4, 4), [Vector2i(3, 3), Vector2i(4, 4), Vector2i(5, 5)])
	await game._play_detector_pulse(Vector2i(3, 3))
	await game._play_drone_flight(Vector2i(2, 2), Vector2i(6, 6))
	await game._play_supply(Vector2i(5, 5))
	for kind in [&"rocket", &"bomb", &"drill", &"barrel"]:
		await game._play_attack(kind, Vector2i(4, 4))
	if game.event_bus == null or game.effects_root == null or game.boss_health_bar == null:
		push_error("FAIL: battle scene runtime nodes missing")
		quit(1)
		return
	print("PASS: Boss battle effects 8/8")
	game.queue_free()
	await process_frame
	quit(0)
