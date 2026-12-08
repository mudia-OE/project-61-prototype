extends CharacterBody2D

const SPEED := 155.0
const YOUNG_TEXTURE = preload("res://assets/characters/young_atlas_v03.png")
const OLD_TEXTURE = preload("res://assets/characters/old_atlas_v03.png")
const YOUNG_COLUMNS := [300, 530, 765, 1005]
const OLD_COLUMNS := [330, 540, 760, 975]
const ROWS := [0, 270, 540, 810]
const FRAME_SIZE := Vector2(155, 270)
const WALK_CYCLE := [1, 0, 2, 0, 3, 0]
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
	sprite.region_enabled = true
	sprite.scale = Vector2(32.0 / FRAME_SIZE.x, 48.0 / FRAME_SIZE.y)
	add_child(sprite)
	_set_frame(0, 0)

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * SPEED
	move_and_slide()
	if velocity.length_squared() > 1.0:
		walk_clock += delta * 10.0
		if absf(velocity.x) > absf(velocity.y):
			direction = 2 if velocity.x > 0.0 else 1
		else:
			direction = 0 if velocity.y > 0.0 else 3
		_set_frame(direction, WALK_CYCLE[int(walk_clock) % WALK_CYCLE.size()])
	else:
		walk_clock = 0.0
		_set_frame(direction, 0)

func set_age(is_older: bool) -> void:
	older = is_older
	collision_mask = 1 if older else 1 | 16
	if sprite != null:
		sprite.texture = OLD_TEXTURE if older else YOUNG_TEXTURE
		_set_frame(direction, 0)

func _set_frame(facing: int, pose: int) -> void:
	var columns := OLD_COLUMNS if older else YOUNG_COLUMNS
	sprite.region_rect = Rect2(Vector2(columns[pose], ROWS[facing]), FRAME_SIZE)

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-13, 20), Vector2(-8, 17), Vector2(8, 17), Vector2(13, 20), Vector2(8, 23), Vector2(-8, 23)]), Color(0.08, 0.09, 0.11, 0.3))
