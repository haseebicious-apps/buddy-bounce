extends Node2D

## Main scene controller for Buddy Bounce v1.1.0 (Supports 1, 2, or 3 Buddies at once!).

var _bg_sprite: Sprite2D
var _camera: CameraJuice
var _bounds: RoomBounds
var _decals: DecalCanvas
var _buddies: Array[BuddyRagdoll] = []
var _buddy_count: int = 1
var _toys: ToyManager
var _hud: GameHUD
var _mouse_down := false
var _play_rect: Rect2 = Rect2(0, 0, 720, 1080)


func _ready() -> void:
	Engine.max_fps = 0

	_bg_sprite = Sprite2D.new()
	_bg_sprite.name = "RoomBackground"
	_bg_sprite.centered = false
	_bg_sprite.z_index = -20
	add_child(_bg_sprite)

	_decals = DecalCanvas.new()
	_decals.name = "DecalCanvas"
	add_child(_decals)

	_bounds = RoomBounds.new()
	_bounds.name = "RoomBounds"
	add_child(_bounds)

	_camera = CameraJuice.new()
	_camera.name = "CameraJuice"
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(_camera)
	_camera.make_current()

	_toys = ToyManager.new()
	_toys.name = "ToyManager"
	add_child(_toys)
	_toys.setup(_decals, _camera)

	_hud = GameHUD.new()
	_hud.name = "GameHUD"
	add_child(_hud)

	_hud.toy_selected.connect(_toys.set_active_toy)
	_hud.wash_requested.connect(_on_wash_requested)
	_hud.reset_room_requested.connect(_on_reset_room)
	_hud.buddy_count_cycled.connect(_on_buddy_count_cycled)
	SaveManager.room_changed.connect(_apply_room_theme)

	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	_set_buddy_count(1)
	_apply_room_theme(SaveManager.selected_room)
	call_deferred("_post_ready_center")


func _post_ready_center() -> void:
	_on_viewport_resized()
	for b in _buddies:
		if is_instance_valid(b):
			b.reset_to_center()


func _on_buddy_count_cycled(new_count: int) -> void:
	_set_buddy_count(clampi(new_count, 1, 3))


func _set_buddy_count(count: int) -> void:
	_buddy_count = count
	var offsets := [0.0, -175.0, 175.0]

	# Remove extra Buddies if cycling back down (e.g. 3 -> 1)
	while _buddies.size() > count:
		var extra: BuddyRagdoll = _buddies.pop_back()
		_toys.unregister_buddy(extra)
		if is_instance_valid(extra):
			extra.queue_free()

	# Spawn new Buddies up to `count`
	var room_info := GameData.get_room(SaveManager.selected_room)
	var g_scale := float(room_info["gravity_scale"])
	while _buddies.size() < count:
		var idx := _buddies.size()
		var b := BuddyRagdoll.new()
		b.name = "BuddyRagdoll_%d" % idx
		b.buddy_index = idx
		b.spawn_x_offset = offsets[idx % offsets.size()]
		add_child(b)
		b.set_room_rect(_play_rect)
		b.set_environment_gravity(g_scale, false)
		b.reset_to_center()
		_buddies.append(b)
		_toys.register_buddy(b)
		if idx > 0:
			_toys.spawn_confetti_burst(b.get_center_pos(), 18)
			_toys.spawn_comic_popup("BUDDY #%d!" % (idx + 1), b.get_center_pos() + Vector2(0, -110), Color(1.0, 0.86, 0.22))


func _apply_room_theme(room_id: String) -> void:
	var info := GameData.get_room(room_id)
	var tex := load(String(info["bg"])) as Texture2D
	if tex != null:
		_bg_sprite.texture = tex
	_bounds.apply_room_physics(float(info["floor_friction"]), float(info["floor_bounce"]))
	_toys.set_room_gravity(float(info["gravity_scale"]))
	_fit_background()


func _fit_background() -> void:
	if _bg_sprite == null or _bg_sprite.texture == null:
		return
	var vp := get_viewport_rect().size
	var tsize := _bg_sprite.texture.get_size()
	if tsize.x <= 1.0 or tsize.y <= 1.0:
		return
	var scale_cover := maxf(vp.x / tsize.x, vp.y / tsize.y)
	_bg_sprite.scale = Vector2(scale_cover, scale_cover)
	_bg_sprite.position = Vector2(
		(vp.x - tsize.x * scale_cover) * 0.5,
		vp.y - tsize.y * scale_cover
	)


func _on_viewport_resized() -> void:
	var vp_rect := get_viewport_rect()
	_hud.refresh_safe_layout()
	_fit_background()
	_decals.resize_to_viewport(vp_rect.size)
	_camera.set_center(vp_rect.get_center())

	_play_rect = _bounds.update_bounds(vp_rect, _hud.top_safe_inset, _hud.bottom_safe_inset)
	for b in _buddies:
		if is_instance_valid(b):
			b.set_room_rect(_play_rect)
	_toys.play_rect = _play_rect
	_toys.coin_hud_target = _hud.get_coin_target_pos()


func _on_wash_requested() -> void:
	var vp_size := get_viewport_rect().size
	_decals.play_sparkle_shower(vp_size, func() -> void:
		_toys.clear_all_props()
		for b in _buddies:
			if is_instance_valid(b):
				b.apply_soaked_wash(2.2)
	)


func _on_reset_room() -> void:
	_decals.clear_all()
	_toys.clear_all_props()
	for b in _buddies:
		if is_instance_valid(b):
			b.clear_body_splats()
			b.reset_to_center()


func _unhandled_input(event: InputEvent) -> void:
	if _hud.is_modal_open():
		return

	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		var world_pos := get_canvas_transform().affine_inverse() * ev.position
		if ev.pressed:
			if _hud.is_point_over_hud(ev.position):
				return
			_toys.handle_touch_down(ev.index, world_pos)
		else:
			_toys.handle_touch_up(ev.index)
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		var world_pos := get_canvas_transform().affine_inverse() * ev.position
		_toys.handle_touch_drag(ev.index, world_pos)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if OS.has_feature("android"):
			return
		var world_pos := get_canvas_transform().affine_inverse() * mb.position
		if mb.pressed:
			if _hud.is_point_over_hud(mb.position):
				return
			_mouse_down = true
			_toys.handle_touch_down(99, world_pos)
		else:
			_mouse_down = false
			_toys.handle_touch_up(99)
	elif event is InputEventMouseMotion and _mouse_down and not OS.has_feature("android"):
		var mm := event as InputEventMouseMotion
		var world_pos := get_canvas_transform().affine_inverse() * mm.position
		_toys.handle_touch_drag(99, world_pos)
