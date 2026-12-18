class_name DecalCanvas
extends Node2D

## Persistent SubViewport decal layer (paint splats, cream pies, black bomb scorch marks)
## with global auto-fade cleanup (GameData.DECAL_LIFETIME_SEC & MAX_WALL_DECALS)
## so the room NEVER gets cluttered or overstimulating, plus one-tap Sparkle Shower wash.

var _viewport: SubViewport
var _decal_root: Node2D
var _display_sprite: Sprite2D
var _decals: Array[Dictionary] = [] # {sprite: Sprite2D, age: float, base_alpha: float}
var _tex_paint_1: Texture2D
var _tex_paint_2: Texture2D
var _tex_cream: Texture2D
var _tex_scorch: Texture2D
var _tex_cloud: Texture2D
var _tex_bubble: Texture2D
var _tex_sparkle: Texture2D
var _wash_layer: Node2D
var _is_washing := false


func _ready() -> void:
	_tex_paint_1 = load("res://assets/sprites/toys/paint_splat_1.png")
	_tex_paint_2 = load("res://assets/sprites/toys/paint_splat_2.png")
	_tex_cream = load("res://assets/sprites/toys/cream_splat.png")
	_tex_scorch = load("res://assets/sprites/toys/scorch_mark.png")
	_tex_cloud = load("res://assets/sprites/toys/shower_cloud.png")
	_tex_bubble = load("res://assets/sprites/toys/soap_bubble.png")
	_tex_sparkle = load("res://assets/sprites/toys/sparkle.png")

	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.size = Vector2i(720, 1280)
	_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)

	_decal_root = Node2D.new()
	_viewport.add_child(_decal_root)

	_display_sprite = Sprite2D.new()
	_display_sprite.centered = false
	_display_sprite.texture = _viewport.get_texture()
	_display_sprite.z_index = 2
	add_child(_display_sprite)

	_wash_layer = Node2D.new()
	_wash_layer.z_index = 45
	add_child(_wash_layer)


func _process(delta: float) -> void:
	if _decals.is_empty():
		return
	var lifetime := GameData.DECAL_LIFETIME_SEC
	var fade_start := maxf(1.0, lifetime - 1.6)
	var needs_redraw := false

	for i in range(_decals.size() - 1, -1, -1):
		var item: Dictionary = _decals[i]
		var sp: Sprite2D = item["sprite"]
		if not is_instance_valid(sp):
			_decals.remove_at(i)
			needs_redraw = true
			continue
		var age := float(item["age"]) + delta
		item["age"] = age
		if age >= lifetime:
			sp.queue_free()
			_decals.remove_at(i)
			needs_redraw = true
		elif age >= fade_start:
			var t := clampf((lifetime - age) / (lifetime - fade_start), 0.0, 1.0)
			sp.modulate.a = float(item["base_alpha"]) * t
			needs_redraw = true

	if needs_redraw:
		_request_redraw()


func resize_to_viewport(vp_size: Vector2) -> void:
	var target := Vector2i(maxi(320, int(vp_size.x)), maxi(320, int(vp_size.y)))
	if _viewport.size != target:
		_viewport.size = target
		_request_redraw()


func _request_redraw() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func add_paint_splat(world_pos: Vector2, color: Color, scale_mult: float = 1.0) -> void:
	var sp := Sprite2D.new()
	sp.texture = _tex_paint_1 if randf() < 0.5 else _tex_paint_2
	sp.position = world_pos
	sp.rotation = randf() * TAU
	var sc := randf_range(0.46, 0.72) * scale_mult
	sp.scale = Vector2(sc, sc)
	sp.modulate = Color(color.r, color.g, color.b, 0.88)
	_append_decal(sp, 0.88)


func add_cream_splat(world_pos: Vector2) -> void:
	var sp := Sprite2D.new()
	sp.texture = _tex_cream
	sp.position = world_pos
	sp.rotation = randf_range(-0.35, 0.35)
	var sc := randf_range(0.62, 0.88)
	sp.scale = Vector2(sc, sc)
	sp.modulate = Color(1.0, 1.0, 1.0, 0.94)
	_append_decal(sp, 0.94)


func add_scorch_mark(world_pos: Vector2, scale_mult: float = 1.25) -> void:
	var sp := Sprite2D.new()
	sp.texture = _tex_scorch
	sp.position = world_pos
	sp.rotation = randf() * TAU
	var sc := randf_range(0.95, 1.35) * scale_mult
	sp.scale = Vector2(sc, sc)
	sp.modulate = Color(1.0, 1.0, 1.0, 0.84)
	_append_decal(sp, 0.84)


func _append_decal(sp: Sprite2D, base_alpha: float) -> void:
	_decal_root.add_child(sp)
	_decals.append({"sprite": sp, "age": 0.0, "base_alpha": base_alpha})
	while _decals.size() > GameData.MAX_WALL_DECALS:
		var oldest: Dictionary = _decals.pop_front()
		var old_sp: Sprite2D = oldest["sprite"]
		if is_instance_valid(old_sp):
			old_sp.queue_free()
	_request_redraw()


func wash_area(world_pos: Vector2, radius: float = 160.0) -> void:
	var changed := false
	for i in range(_decals.size() - 1, -1, -1):
		var sp: Sprite2D = _decals[i]["sprite"]
		if not is_instance_valid(sp):
			_decals.remove_at(i)
			continue
		if sp.position.distance_to(world_pos) <= radius:
			sp.queue_free()
			_decals.remove_at(i)
			changed = true
	if changed:
		_request_redraw()


func clear_all() -> void:
	for item in _decals:
		var sp: Sprite2D = item["sprite"]
		if is_instance_valid(sp):
			sp.queue_free()
	_decals.clear()
	_request_redraw()


func play_sparkle_shower(vp_size: Vector2, on_mid_wash: Callable) -> void:
	if _is_washing:
		return
	_is_washing = true
	AudioManager.play_sfx("wash", 0.0, 100)

	var cloud_count := maxi(4, int(vp_size.x / 170.0) + 1)
	for i in range(cloud_count):
		var cl := Sprite2D.new()
		cl.texture = _tex_cloud
		var x := (float(i) + 0.5) * (vp_size.x / float(cloud_count))
		cl.position = Vector2(x, -70.0)
		cl.scale = Vector2(0.75, 0.75)
		_wash_layer.add_child(cl)
		var tw := create_tween()
		tw.tween_property(cl, "position:y", 95.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.55)
		tw.tween_property(cl, "position:y", -90.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(cl.queue_free)

	for i in range(36):
		var b := Sprite2D.new()
		b.texture = _tex_bubble if (i % 3 != 0) else _tex_sparkle
		var start_x := randf_range(24.0, vp_size.x - 24.0)
		var start_y := randf_range(50.0, 140.0)
		b.position = Vector2(start_x, start_y)
		var sc := randf_range(0.16, 0.36) if (i % 3 != 0) else randf_range(0.32, 0.60)
		b.scale = Vector2(sc, sc)
		b.modulate = Color(0.82, 0.96, 1.0, 0.95)
		_wash_layer.add_child(b)
		var delay := randf_range(0.05, 0.42)
		var fall_dur := randf_range(0.55, 0.85)
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(b, "position", Vector2(start_x + randf_range(-55, 55), vp_size.y + 60.0), fall_dur).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "modulate:a", 0.0, fall_dur).set_delay(fall_dur * 0.65)
		tw.set_parallel(false)
		tw.tween_callback(b.queue_free)

	var mid_tw := create_tween()
	mid_tw.tween_interval(0.42)
	mid_tw.tween_callback(func() -> void:
		clear_all()
		if on_mid_wash.is_valid():
			on_mid_wash.call()
	)
	mid_tw.tween_interval(0.75)
	mid_tw.tween_callback(func() -> void:
		_is_washing = false
	)
