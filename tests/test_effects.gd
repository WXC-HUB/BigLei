extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var game := preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if game.cell_views.size() != 81 or game.player_health_bar == null or game.boss_health_bar == null:
		push_error("FAIL: 2D game runtime nodes missing")
		quit(1)
		return
	await game._play_effect(&"detector", Vector2i(4, 4), Vector2i(4, 4))
	await game._play_effect(&"drone", Vector2i(2, 2), Vector2i(6, 6))
	await game._play_effect(&"boss_hit", Vector2i(4, 4), Vector2i(4, 4))
	await game._play_effect(&"player_hit", Vector2i(4, 4), Vector2i(4, 4))
	print("PASS: 2D game scene and effects 7/7")
	game.queue_free()
	await process_frame
	quit(0)
