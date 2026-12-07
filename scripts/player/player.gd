extends CharacterBody2D

const SPEED := 155.0
const YOUNG_TEXTURE = preload("res://assets/characters/young_walk.png")
const OLD_TEXTURE = preload("res://assets/characters/old_walk.png")
var older := true
var sprite: Sprite2D
var direction := 0
var walk_clock := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 26)
	shape.shape = rect
	add_child(shape)
	var camera := Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 768
	camera.limit_bottom = 576
	add_child(camera)
	camera.make_current()
	sprite = Sprite2D.new()
	sprite.name = "AgeSprite"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = OLD_TEXTURE
	sprite.hframes = 3
	sprite.vframes = 4
	add_child(sprite)

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * SPEED
	move_and_slide()
	if velocity.length_squared() > 1.0:
		walk_clock += delta * 7.0
		if absf(velocity.x) > absf(velocity.y):
			direction = 2 if velocity.x > 0.0 else 1
		else:
			direction = 0 if velocity.y > 0.0 else 3
		sprite.frame_coords = Vector2i(1 + (int(walk_clock) % 2), direction)
	else:
		walk_clock = 0.0
		sprite.frame_coords = Vector2i(0, direction)

func set_age(is_older: bool) -> void:
	older = is_older
	collision_mask = 1 if older else 1 | 16
	if sprite != null:
		sprite.texture = OLD_TEXTURE if older else YOUNG_TEXTURE
		sprite.frame_coords = Vector2i(0, direction)

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-13, 20), Vector2(-8, 17), Vector2(8, 17), Vector2(13, 20), Vector2(8, 23), Vector2(-8, 23)]), Color(0.08, 0.09, 0.11, 0.3))
