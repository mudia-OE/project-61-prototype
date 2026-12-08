extends Node2D

const PlayerScript = preload("res://scripts/player/player.gd")
const AutonomousBodyScript = preload("res://scripts/systems/autonomous_body.gd")
const MAP_SIZE := Vector2(768, 576)
const ARTIFACT_RADIUS := 19.0
const ARTIFACT_RELEASE_DISTANCE := 40.0
const INTERACT_RANGE := 48.0
const REGISTRY_INTERACT_POINT := Vector2(240, 282)
const PAST_COLLISION_LAYER := 16

var player: CharacterBody2D
var artifact_area: Area2D
var era := "present"
var body_positions := {"past": Vector2(130, 420), "present": Vector2(110, 420)}
var body_agents := {}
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
var dialogue_frame: ColorRect
var message_until := 0
var last_message := ""
var help_label: Label
var journal_panel: ColorRect
var flash_overlay: ColorRect
var tile_textures := {}
var prop_textures := {}
var artifact_textures := {}
var clerk_texture: Texture2D
var walls: Array[StaticBody2D] = []
var registry_blockers: Array[Dictionary] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_load_art()
	_make_ui()
	_make_walls()
	_create_body_agents()
	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.position = body_positions[era]
	player.set_age(true)
	_rebuild_artifact()
	_add_knowledge("The purple emblem marks the genuine artifact.")
	_refresh_ui()

func _create_body_agents() -> void:
	var collision_rects: Array[Rect2] = []
	for wall in walls:
		var shape: RectangleShape2D = wall.get_child(0).shape
		collision_rects.append(Rect2(wall.position - shape.size / 2.0, shape.size))
	var routes := {
		"past": PackedVector2Array([Vector2(130, 420), Vector2(230, 420), Vector2(230, 490),
			Vector2(480, 490), Vector2(480, 318), Vector2(370, 285), Vector2(230, 285), Vector2(230, 420)]),
		"present": PackedVector2Array([Vector2(110, 420), Vector2(230, 420), Vector2(230, 495),
			Vector2(490, 495), Vector2(490, 320), Vector2(550, 300), Vector2(550, 210),
			Vector2(470, 210), Vector2(230, 285), Vector2(230, 420)])}
	for body_era in ["past", "present"]:
		var era_collision_rects := collision_rects.duplicate()
		for blocker in registry_blockers:
			if blocker["layer"] == 1 or body_era == "past":
				era_collision_rects.append(blocker["rect"])
		var agent = AutonomousBodyScript.new()
		agent.name = "BodyRoutine_" + body_era
		add_child(agent)
		agent.configure(body_era, body_positions[body_era], routes[body_era], era_collision_rects)
		agent.set_active(body_era != era)
		body_agents[body_era] = agent

func _process(delta: float) -> void:
	if not paused:
		elapsed_minutes += delta
		if era == "past" and elapsed_minutes >= 90.0 and not events["preserved"]:
			_add_knowledge("The clerk's window for preserving the register has closed.")
	_refresh_ui()

func _physics_process(_delta: float) -> void:
	if paused:
		return
	body_positions[era] = player.position
	body_agents[era].position = player.position
	var inactive_era := "past" if era == "present" else "present"
	body_positions[inactive_era] = body_agents[inactive_era].position
	if transition_blocked and not transition_pending and is_instance_valid(artifact_area):
		if player.position.distance_to(artifact_area.position) > ARTIFACT_RELEASE_DISTANCE:
			transition_blocked = false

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
	if era == "past" and player.position.distance_to(REGISTRY_INTERACT_POINT) <= INTERACT_RANGE:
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
	elif era == "present" and player.position.distance_to(REGISTRY_INTERACT_POINT) <= INTERACT_RANGE:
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

func _on_artifact_entered(body: Node2D, source_area: Area2D = null) -> void:
	if source_area != null and source_area != artifact_area:
		return
	if body != player or transition_blocked or transition_pending or paused:
		return
	transition_pending = true
	transition_blocked = true
	call_deferred("_switch_era")

func _switch_era() -> void:
	if not transition_pending:
		return
	body_positions[era] = player.position
	body_agents[era].position = player.position
	body_agents[era].set_active(true)
	era = "past" if era == "present" else "present"
	# The receiving body has continued its own route during the other era.
	body_agents[era].set_active(false)
	player.position = body_agents[era].position
	body_positions[era] = player.position
	player.velocity = Vector2.ZERO
	player.set_age(era == "present")
	_rebuild_artifact()
	var variant := HistoryResolver.present_variant(events, elapsed_minutes)
	transition_pending = false
	message = "Age 17 — the past." if era == "past" else "Age 78 — the present looks different." if variant == "archive" else "Age 78 — the present."
	_add_knowledge("I experienced a shift between bodies 61 years apart.")
	_pulse_transition()
	queue_redraw()
	_refresh_ui()

func _rebuild_artifact() -> void:
	if is_instance_valid(artifact_area):
		artifact_area.queue_free()
	artifact_area = Area2D.new()
	artifact_area.name = "OriginalArtifact"
	artifact_area.collision_layer = 0
	artifact_area.collision_mask = 4
	artifact_area.position = HistoryResolver.artifact_position(era, HistoryResolver.present_variant(events, elapsed_minutes))
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = ARTIFACT_RADIUS
	collision.shape = circle
	artifact_area.add_child(collision)
	add_child(artifact_area)
	artifact_area.body_entered.connect(_on_artifact_entered.bind(artifact_area))
	queue_redraw()

func _add_knowledge(fact: String) -> void:
	if not knowledge.has(fact):
		knowledge.append(fact)

func _snapshot() -> Dictionary:
	body_positions[era] = player.position
	body_agents[era].position = player.position
	var inactive_era := "past" if era == "present" else "present"
	body_positions[inactive_era] = body_agents[inactive_era].position
	return {"schema_version": SaveManager.SCHEMA_VERSION, "era": era,
		"elapsed_minutes": elapsed_minutes, "events": events.duplicate(true),
		"positions": {"past": [body_positions["past"].x, body_positions["past"].y],
			"present": [body_positions["present"].x, body_positions["present"].y]},
		"routines": {"past": body_agents["past"].export_state(),
			"present": body_agents["present"].export_state()},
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
		var routine: Dictionary = snapshot.get("routines", {}).get(key, {"position": pos})
		body_agents[key].import_state(routine)
		body_agents[key].set_active(key != era)
	inventories = snapshot.get("inventories", {"past": [], "present": []})
	knowledge.clear()
	for item in snapshot.get("knowledge", []):
		knowledge.append(str(item))
	player.position = body_agents[era].position
	body_positions[era] = player.position
	player.velocity = Vector2.ZERO
	player.set_age(era == "present")
	_rebuild_artifact()
	# Keep the guard armed through the first physics frame after loading.
	transition_blocked = true
	transition_pending = false
	queue_redraw()

func _make_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var top_frame := ColorRect.new()
	top_frame.color = Color("202631e8")
	top_frame.size = Vector2(768, 34)
	top_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(top_frame)
	dialogue_frame = ColorRect.new()
	dialogue_frame.color = Color("202631ee")
	dialogue_frame.position = Vector2(72, 507)
	dialogue_frame.size = Vector2(624, 58)
	dialogue_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(dialogue_frame)
	status_label = Label.new()
	status_label.position = Vector2(12, 8)
	status_label.add_theme_font_size_override("font_size", 16)
	canvas.add_child(status_label)
	message_label = Label.new()
	message_label.position = Vector2(88, 516)
	message_label.size = Vector2(592, 42)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 15)
	canvas.add_child(message_label)
	journal_panel = ColorRect.new()
	journal_panel.color = Color("202631f4")
	journal_panel.position = Vector2(10, 72)
	journal_panel.size = Vector2(500, 298)
	journal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	journal_panel.visible = false
	canvas.add_child(journal_panel)
	help_label = Label.new()
	help_label.position = Vector2(16, 37)
	help_label.size = Vector2(720, 300)
	help_label.add_theme_font_size_override("font_size", 14)
	canvas.add_child(help_label)
	flash_overlay = ColorRect.new()
	flash_overlay.color = Color(0.42, 0.24, 0.58, 0.0)
	flash_overlay.size = MAP_SIZE
	flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(flash_overlay)

func _pulse_transition() -> void:
	flash_overlay.color.a = 0.38
	var tween := create_tween()
	tween.tween_property(flash_overlay, "color:a", 0.0, 0.45)

func _refresh_ui() -> void:
	if status_label == null:
		return
	var total := int(elapsed_minutes)
	var hour := 8 + total / 60
	var minute := total % 60
	status_label.text = "%s  |  %02d:%02d%s" % ["PAST • 17" if era == "past" else "PRESENT • 78", hour, minute, "  |  PAUSED" if paused else ""]
	if message != last_message:
		last_message = message
		message_until = Time.get_ticks_msec() + 4500
	message_label.text = message
	var show_dialogue := message.begins_with("Clerk's decision") or paused or Time.get_ticks_msec() < message_until
	dialogue_frame.visible = show_dialogue
	message_label.visible = show_dialogue
	journal_panel.visible = journal_open
	if journal_open:
		help_label.position = Vector2(26, 84)
		help_label.size = Vector2(470, 270)
		help_label.text = "OBSERVATIONS   [ J to close ]\n\n" + "\n".join(knowledge)
	else:
		help_label.text = ""
	queue_redraw()

func _load_art() -> void:
	var atlas_slots := {"pavement": 0, "road": 1, "grass": 2, "wall": 3,
		"roof": 4, "window": 5, "door": 6, "soil": 7, "trim": 8}
	for age in ["past", "present"]:
		var environment_atlas: Texture2D = load("res://assets/tiles/%s_atlas_v03.png" % age)
		for kind in atlas_slots:
			var slot: int = atlas_slots[kind]
			var tile := AtlasTexture.new()
			tile.atlas = environment_atlas
			tile.region = Rect2(Vector2((slot % 3) * 418, floori(float(slot) / 3.0) * 418), Vector2(418, 418))
			tile_textures[age + "_" + kind] = tile
		for kind in ["bench", "lamp", "sign", "crate", "plant", "desk"]:
			prop_textures[age + "_" + kind] = load("res://assets/props/%s_%s.png" % [age, kind])
	var tapestry_atlas: Texture2D = load("res://assets/props/caste_i_tapestry_atlas_v03.png")
	for form in ["genuine", "replica"]:
		var tapestry := AtlasTexture.new()
		tapestry.atlas = tapestry_atlas
		tapestry.region = Rect2(80 if form == "genuine" else 800, 0, 650, 1024)
		artifact_textures[form] = tapestry
	clerk_texture = load("res://assets/characters/clerk_atlas_v03.png")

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
	# The drawn registry is separate from the building blocks above. Its counter
	# and shell persist in both eras; the clerk occupies only the past.
	_add_registry_blocker(Rect2(200, 190, 81, 62), 1)
	_add_registry_blocker(Rect2(216, 278, 48, 10), 1)
	_add_registry_blocker(Rect2(229, 252, 22, 24), PAST_COLLISION_LAYER)

func _add_registry_blocker(rect: Rect2, layer: int) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size / 2.0
	body.collision_layer = layer
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	registry_blockers.append({"rect": rect, "layer": layer})

func _draw() -> void:
	var past := era == "past"
	var era_key := "past" if past else "present"
	var variant := HistoryResolver.present_variant(events, elapsed_minutes)
	_draw_ground(era_key)
	_draw_district_links(era_key)
	for wall in walls:
		var pos := wall.position
		var size: Vector2 = wall.get_child(0).shape.size
		var block := Rect2(pos - size / 2.0, size)
		_draw_block(era_key, block)
	# The tower, an upper-district landmark, is the same structure after 61 years.
	draw_rect(Rect2(331, 97, 29, 46), Color("665443") if past else Color("36434f"))
	draw_circle(Vector2(346, 117), 12, Color("d9c6a2") if past else Color("adb9c2"))
	draw_line(Vector2(346, 117), Vector2(346, 109), Color("39332b"), 2)
	draw_line(Vector2(346, 117), Vector2(352, 120), Color("39332b"), 2)
	# A compact open-front registry stand has an accessible counter at its front.
	for ix in range(3):
		_draw_tile(era_key, "roof", Vector2(200 + ix * 27, 190))
	_draw_tile(era_key, "wall", Vector2(202, 220))
	_draw_tile(era_key, "window", Vector2(225, 220))
	_draw_tile(era_key, "wall", Vector2(249, 220))
	_draw_prop(era_key, "desk" if past or variant == "archive" else "crate", Vector2(216, 240))
	var sign_color := Color("665443") if past else Color("465c55") if variant == "archive" else Color("36434f")
	draw_rect(Rect2(204, 205, 73, 17), sign_color)
	draw_string(ThemeDB.fallback_font, Vector2(207, 218), "REGISTRY" if past else "ARCHIVE" if variant == "archive" else "CLOSED", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f0e4cf") if past else Color("d2dde1"))
	if past:
		draw_texture_rect_region(clerk_texture, Rect2(224, 224, 32, 48), Rect2(140, 0, 170, 310))
	else:
		_draw_prop(era_key, "sign", Vector2(218, 239))
	# Props sit along the street edge, leaving the original walk routes open.
	_draw_prop(era_key, "bench", Vector2(441, 169))
	_draw_prop(era_key, "lamp", Vector2(497, 252))
	_draw_prop(era_key, "lamp", Vector2(102, 238))
	_draw_prop(era_key, "plant", Vector2(34, 237))
	_draw_prop(era_key, "plant", Vector2(677, 336))
	_draw_prop(era_key, "crate", Vector2(276, 288))
	_draw_prop(era_key, "sign", Vector2(448, 440))
	draw_string(ThemeDB.fallback_font, Vector2(446, 455), "UPPER" if past else "CIVIC", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("f3e7d0") if past else Color("dce7e8"))
	# Warm daylight and cooler institutional evening pull the two eras apart.
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color(0.48, 0.28, 0.11, 0.07) if past else Color(0.08, 0.18, 0.31, 0.2))
	_draw_light(Vector2(521, 268), past)
	_draw_light(Vector2(126, 254), past)
	if past and not "brass_key" in inventories["past"]:
		draw_rect(Rect2(145, 185, 12, 10), Color("d3ac47"), true)
	var artifact_pos := HistoryResolver.artifact_position(era, variant)
	_draw_tapestry(artifact_pos, true)
	_draw_tapestry(Vector2(648, 213), false)
	draw_string(ThemeDB.fallback_font, Vector2(288, 493), "LOWER APPROACH", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e3d3b4") if past else Color("b5c3c9"))

func _draw_tile(era_key: String, kind: String, pos: Vector2) -> void:
	draw_texture_rect(tile_textures[era_key + "_" + kind], Rect2(pos, Vector2(32, 32)), false)

func _draw_ground(era_key: String) -> void:
	var past := era_key == "past"
	var walk := Color("a78d6c") if past else Color("56636b")
	var road := Color("675a4c") if past else Color("303c46")
	var edge := Color("d0b892") if past else Color("87979f")
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), walk)
	# One continuous north-south route and a cross street define the district.
	draw_rect(Rect2(312, 145, 148, 405), road)
	draw_rect(Rect2(66, 221, 636, 135), road)
	draw_rect(Rect2(296, 204, 180, 168), road)
	for x in [299.0, 473.0]:
		draw_line(Vector2(x, 151), Vector2(x, 219), edge, 3)
		draw_line(Vector2(x, 360), Vector2(x, 542), edge, 3)
	for y in [208.0, 369.0]:
		draw_line(Vector2(68, y), Vector2(299, y), edge, 3)
		draw_line(Vector2(474, y), Vector2(700, y), edge, 3)
	# Directional wear and drain lines read at map scale without square stamps.
	var wear := Color("89745b79") if past else Color("6a7b8570")
	for segment in [[Vector2(96, 294), Vector2(180, 294)],
		[Vector2(261, 312), Vector2(287, 308)],
		[Vector2(492, 283), Vector2(581, 283)],
		[Vector2(343, 407), Vector2(343, 443)]]:
		draw_line(segment[0], segment[1], wear, 2)
	for drain in [Vector2(204, 211), Vector2(551, 370)]:
		draw_rect(Rect2(drain, Vector2(22, 4)), edge.darkened(0.3))
		for offset in [4.0, 10.0, 16.0]:
			draw_line(drain + Vector2(offset, 0), drain + Vector2(offset, 4), road, 1)
	var shadow := Color(0.08, 0.07, 0.08, 0.18) if past else Color(0.02, 0.05, 0.09, 0.28)
	for zone in [Rect2(55, 157, 632, 10), Rect2(73, 389, 124, 10), Rect2(295, 449, 140, 10), Rect2(558, 460, 111, 10)]:
		draw_rect(zone, shadow)

func _draw_district_links(era_key: String) -> void:
	var past := era_key == "past"
	var masonry := Color("867055") if past else Color("43515b")
	var roof := Color("5a4032") if past else Color("26333e")
	# Shared roofline and recessed alley openings connect the three upper facades.
	draw_rect(Rect2(55, 42, 640, 28), roof)
	draw_rect(Rect2(55, 68, 640, 12), masonry)
	for alley in [Rect2(215, 80, 55, 93), Rect2(425, 80, 90, 93)]:
		draw_rect(alley, Color("76624e") if past else Color("3b4750"))
		draw_rect(Rect2(alley.position.x + 5, alley.position.y, alley.size.x - 10, alley.size.y), Color("3a302b") if past else Color("222b33"))
		draw_line(alley.position + Vector2(0, 87), alley.end - Vector2(0, 6), masonry.lightened(0.2), 2)
	# Lower district uses continuous awnings, with dark walkable passageways below.
	for span in [Rect2(54, 309, 145, 10), Rect2(188, 368, 127, 11),
		Rect2(424, 368, 146, 11), Rect2(555, 377, 135, 10)]:
		draw_rect(span, roof)
		draw_rect(Rect2(span.position.x, span.end.y, span.size.x, 3), masonry)
	for passage in [Rect2(190, 381, 105, 75), Rect2(425, 381, 140, 75)]:
		draw_rect(Rect2(passage.position.x, passage.position.y, passage.size.x, 6), masonry.darkened(0.28))
		draw_rect(Rect2(passage.position.x + 4, passage.position.y + 6, passage.size.x - 8, 2), masonry.lightened(0.12))

func _draw_block(era_key: String, rect: Rect2) -> void:
	var past := era_key == "past"
	var wall_color := Color("9a8162") if past else Color("57636b")
	var roof_color := Color("704737") if past else Color("293945")
	var trim := Color("d2b68a") if past else Color("8b9da6")
	var shade := Color("40352e") if past else Color("1b2731")
	draw_rect(rect, wall_color)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 25)), roof_color)
	draw_rect(Rect2(rect.position.x, rect.position.y + 22, rect.size.x, 5), shade)
	draw_rect(Rect2(rect.position.x + 5, rect.end.y - 10, rect.size.x - 10, 3), trim)
	for x in range(int(rect.position.x + 22), int(rect.end.x - 15), 48):
		if absf(float(x) - rect.get_center().x) > 22.0:
			_draw_tile(era_key, "window", Vector2(x, rect.position.y + 29))
			draw_rect(Rect2(x - 2, rect.position.y + 27, 36, 36), shade, false, 2)
	_draw_tile(era_key, "door", Vector2(rect.get_center().x - 16, rect.position.y + 28))
	draw_rect(Rect2(rect.get_center().x - 19, rect.position.y + 26, 38, 39), shade, false, 2)
	for pillar_x in [rect.position.x + 5, rect.end.x - 8]:
		draw_rect(Rect2(pillar_x, rect.position.y + 25, 3, rect.size.y - 29), trim.darkened(0.22))
	if rect.position.y >= 300.0:
		draw_line(rect.position + Vector2(12, 50), rect.position + Vector2(29, 54), shade, 2)

func _draw_prop(era_key: String, kind: String, pos: Vector2) -> void:
	draw_texture_rect(prop_textures[era_key + "_" + kind], Rect2(pos, Vector2(48, 48)), false)

func _draw_light(pos: Vector2, past: bool) -> void:
	var base := Color(0.96, 0.72, 0.38, 0.025) if past else Color(0.46, 0.68, 0.81, 0.025)
	for radius in [50.0, 35.0, 20.0]:
		draw_circle(pos, radius, base)

func _draw_tapestry(pos: Vector2, genuine: bool) -> void:
	var texture: Texture2D = artifact_textures["genuine" if genuine else "replica"]
	var stone := Color("8e795e") if era == "past" else Color("53616a")
	var beam := Color("563d32") if era == "past" else Color("273540")
	# A narrow gateway carries the cloth above the walkable activation area.
	draw_rect(Rect2(pos.x - 29, pos.y - 34, 58, 6), beam)
	for side in [-27.0, 24.0]:
		draw_rect(Rect2(pos.x + side, pos.y - 29, 4, 59), stone)
		draw_rect(Rect2(pos.x + side - 2, pos.y + 27, 8, 3), beam)
	draw_texture_rect(texture, Rect2(pos - Vector2(19, 25), Vector2(38, 50)), false)
