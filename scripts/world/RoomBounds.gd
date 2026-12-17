class_name RoomBounds
extends Node2D

## 200px thick StaticBody2D walls dynamically synced to viewport & safe areas
## so Buddy and toys can NEVER escape on any phone or tablet orientation.

const WALL_THICKNESS := 200.0

var floor_body: StaticBody2D
var ceiling_body: StaticBody2D
var left_body: StaticBody2D
var right_body: StaticBody2D

var _floor_shape: RectangleShape2D
var _ceil_shape: RectangleShape2D
var _left_shape: RectangleShape2D
var _right_shape: RectangleShape2D
var _floor_mat: PhysicsMaterial

var play_rect: Rect2 = Rect2(0, 0, 720, 1080)


func _ready() -> void:
	_floor_mat = PhysicsMaterial.new()
	_floor_mat.friction = 0.55
	_floor_mat.bounce = 0.35

	floor_body = _make_wall("Floor", _floor_mat)
	ceiling_body = _make_wall("Ceiling", _floor_mat)
	left_body = _make_wall("LeftWall", _floor_mat)
	right_body = _make_wall("RightWall", _floor_mat)

	_floor_shape = (floor_body.get_child(0) as CollisionShape2D).shape as RectangleShape2D
	_ceil_shape = (ceiling_body.get_child(0) as CollisionShape2D).shape as RectangleShape2D
	_left_shape = (left_body.get_child(0) as CollisionShape2D).shape as RectangleShape2D
	_right_shape = (right_body.get_child(0) as CollisionShape2D).shape as RectangleShape2D


func _make_wall(wname: String, mat: PhysicsMaterial) -> StaticBody2D:
	var sb := StaticBody2D.new()
	sb.name = wname
	sb.collision_layer = GameData.LAYER_WALLS
	sb.collision_mask = GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS
	sb.physics_material_override = mat

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(200, 200)
	col.shape = rect
	sb.add_child(col)
	add_child(sb)
	return sb


func update_bounds(vp_rect: Rect2, top_inset: float, bottom_inset: float) -> Rect2:
	var left_x := vp_rect.position.x
	var right_x := vp_rect.position.x + vp_rect.size.x
	var top_y := vp_rect.position.y + top_inset
	var bottom_y := vp_rect.position.y + vp_rect.size.y - bottom_inset
	if bottom_y <= top_y + 240.0:
		bottom_y = top_y + 240.0

	var w := right_x - left_x
	var h := bottom_y - top_y
	var cx := (left_x + right_x) * 0.5
	var cy := (top_y + bottom_y) * 0.5
	var half_t := WALL_THICKNESS * 0.5

	_floor_shape.size = Vector2(w + WALL_THICKNESS * 2.0, WALL_THICKNESS)
	floor_body.position = Vector2(cx, bottom_y + half_t)

	_ceil_shape.size = Vector2(w + WALL_THICKNESS * 2.0, WALL_THICKNESS)
	ceiling_body.position = Vector2(cx, top_y - half_t)

	_left_shape.size = Vector2(WALL_THICKNESS, h + WALL_THICKNESS * 2.0)
	left_body.position = Vector2(left_x - half_t, cy)

	_right_shape.size = Vector2(WALL_THICKNESS, h + WALL_THICKNESS * 2.0)
	right_body.position = Vector2(right_x + half_t, cy)

	play_rect = Rect2(left_x, top_y, w, h)
	return play_rect


func apply_room_physics(friction_val: float, bounce_val: float) -> void:
	_floor_mat.friction = friction_val
	_floor_mat.bounce = bounce_val
