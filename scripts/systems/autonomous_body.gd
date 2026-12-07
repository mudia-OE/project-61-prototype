extends CharacterBody2D
class_name AutonomousBody

# A body exists in its own era even while consciousness controls the other one.
# The shared greybox collision map lets the inactive body use ordinary physics.
var era_id := ""
var route: PackedVector2Array = PackedVector2Array()
var waypoint_index := 0
var wait_remaining := 0.0
var walking := false
var active := false
var walk_speed := 55.0
var navigation := AStarGrid2D.new()
var path_points: PackedVector2Array = PackedVector2Array()
var path_index := 0
var needs_path := true

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 8
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 26)
	collider.shape = shape
	add_child(collider)

func configure(body_era: String, start: Vector2, waypoints: PackedVector2Array, wall_rects: Array[Rect2]) -> void:
	era_id = body_era
	collision_mask = 1 if era_id == "present" else 1 | 16
	position = start
	route = waypoints
	waypoint_index = 1 if route.size() > 1 else 0
	walk_speed = 75.0 if era_id == "past" else 48.0
	wait_remaining = 0.0
	walking = false
	navigation.region = Rect2i(0, 0, 24, 18)
	navigation.cell_size = Vector2(32, 32)
	navigation.offset = Vector2(16, 16)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	navigation.update()
	for x in range(24):
		for y in range(18):
			var center := Vector2(x * 32 + 16, y * 32 + 16)
			for wall in wall_rects:
				if wall.grow_individual(10.0, 13.0, 10.0, 13.0).has_point(center):
					navigation.set_point_solid(Vector2i(x, y))
					break
	needs_path = true

func set_active(value: bool) -> void:
	active = value
	velocity = Vector2.ZERO
	if value:
		needs_path = true

func _physics_process(delta: float) -> void:
	if not active or route.is_empty():
		velocity = Vector2.ZERO
		walking = false
		return
	if wait_remaining > 0.0:
		wait_remaining = maxf(0.0, wait_remaining - delta)
		velocity = Vector2.ZERO
		walking = false
		return
	if needs_path:
		_plan_path()
	if path_points.is_empty():
		velocity = Vector2.ZERO
		walking = false
		return
	if path_index >= path_points.size():
		waypoint_index = (waypoint_index + 1) % route.size()
		wait_remaining = 0.6 if era_id == "past" else 1.0
		velocity = Vector2.ZERO
		walking = false
		needs_path = true
		return
	var delta_to_target := path_points[path_index] - position
	if delta_to_target.length() <= 5.0:
		path_index += 1
		return
	velocity = delta_to_target.normalized() * minf(walk_speed, delta_to_target.length() / delta)
	move_and_slide()
	walking = velocity.length_squared() > 1.0

func _plan_path() -> void:
	needs_path = false
	path_points.clear()
	path_index = 0
	var start_id := Vector2i(clampi(int(position.x / 32.0), 0, 23), clampi(int(position.y / 32.0), 0, 17))
	var target := route[waypoint_index]
	var target_id := Vector2i(clampi(int(target.x / 32.0), 0, 23), clampi(int(target.y / 32.0), 0, 17))
	var cell_path: Array[Vector2i] = navigation.get_id_path(start_id, target_id)
	for cell in cell_path:
		path_points.append(navigation.get_point_position(cell))
	if not cell_path.is_empty():
		path_points.append(target)

func export_state() -> Dictionary:
	return {"position": [position.x, position.y], "waypoint_index": waypoint_index,
		"wait_remaining": wait_remaining}

func import_state(state: Dictionary) -> void:
	var saved_position: Array = state.get("position", [position.x, position.y])
	position = Vector2(float(saved_position[0]), float(saved_position[1]))
	waypoint_index = clampi(int(state.get("waypoint_index", waypoint_index)), 0, maxi(0, route.size() - 1))
	wait_remaining = maxf(0.0, float(state.get("wait_remaining", 0.0)))
	velocity = Vector2.ZERO
	walking = false
	needs_path = true
