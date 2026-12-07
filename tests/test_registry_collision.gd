extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run_tests")

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func run_tests() -> void:
	var scene: PackedScene = load("res://scenes/world/main.tscn")
	var game = scene.instantiate()
	root.add_child(game)
	for i in range(3):
		await physics_frame
	_check(game.registry_blockers.size() == 3, "registry structure, counter, and clerk have collision bodies")

	game.player.position = Vector2(240, 320)
	var counter_hit: KinematicCollision2D = game.player.move_and_collide(Vector2(0, -80))
	_check(counter_hit != null and game.player.position.y >= 300.0, "counter blocks approach from the street")
	game.player.position = Vector2(240, 310)
	game._interact()
	_check(game.message.contains("storehouse"), "present registry remains interactable from the street")

	game.transition_pending = true
	game._switch_era()
	game.player.position = Vector2(285, 265)
	var clerk_hit: KinematicCollision2D = game.player.move_and_collide(Vector2(-70, 0))
	_check(clerk_hit != null and game.player.position.x >= 260.0, "past clerk blocks side approach")
	game.player.position = Vector2(240, 310)
	game._interact()
	_check(game.message.begins_with("Clerk's decision"), "past clerk remains interactable across the counter")

	game.player.set_age(true)
	_check(game.player.collision_mask & game.PAST_COLLISION_LAYER == 0,
		"past-only clerk does not create an invisible present obstacle")

	if failures.is_empty():
		print("PASS: registry and clerk collision checks")
		quit()
	else:
		for failure in failures:
			push_error("FAIL: " + failure)
		quit(1)
