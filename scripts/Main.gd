extends Node2D

## Main scene controller for Buddy Bounce.
## Wires room theme illustration, persistent DecalCanvas, dynamic RoomBounds,
## 10-part BuddyRagdoll, 16-toy ToyManager, CameraJuice, and safe-area GameHUD.

var _bg_sprite: Sprite2D
var _camera: CameraJuice
var _bounds: RoomBounds
var _decals: DecalCanvas
var _buddy: BuddyRagdoll
var _toys: ToyManager
var _hud: GameHUD
var _mouse_down := false


func _ready() -> void:
	# Match device refresh rate (60–120+ Hz) with V-Sync
	Engine.max_fps = 0

	# Room illustrated background
	_bg_sprite = Sprite2D.new()
	_bg_sprite.name = "RoomBackground"
	_bg_sprite.centered = false
	_bg_sprite.z_index = -20
	add_child(_bg_sprite)

	# Persistent SubViewport Decal Canvas layered right above background
	_decals = DecalCanvas.new()
	_decals.name = "DecalCanvas"
	add_child(_decals)

	# Dynamic 200px room walls
	_bounds = RoomBounds.new()
	_bounds.name = "RoomBounds"
	add_child(_bounds)

	# Camera with trauma shake & micro-hitstop
	_camera = CameraJuice.new()
	_camera.name = "CameraJuice"
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(_camera)
	_camera.make_current()

	# 10-part articulated plush Buddy ragdoll
	_buddy = BuddyRagdoll.new()
	_buddy.name = "BuddyRagdoll"
	add_child(_buddy)

	# 16 interactive toys + particles + coin fountain
	_toys = ToyManager.new()
	_toys.name = "ToyManager"
	add_child(_toys)
	_toys.setup(_buddy, _decals, _camera)

	# Safe-area responsive zero-reading HUD
	_hud = GameHUD.new()
	_hud.name = "GameHUD"
	add_child(_hud)

	_hud.toy_selected.connect(_toys.set_active_toy)
	_hud.wash_requested.connect(_on_wash_requested)
	_hud.reset_room_requested.connect(_on_reset_room)
	_toys.zero_g_toggled.connect(_hud.set_zero_g_visual)
	SaveManager.room_changed.connect(_apply_room_theme)

	get_viewport().size_changed.connect(_on_viewport_resized)
	_apply_room_theme(SaveManager.selected_room)
	_on_viewport_resized()
	call_deferred("_post_ready_center")


func _post_ready_center() -> void:
	_on_viewport_resized()
	_buddy.reset_to_center()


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
	# Cover full screen cleanly on any phone (20:9) or tablet (16:10 / 4:3)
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

	var play_rect := _bounds.update_bounds(vp_rect, _hud.top_safe_inset, _hud.bottom_safe_inset)
	_buddy.set_room_rect(play_rect)
	_toys.play_rect = play_rect
	_toys.coin_hud_target = _hud.get_coin_target_pos()


func _on_wash_requested() -> void:
	var vp_size := get_viewport_rect().size
	_decals.play_sparkle_shower(vp_size, func() -> void:
		_toys.clear_all_props()
		_buddy.apply_splash_wet(1.5)
	)


func _on_reset_room() -> void:
	_decals.clear_all()
	_toys.clear_all_props()
	_buddy.reset_to_center()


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
		# Fallback mouse handling for desktop preview (emulate_touch handles touch too)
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
