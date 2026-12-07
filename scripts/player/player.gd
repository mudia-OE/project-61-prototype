extends CharacterBody2D

const SPEED := 155.0
var older := true

func _ready() -> void:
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
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * SPEED
	move_and_slide()

func set_age(is_older: bool) -> void:
	older = is_older
	queue_redraw()

func _draw() -> void:
	var coat := Color("344e64") if older else Color("9a653f")
	var hair := Color("c9c2b0") if older else Color("302820")
	draw_rect(Rect2(-11, -10, 22, 24), coat)
	draw_rect(Rect2(-8, -22, 16, 15), Color("d6a778"))
	draw_rect(Rect2(-9, -23, 18, 5), hair)
	draw_rect(Rect2(-9, 13, 7, 10), Color("252836"))
	draw_rect(Rect2(2, 13, 7, 10), Color("252836"))
	if older:
		draw_line(Vector2(11, 0), Vector2(15, 20), Color("b9b5a6"), 2)
