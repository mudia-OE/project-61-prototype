extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run_tests")

func _step(frames: int) -> void:
	for i in range(frames):
		await physics_frame
	await process_frame

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)

func _new_game():
	var scene: PackedScene = load("res://scenes/world/main.tscn")
	var game = scene.instantiate()
	root.add_child(game)
	return game

func run_tests() -> void:
	var game = _new_game()
	await _step(5)
	var young_start: Vector2 = game.body_agents["past"].position
	await _step(50)
	_check(game.body_agents["past"].position.distance_to(young_start) > 20.0, "1 inactive younger body moves")
	_check(game.body_agents["past"].route != game.body_agents["present"].route, "2 routines are independent")
	var young_arrival: Vector2 = game.body_agents["past"].position
	game.player.position = Vector2(604, 300)
	game._on_artifact_entered(game.player, game.artifact_area)
	await _step(2)
	_check(game.era == "past" and game.player.position.distance_to(young_arrival) < 8.0, "3 arrival uses updated younger position")
	var old_start: Vector2 = game.body_agents["present"].position
	await _step(120)
	_check(game.body_agents["present"].position.distance_to(old_start) > 35.0, "2 older body moves on own route")
	var old_arrival: Vector2 = game.body_agents["present"].position
	game.player.position = Vector2(240, 245)
	game._interact()
	game._choose_preservation()
	game.player.position = Vector2(370, 285)
	game._on_artifact_entered(game.player, game.artifact_area)
	await _step(2)
	_check(game.era == "present" and game.player.position.distance_to(old_arrival) < 8.0, "3 extended return uses updated older position")
	_check(game.events["preserved"] and HistoryResolver.present_variant(game.events, game.elapsed_minutes) == "archive", "8 historical consequence remains functional")

	game.paused = true
	paused = true
	var paused_position: Vector2 = game.body_agents["past"].position
	var paused_clock: float = game.elapsed_minutes
	await _step(25)
	_check(game.body_agents["past"].position.distance_to(paused_position) < 0.01 and absf(game.elapsed_minutes - paused_clock) < 0.01, "6 bodies and clock stop while paused")
	paused = false
	game.paused = false
	await _step(2)

	var snapshot: Dictionary = game._snapshot()
	_check(SaveManager.write_snapshot(snapshot), "7 snapshot writes")
	var saved_young: Dictionary = snapshot["routines"]["past"]
	var saved_old: Dictionary = snapshot["routines"]["present"]
	game.body_agents["past"].position = Vector2(600, 500)
	game.body_agents["past"].waypoint_index = 0
	game.events["preserved"] = false
	game._restore(SaveManager.read_snapshot())
	var saved_young_position := Vector2(float(saved_young["position"][0]), float(saved_young["position"][1]))
	_check(game.body_agents["past"].position.distance_to(saved_young_position) < 0.01 and game.body_agents["past"].waypoint_index == int(saved_young["waypoint_index"]) and game.body_agents["present"].waypoint_index == int(saved_old["waypoint_index"]), "7 reload restores positions and routine progress")
	_check(game.events["preserved"], "8 reload retains consequence")
	game.queue_free()
	await _step(2)

	var overlap = _new_game()
	await _step(5)
	overlap.body_agents["past"].position = Vector2(370, 285)
	overlap.player.position = Vector2(604, 300)
	overlap._on_artifact_entered(overlap.player, overlap.artifact_area)
	await _step(3)
	_check(overlap.era == "past" and overlap.transition_blocked, "4 overlap guard holds on immediate return")
	await _step(12)
	_check(overlap.era == "past" and overlap.transition_blocked, "4 no repeated teleportation")
	overlap.player.position = Vector2(435, 285)
	await _step(4)
	_check(not overlap.transition_blocked, "4 genuine exit re-arms trigger")
	overlap.player.position = Vector2(370, 285)
	await _step(5)
	_check(overlap.era == "present", "4 re-entry jumps")

	var agent = overlap.body_agents["past"]
	agent.position = Vector2(245, 110)
	agent.route = PackedVector2Array([Vector2(450, 110)])
	agent.waypoint_index = 0
	agent.set_active(true)
	var crossed_wall := false
	for i in range(300):
		await physics_frame
		var body_rect := Rect2(agent.position - Vector2(10, 13), Vector2(20, 26))
		if body_rect.intersects(Rect2(270, 80, 155, 85)):
			crossed_wall = true
	_check(not crossed_wall and agent.position.distance_to(Vector2(245, 110)) > 35.0, "5 autonomous route respects and navigates around walls")

	if failures.is_empty():
		print("PASS: 0.2.1 time-travel regression (8/8)")
		quit()
	else:
		for failure in failures:
			push_error("FAIL: " + failure)
		quit(1)
