extends SceneTree

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var scene: PackedScene = load("res://scenes/world/main.tscn")
	var game = scene.instantiate()
	root.add_child(game)
	await process_frame
	for i in range(5):
		await physics_frame
	_assert(game.era == "present", "starts in present")
	_assert(game.tile_textures.size() == 18 and game.prop_textures.size() == 12, "both eras load tile and prop art")
	_assert(game.player.sprite.texture.get_size() == Vector2(1448, 1086) and
		game.player.sprite.region_enabled and game.player.sprite.scale * game.player.sprite.region_rect.size == Vector2(32, 48),
		"new character atlases render at 32 by 48")
	_assert(game.artifact_textures.size() == 2, "both artifact forms load")
	game.player.position = Vector2(648, 213)
	for i in range(4):
		await physics_frame
	_assert(game.era == "present", "replica stays inert")
	var young_arrival: Vector2 = game.body_agents["past"].position
	game.player.position = Vector2(604, 300)
	for i in range(5):
		await physics_frame
	await process_frame
	await process_frame
	_assert(game.era == "past", "artifact area triggers accidental jump")
	_assert(game.player.position.distance_to(young_arrival) < 8.0, "arrives at moving younger body's position")
	_assert(game.body_positions["present"].distance_to(game.body_agents["present"].position) < 1.0, "stores older body's position")
	game.player.position = Vector2(150, 190)
	game._interact()
	_assert("brass_key" in game.inventories["past"], "past body can acquire an item")
	game.player.position = Vector2(240, 245)
	game._interact()
	game._choose_preservation()
	_assert(game.events["preserved"], "past choice recorded")
	var old_arrival: Vector2 = game.body_agents["present"].position
	game.player.position = Vector2(370, 285)
	game._on_artifact_entered(game.player)
	await process_frame
	await process_frame
	_assert(game.era == "present", "return works")
	_assert(game.player.position.distance_to(old_arrival) < 8.0, "arrives at moving older body's position")
	_assert(not "brass_key" in game.inventories["present"], "physical inventory stays in its era")
	_assert(HistoryResolver.present_variant(game.events, game.elapsed_minutes) == "archive", "present is altered")
	_assert(HistoryResolver.artifact_position("present", "archive") == Vector2(515, 164), "artifact relocated")
	_assert(game.knowledge.has("I asked the clerk to preserve the register in the past."), "knowledge retained")
	var snapshot: Dictionary = game._snapshot()
	_assert(SaveManager.write_snapshot(snapshot), "save succeeds")
	game.events["preserved"] = false
	game._restore(SaveManager.read_snapshot())
	_assert(game.events["preserved"], "save reload restores history")
	_assert(game.era == "present", "save reload restores era")
	_assert(game.knowledge.has("I asked the clerk to preserve the register in the past."), "save reload restores knowledge")
	for i in range(3):
		await physics_frame
	game.body_agents["past"].position = Vector2(370, 285)
	game.player.position = Vector2(515, 164)
	game._on_artifact_entered(game.player)
	await process_frame
	await process_frame
	_assert(game.era == "past", "jumps into overlapping destination")
	_assert(game.transition_blocked, "destination overlap latches trigger")
	for i in range(5):
		await physics_frame
	_assert(game.era == "past", "overlap does not bounce back")
	game.player.position = Vector2(430, 285)
	await physics_frame
	await physics_frame
	_assert(not game.transition_blocked, "leaving trigger re-arms it")
	game.player.position = Vector2(370, 285)
	game._on_artifact_entered(game.player)
	await process_frame
	_assert(game.era == "present", "re-entering trigger jumps again")
	var baseline = HistoryResolver.present_variant({"preserved": false}, 100.0)
	_assert(baseline == "baseline", "missed decision preserves baseline")
	print("PASS: prototype integration checks")
	quit()

func _assert(value: bool, label: String) -> void:
	if not value:
		push_error("FAIL: " + label)
		quit(1)
