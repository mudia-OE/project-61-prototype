extends Node2D

const PlayerScript = preload("res://scripts/player/player.gd")
const MAP_SIZE := Vector2(768, 576)
const ARTIFACT_RADIUS := 19.0
const INTERACT_RANGE := 48.0

var player: CharacterBody2D
var artifact_area: Area2D
var era := "present"
var body_positions := {"past": Vector2(130, 420), "present": Vector2(110, 420)}
var inventories := {"past": [], "present": []}
var knowledge: Array[String] = []
var events := {"preserved": false}
var elapsed_minutes := 0.0
var transition_blocked := false
var transition_pending := false
var paused := false
var journal_open := false
var restart_armed_until := 0
var message := "Find the purple emblem. It works without pressing a key."
var status_label: Label
var message_label: Label
var help_label: Label
var walls: Array[StaticBody2D] = []

func _ready() -> void:
	_make_ui()
	_make_walls()
	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.position = body_positions[era]
	player.set_age(true)
	_rebuild_artifact()
	_add_knowledge("The purple emblem marks the genuine artifact.")
	_refresh_ui()

func _process(delta: float) -> void:
	if not paused:
		elapsed_minutes += delta
		body_positions[era] = player.position
		if era == "past" and elapsed_minutes >= 90.0 and not events["preserved"]:
			_add_knowledge("The clerk's window for preserving the register has closed.")
	_refresh_ui()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			paused = not paused
			get_tree().paused = paused
			message = "Paused — Esc to resume. F5 save, F9 load." if paused else "Resumed."
			_refresh_ui()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("save_game"):
			message = "Saved." if SaveManager.write_snapshot(_snapshot()) else "Save failed."
		elif event.is_action_pressed("load_game"):
			var snapshot := SaveManager.read_snapshot()
			if snapshot.is_empty():
				message = "No compatible save found."
			else:
				_restore(snapshot)
				message = "Save loaded."
		elif event.is_action_pressed("restart_game"):
			if Time.get_ticks_msec() < restart_armed_until:
				get_tree().paused = false
				get_tree().reload_current_scene()
				return
			restart_armed_until = Time.get_ticks_msec() + 3000
			message = "Press R again within 3 seconds to restart."
		elif event.is_action_pressed("journal"):
			journal_open = not journal_open
		elif event.is_action_pressed("interact") and not paused:
			_interact()
		elif era == "past" and message.begins_with("Clerk's decision"):
			if event.keycode == KEY_1:
				_choose_preservation()
			elif event.keycode == KEY_2:
				message = "You leave the register with the clerk."
		_refresh_ui()

func _interact() -> void:
	if era == "past" and player.position.distance_to(Vector2(240, 245)) <= INTERACT_RANGE:
		if events["preserved"]:
			message = "Clerk: The register will remain accessible."
		elif elapsed_minutes >= 90.0:
			message = "Clerk: The collection has already gone."
		else:
			message = "Clerk's decision: 1 preserve the register, 2 leave it."
	elif era == "past" and player.position.distance_to(Vector2(150, 190)) <= INTERACT_RANGE:
		if not "brass_key" in inventories["past"]:
			inventories["past"].append("brass_key")
			message = "You picked up a brass key. It stays with this body."
		else:
			message = "The key is already in your pocket."
	elif era == "present" and player.position.distance_to(Vector2(240, 245)) <= INTERACT_RANGE:
		var variant := HistoryResolver.present_variant(events, elapsed_minutes)
		if variant == "archive":
			message = "The old storehouse is now a public archive. Its register survived."
			_add_knowledge("The present storehouse became a public archive; the register survived.")
		else:
			message = "The storehouse is shuttered. A notice says its records were lost."
			_add_knowledge("The present storehouse is shuttered; records are missing.")
	else:
		message = "Nothing nearby to inspect."

func _choose_preservation() -> void:
	if elapsed_minutes >= 90.0:
		message = "The clerk's deadline has passed."
		return
	events["preserved"] = true
	message = "Clerk: I'll keep the register here for public access."
	_add_knowledge("I asked the clerk to preserve the register in the past.")
	queue_redraw()

func _on_artifact_entered(body: Node2D) -> void:
	if body != player or transition_blocked or transition_pending or paused:
		return
	transition_pending = true
	call_deferred("_switch_era")

func _switch_era() -> void:
	if not transition_pending:
		return
	body_positions[era] = player.position
	era = "past" if era == "present" else "present"
	player.position = body_positions[era]
	player.velocity = Vector2.ZERO
	player.set_age(era == "present")
	_rebuild_artifact()
	var variant := HistoryResolver.present_variant(events, elapsed_minutes)
	var destination := HistoryResolver.artifact_position(era, variant)
	transition_blocked = player.position.distance_to(destination) < ARTIFACT_RADIUS + 18.0
	transition_pending = false
	message = "Age 17 — the past." if era == "past" else "Age 78 — the present looks different." if variant == "archive" else "Age 78 — the present."
	_add_knowledge("I experienced a shift between bodies 61 years apart.")
	queue_redraw()
	_refresh_ui()

func _on_artifact_exited(body: Node2D) -> void:
	if body == player:
		transition_blocked = false

func _rebuild_artifact() -> void:
	if is_instance_valid(artifact_area):
		artifact_area.queue_free()
	artifact_area = Area2D.new()
	artifact_area.name = "OriginalArtifact"
	artifact_area.collision_layer = 0
	artifact_area.collision_mask = 1
	artifact_area.position = HistoryResolver.artifact_position(era, HistoryResolver.present_variant(events, elapsed_minutes))
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = ARTIFACT_RADIUS
	collision.shape = circle
	artifact_area.add_child(collision)
	add_child(artifact_area)
	artifact_area.body_entered.connect(_on_artifact_entered)
	artifact_area.body_exited.connect(_on_artifact_exited)
	queue_redraw()

func _add_knowledge(fact: String) -> void:
	if not knowledge.has(fact):
		knowledge.append(fact)

func _snapshot() -> Dictionary:
	body_positions[era] = player.position
	return {"schema_version": SaveManager.SCHEMA_VERSION, "era": era,
		"elapsed_minutes": elapsed_minutes, "events": events.duplicate(true),
		"positions": {"past": [body_positions["past"].x, body_positions["past"].y],
			"present": [body_positions["present"].x, body_positions["present"].y]},
		"inventories": inventories.duplicate(true), "knowledge": knowledge.duplicate(),
		"transition_blocked": transition_blocked}

func _restore(snapshot: Dictionary) -> void:
	paused = false
	get_tree().paused = false
	era = snapshot.get("era", "present")
	elapsed_minutes = float(snapshot.get("elapsed_minutes", 0.0))
	events = snapshot.get("events", {"preserved": false})
	var positions: Dictionary = snapshot.get("positions", {})
	for key in ["past", "present"]:
		var pos: Array = positions.get(key, [130, 420] if key == "past" else [110, 420])
		body_positions[key] = Vector2(float(pos[0]), float(pos[1]))
	inventories = snapshot.get("inventories", {"past": [], "present": []})
	knowledge.clear()
	for item in snapshot.get("knowledge", []):
		knowledge.append(str(item))
	player.position = body_positions[era]
	player.velocity = Vector2.ZERO
	player.set_age(era == "present")
	_rebuild_artifact()
	var destination := HistoryResolver.artifact_position(era, HistoryResolver.present_variant(events, elapsed_minutes))
	transition_blocked = player.position.distance_to(destination) < ARTIFACT_RADIUS + 18.0
	transition_pending = false
	queue_redraw()

func _make_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	status_label = Label.new()
	status_label.position = Vector2(12, 8)
	status_label.add_theme_font_size_override("font_size", 16)
	canvas.add_child(status_label)
	message_label = Label.new()
	message_label.position = Vector2(12, 520)
	message_label.size = Vector2(744, 50)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 15)
	canvas.add_child(message_label)
	help_label = Label.new()
	help_label.position = Vector2(12, 34)
	help_label.size = Vector2(720, 260)
	help_label.add_theme_font_size_override("font_size", 14)
	canvas.add_child(help_label)

func _refresh_ui() -> void:
	if status_label == null:
		return
	var total := int(elapsed_minutes)
	var hour := 8 + total / 60
	var minute := total % 60
	status_label.text = "%s  |  %02d:%02d  |  %s" % ["PAST • 17" if era == "past" else "PRESENT • 78", hour, minute, "PAUSED" if paused else ""]
	message_label.text = message
	if journal_open:
		help_label.text = "JOURNAL (J to close)\n" + "\n".join(knowledge)
	else:
		help_label.text = "WASD / arrows move   E inspect/talk   J journal   Esc pause   F5 save   F9 load   R restart"
	queue_redraw()

func _make_walls() -> void:
	for data in [Rect2(0, 0, 768, 25), Rect2(0, 551, 768, 25),
		Rect2(0, 0, 25, 576), Rect2(743, 0, 25, 576),
		Rect2(80, 85, 135, 66), Rect2(270, 80, 155, 85),
		Rect2(515, 75, 150, 70), Rect2(80, 318, 110, 72),
		Rect2(300, 370, 125, 80), Rect2(565, 385, 95, 75)]:
		var wall := StaticBody2D.new()
		wall.position = data.position + data.size / 2.0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = data.size
		shape.shape = rect
		wall.add_child(shape)
		add_child(wall)
		walls.append(wall)

func _draw() -> void:
	var past := era == "past"
	var variant := HistoryResolver.present_variant(events, elapsed_minutes)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("8a7c65") if past else Color("667781"))
	for x in range(0, 768, 32):
		for y in range(0, 576, 32):
			draw_rect(Rect2(x, y, 31, 31), Color("a8997c") if past else Color("82919a"), false, 1)
	for wall in walls:
		var pos := wall.position
		var size: Vector2 = wall.get_child(0).shape.size
		draw_rect(Rect2(pos - size / 2.0, size), Color("51483a") if past else Color("3c4d58"))
	var building_color := Color("a46d42") if past else Color("668e86") if variant == "archive" else Color("515d65")
	draw_rect(Rect2(201, 191, 78, 107), building_color)
	draw_rect(Rect2(226, 287, 30, 11), Color("e1c99d") if past or variant == "archive" else Color("776969"))
	draw_string(ThemeDB.fallback_font, Vector2(207, 211), "CLERK" if past else "ARCHIVE" if variant == "archive" else "CLOSED", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	draw_circle(Vector2(240, 245), 12, Color("d9b785") if past else Color("c5c0b0"))
	if past and not "brass_key" in inventories["past"]:
		draw_rect(Rect2(145, 185, 12, 10), Color("d3ac47"))
	var artifact_pos := HistoryResolver.artifact_position(era, variant)
	_draw_emblem(artifact_pos, true)
	_draw_emblem(Vector2(648, 213), false)
	draw_string(ThemeDB.fallback_font, Vector2(278, 498), "The same street, 61 years apart", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ede4d2"))

func _draw_emblem(pos: Vector2, genuine: bool) -> void:
	draw_rect(Rect2(pos - Vector2(11, 14), Vector2(22, 28)), Color("eee2cb") if genuine else Color("b5aa9d"))
	draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -9), pos + Vector2(8, 0), pos + Vector2(0, 9), pos + Vector2(-8, 0)]), Color("693d9c"))
	draw_circle(pos, 3, Color("e8d6fb"))
