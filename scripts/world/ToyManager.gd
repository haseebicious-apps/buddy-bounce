class_name ToyManager
extends Node2D

## Implements all 16 interactive sandbox toys, FIFO-capped physics props (max 20),
## placeable trampolines (max 3), turbo fans (max 2), gravity vortex, zero-G mode,
## coin fountain with magnetic HUD pickup, particles, and comic impact popups.

signal zero_g_toggled(enabled: bool)

const MAX_PROPS := 20
const MAX_TRAMPOLINES := 3
const MAX_FANS := 2

var buddy: BuddyRagdoll
var decals: DecalCanvas
var camera: CameraJuice
var play_rect: Rect2 = Rect2(0, 0, 720, 1080)
var coin_hud_target: Vector2 = Vector2(110, 68)

var active_toy_id: String = "grab"
var zero_g_enabled: bool = false
var room_gravity_scale: float = 1.0

# Tracked active objects
var _props: Array[RigidBody2D] = []
var _trampolines: Array[Node2D] = []
var _fans: Array[Node2D] = []
var _bombs: Array[Dictionary] = []

# Active touch interactions
var _active_touches: Dictionary = {}   # touch_id -> {pos, tool, timer}
var _prop_grabs: Dictionary = {}       # touch_id -> {body, local_anchor, target}
var _feather_sprite: Sprite2D
var _magnet_active: bool = false
var _magnet_pos: Vector2 = Vector2.ZERO
var _magnet_sprite: Sprite2D
var _zerog_motes: Node2D
var _fx_layer: Node2D

# Cached assets
var _font: Font
var _tex_coin: Texture2D
var _tex_star: Texture2D
var _tex_sparkle: Texture2D
var _tex_droplet: Texture2D
var _tex_popcorn: Texture2D
var _tex_note: Texture2D
var _tex_paintball: Texture2D
var _tex_pie: Texture2D
var _tex_balloon: Texture2D
var _tex_beach_ball: Texture2D
var _tex_duck: Texture2D
var _tex_glove: Texture2D
var _tex_spring: Texture2D
var _tex_trampoline: Texture2D
var _tex_fan: Texture2D
var _tex_blade: Texture2D
var _tex_bomb: Texture2D
var _tex_anvil: Texture2D
var _tex_bubble: Texture2D

var _next_spawn_is_duck: bool = false
var _trampoline_combo: int = 0
var _trampoline_combo_timer: float = 0.0


func _ready() -> void:
	_font = load("res://assets/fonts/Outfit-Bold.ttf") as Font
	_tex_coin = load("res://assets/sprites/toys/coin.png")
	_tex_star = load("res://assets/sprites/toys/star_particle.png")
	_tex_sparkle = load("res://assets/sprites/toys/sparkle.png")
	_tex_droplet = load("res://assets/sprites/toys/droplet.png")
	_tex_popcorn = load("res://assets/sprites/toys/popcorn.png")
	_tex_note = load("res://assets/sprites/toys/music_note.png")
	_tex_paintball = load("res://assets/sprites/toys/paintball.png")
	_tex_pie = load("res://assets/sprites/toys/cream_pie.png")
	_tex_balloon = load("res://assets/sprites/toys/water_balloon.png")
	_tex_beach_ball = load("res://assets/sprites/toys/beach_ball.png")
	_tex_duck = load("res://assets/sprites/toys/rubber_duck.png")
	_tex_glove = load("res://assets/sprites/toys/boxing_glove.png")
	_tex_spring = load("res://assets/sprites/toys/spring_coil.png")
	_tex_trampoline = load("res://assets/sprites/toys/trampoline.png")
	_tex_fan = load("res://assets/sprites/toys/turbo_fan.png")
	_tex_blade = load("res://assets/sprites/toys/fan_blade.png")
	_tex_bomb = load("res://assets/sprites/toys/bouncy_bomb.png")
	_tex_anvil = load("res://assets/sprites/toys/plush_anvil.png")
	_tex_bubble = load("res://assets/sprites/toys/soap_bubble.png")

	_fx_layer = Node2D.new()
	_fx_layer.z_index = 40
	add_child(_fx_layer)

	_feather_sprite = Sprite2D.new()
	_feather_sprite.texture = load("res://assets/sprites/toys/feather.png")
	_feather_sprite.scale = Vector2(0.70, 0.70)
	_feather_sprite.visible = false
	_feather_sprite.z_index = 42
	add_child(_feather_sprite)

	_magnet_sprite = Sprite2D.new()
	_magnet_sprite.texture = load("res://assets/sprites/toys/magnet_vortex.png")
	_magnet_sprite.scale = Vector2(1.0, 1.0)
	_magnet_sprite.visible = false
	_magnet_sprite.z_index = 35
	add_child(_magnet_sprite)

	_zerog_motes = Node2D.new()
	_zerog_motes.visible = false
	_zerog_motes.z_index = 4
	for i in range(18):
		var m := Sprite2D.new()
		m.texture = _tex_sparkle
		var sc := randf_range(0.18, 0.42)
		m.scale = Vector2(sc, sc)
		m.modulate = Color(0.72, 0.88, 1.0, randf_range(0.35, 0.78))
		m.position = Vector2(randf_range(40, 680), randf_range(120, 1020))
		m.set_meta("vel", Vector2(randf_range(-18, 18), randf_range(-28, -8)))
		_zerog_motes.add_child(m)
	add_child(_zerog_motes)


func setup(p_buddy: BuddyRagdoll, p_decals: DecalCanvas, p_camera: CameraJuice) -> void:
	buddy = p_buddy
	decals = p_decals
	camera = p_camera
	buddy.heavy_impact.connect(_on_buddy_heavy_impact)
	buddy.soft_impact.connect(_on_buddy_soft_impact)
	buddy.tickled.connect(_on_buddy_tickled)
	buddy.ice_shattered.connect(_on_buddy_ice_shattered)
	buddy.bubble_popped.connect(_on_buddy_bubble_popped)


func set_active_toy(toy_id: String) -> void:
	if toy_id == "zerog":
		toggle_zero_g()
		return
	active_toy_id = toy_id
	_feather_sprite.visible = false
	_magnet_active = false
	_magnet_sprite.visible = false


func toggle_zero_g() -> void:
	zero_g_enabled = not zero_g_enabled
	_zerog_motes.visible = zero_g_enabled
	_apply_gravity_everywhere()
	AudioManager.play_sfx("boing" if zero_g_enabled else "ui_pop", -2.0, 80)
	if buddy != null:
		spawn_comic_popup("ZERO-G!" if zero_g_enabled else "GRAVITY!", buddy.get_center_pos() + Vector2(0, -110),
			Color(0.55, 0.72, 1.0) if zero_g_enabled else Color(1.0, 0.82, 0.25))
		if zero_g_enabled:
			buddy.apply_radial_impulse(buddy.get_center_pos() + Vector2(0, 140), 220.0, 500.0)
	zero_g_toggled.emit(zero_g_enabled)


func set_room_gravity(g_scale: float) -> void:
	room_gravity_scale = g_scale
	_apply_gravity_everywhere()


func _apply_gravity_everywhere() -> void:
	if buddy != null:
		buddy.set_environment_gravity(room_gravity_scale, zero_g_enabled)
	var gs := 0.0 if zero_g_enabled else room_gravity_scale
	for p in _props:
		if is_instance_valid(p):
			p.gravity_scale = gs


func clear_all_props() -> void:
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()
	_props.clear()
	for t in _trampolines:
		if is_instance_valid(t):
			t.queue_free()
	_trampolines.clear()
	for f in _fans:
		if is_instance_valid(f):
			f.queue_free()
	_fans.clear()
	_bombs.clear()
	_prop_grabs.clear()
	_magnet_active = false
	_magnet_sprite.visible = false


# =============================================================================
# MULTI-TOUCH INPUT ROUTING
# =============================================================================
func handle_touch_down(touch_id: int, world_pos: Vector2) -> void:
	if buddy != null:
		buddy.set_look_target(world_pos)
		if buddy.is_bubbled and world_pos.distance_to(buddy.get_center_pos()) < 155.0:
			buddy.pop_bubble()
			return

	_active_touches[touch_id] = {"pos": world_pos, "tool": active_toy_id, "timer": 0.0}

	match active_toy_id:
		"grab":
			if not buddy.try_grab_at(touch_id, world_pos):
				_try_grab_prop(touch_id, world_pos)
		"feather":
			_feather_sprite.visible = true
			_feather_sprite.position = world_pos
			buddy.apply_tickle_at(world_pos)
		"glove":
			_launch_spring_glove(world_pos)
		"trampoline":
			_place_trampoline(world_pos)
		"paintball":
			_fire_paintball(world_pos)
		"pie":
			_fire_cream_pie(world_pos)
		"balloon":
			_fire_water_balloon(world_pos)
		"confetti":
			_fire_confetti_cannon(world_pos)
		"balls":
			_spawn_ball_or_duck(world_pos)
		"fan":
			_place_turbo_fan(world_pos)
		"magnet":
			_magnet_active = true
			_magnet_pos = world_pos
			_magnet_sprite.position = world_pos
			_magnet_sprite.visible = true
			AudioManager.play_sfx("boing", -6.0, 150)
		"freeze":
			_fire_freeze_ray(world_pos)
		"bubble":
			_fire_bubble_gun(world_pos)
		"bomb":
			_spawn_popcorn_bomb(world_pos)
		"anvil":
			_drop_plush_anvil(world_pos)
		_:
			buddy.try_grab_at(touch_id, world_pos)


func handle_touch_drag(touch_id: int, world_pos: Vector2) -> void:
	if buddy != null:
		buddy.set_look_target(world_pos)
	if _active_touches.has(touch_id):
		_active_touches[touch_id]["pos"] = world_pos

	if buddy.is_grabbing(touch_id):
		buddy.move_grab(touch_id, world_pos)
		return
	if _prop_grabs.has(touch_id):
		_prop_grabs[touch_id]["target"] = world_pos
		return

	var tool := String(_active_touches.get(touch_id, {}).get("tool", active_toy_id))
	match tool:
		"feather":
			_feather_sprite.visible = true
			_feather_sprite.position = world_pos
			_feather_sprite.rotation = sin(Time.get_ticks_msec() * 0.025) * 0.35
			buddy.apply_tickle_at(world_pos)
		"magnet":
			_magnet_active = true
			_magnet_pos = world_pos
			_magnet_sprite.position = world_pos
			_magnet_sprite.visible = true
		"fan":
			# Dragging while placing aims the most recently placed fan!
			if not _fans.is_empty() and is_instance_valid(_fans[-1]):
				var fan: Node2D = _fans[-1]
				var dir := world_pos - fan.position
				if dir.length() > 28.0:
					fan.rotation = dir.angle()


func handle_touch_up(touch_id: int) -> void:
	var info: Dictionary = _active_touches.get(touch_id, {})
	_active_touches.erase(touch_id)

	if buddy.is_grabbing(touch_id):
		buddy.release_grab(touch_id)
	if _prop_grabs.has(touch_id):
		_prop_grabs.erase(touch_id)

	var tool := String(info.get("tool", ""))
	if tool == "feather":
		_feather_sprite.visible = false
	elif tool == "magnet" and _magnet_active:
		_release_magnet_fling()


# =============================================================================
# PHYSICS UPDATE FOR CONTINUOUS TOYS, ZONES & BOMBS
# =============================================================================
func _physics_process(delta: float) -> void:
	_prune_invalid_props()

	if _trampoline_combo_timer > 0.0:
		_trampoline_combo_timer -= delta
		if _trampoline_combo_timer <= 0.0:
			_trampoline_combo = 0

	# Hold-to-fire paintball blaster!
	for tid in _active_touches.keys():
		var tinfo: Dictionary = _active_touches[tid]
		if String(tinfo["tool"]) == "paintball":
			tinfo["timer"] = float(tinfo["timer"]) + delta
			if float(tinfo["timer"]) >= 0.14:
				tinfo["timer"] = 0.0
				_fire_paintball(Vector2(tinfo["pos"]))

	# Spring-dragged props
	for tid in _prop_grabs.keys():
		var g: Dictionary = _prop_grabs[tid]
		var body: RigidBody2D = g["body"]
		if not is_instance_valid(body):
			_prop_grabs.erase(tid)
			continue
		var diff := Vector2(g["target"]) - body.global_position
		body.apply_central_force((diff * 95.0 - body.linear_velocity * 12.0) * body.mass)

	# Gravity Magnet / Black Hole swirling vortex!
	if _magnet_active:
		_magnet_sprite.rotation += delta * 6.5
		var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.012) * 0.12
		_magnet_sprite.scale = Vector2(pulse, pulse)
		_apply_vortex_pull(_magnet_pos)

	# Placeable Turbo Fans wind tunnel!
	for fan in _fans:
		if not is_instance_valid(fan):
			continue
		var blade := fan.get_node_or_null("Blade") as Sprite2D
		if blade != null:
			blade.rotation += delta * 18.0
		_apply_fan_wind(fan)

	# Popcorn Bouncy Bombs ticking fuse!
	for i in range(_bombs.size() - 1, -1, -1):
		var b: Dictionary = _bombs[i]
		var body: RigidBody2D = b["body"]
		if not is_instance_valid(body):
			_bombs.remove_at(i)
			continue
		b["fuse"] = float(b["fuse"]) - delta
		b["tick_acc"] = float(b["tick_acc"]) + delta
		var tick_rate := 0.28 if float(b["fuse"]) > 0.7 else 0.13
		if float(b["tick_acc"]) >= tick_rate:
			b["tick_acc"] = 0.0
			AudioManager.play_sfx("tick", -4.0, 50)
			var sp := body.get_node_or_null("Sprite") as Sprite2D
			if sp != null:
				sp.scale = Vector2(0.68, 0.68) if sp.scale.x < 0.62 else Vector2(0.56, 0.56)
		if float(b["fuse"]) <= 0.0:
			var bpos := body.global_position
			_props.erase(body)
			body.queue_free()
			_bombs.remove_at(i)
			_detonate_popcorn_bomb(bpos)

	# Zero-G floating dust motes
	if _zerog_motes.visible:
		for child in _zerog_motes.get_children():
			var m := child as Sprite2D
			var vel: Vector2 = m.get_meta("vel")
			m.position += vel * delta
			if m.position.y < play_rect.position.y - 20.0:
				m.position.y = play_rect.position.y + play_rect.size.y + 10.0
				m.position.x = randf_range(play_rect.position.x + 20.0, play_rect.position.x + play_rect.size.x - 20.0)


func _prune_invalid_props() -> void:
	for i in range(_props.size() - 1, -1, -1):
		var p := _props[i]
		if not is_instance_valid(p):
			_props.remove_at(i)
		elif p.linear_velocity.length() > 2900.0:
			p.linear_velocity = p.linear_velocity.normalized() * 2900.0


func _register_prop(body: RigidBody2D) -> void:
	body.gravity_scale = 0.0 if zero_g_enabled else room_gravity_scale
	_props.append(body)
	while _props.size() > MAX_PROPS:
		var oldest: RigidBody2D = _props.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()


func _try_grab_prop(touch_id: int, world_pos: Vector2) -> bool:
	var best: RigidBody2D = null
	var best_d := 92.0
	for p in _props:
		if not is_instance_valid(p):
			continue
		var d := p.global_position.distance_to(world_pos)
		if d < best_d:
			best_d = d
			best = p
	if best == null:
		return false
	_prop_grabs[touch_id] = {"body": best, "target": world_pos}
	AudioManager.play_sfx("squeak", -5.0, 90)
	return true


# =============================================================================
# INDIVIDUAL TOY IMPLEMENTATIONS (ALL 16!)
# =============================================================================
func _launch_spring_glove(target_pos: Vector2) -> void:
	var from_left := target_pos.x < play_rect.get_center().x
	var start_pos := Vector2(play_rect.position.x - 40.0 if from_left else play_rect.position.x + play_rect.size.x + 40.0,
		clampf(target_pos.y, play_rect.position.y + 90.0, play_rect.position.y + play_rect.size.y - 90.0))

	var root := Node2D.new()
	root.position = start_pos
	root.rotation = (target_pos - start_pos).angle()
	root.z_index = 36
	_fx_layer.add_child(root)

	var spring := Sprite2D.new()
	spring.texture = _tex_spring
	spring.rotation = PI * 0.5
	spring.centered = true
	spring.position = Vector2(30, 0)
	spring.scale = Vector2(0.65, 0.25)
	root.add_child(spring)

	var glove := Sprite2D.new()
	glove.texture = _tex_glove
	glove.scale = Vector2(0.78, 0.78)
	glove.position = Vector2(40, 0)
	root.add_child(glove)

	var dist := start_pos.distance_to(target_pos)
	AudioManager.play_sfx("boing", -1.0, 80)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(glove, "position:x", dist, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(spring, "position:x", dist * 0.5, 0.13)
	tw.tween_property(spring, "scale:y", maxf(0.4, dist / 115.0), 0.13)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		var dir := (target_pos - start_pos).normalized()
		# Push Buddy + nearby props hard!
		if buddy != null and buddy.get_center_pos().distance_to(target_pos) < 260.0:
			buddy.apply_radial_impulse(target_pos - dir * 70.0, 1250.0, 340.0)
			camera.add_trauma(0.42)
			camera.trigger_hitstop(0.032)
			AudioManager.play_sfx("thud_heavy", 0.0, 60)
			spawn_comic_popup("POW!", target_pos, Color(1.0, 0.34, 0.24))
			spawn_star_burst(target_pos, 9)
			spawn_coin_fountain(target_pos, 4)
		for p in _props:
			if is_instance_valid(p) and p.global_position.distance_to(target_pos) < 220.0:
				p.apply_central_impulse(dir * 1100.0 * p.mass)
	)
	tw.tween_interval(0.10)
	tw.set_parallel(true)
	tw.tween_property(glove, "position:x", 20.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(spring, "position:x", 10.0, 0.18)
	tw.tween_property(spring, "scale:y", 0.15, 0.18)
	tw.set_parallel(false)
	tw.tween_callback(root.queue_free)


func _place_trampoline(world_pos: Vector2) -> void:
	var pad := StaticBody2D.new()
	pad.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 88.0, play_rect.position.x + play_rect.size.x - 88.0),
		clampf(world_pos.y, play_rect.position.y + 110.0, play_rect.position.y + play_rect.size.y - 36.0)
	)
	# Subtle playful angle toward center of room so bounces chain!
	var center_x := play_rect.get_center().x
	pad.rotation = clampf((center_x - pad.position.x) * -0.0012, -0.34, 0.34)
	pad.collision_layer = GameData.LAYER_TOYS
	pad.collision_mask = GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS
	pad.z_index = 15

	var mat := PhysicsMaterial.new()
	mat.bounce = 1.0
	mat.friction = 0.15
	pad.physics_material_override = mat

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(154, 34)
	col.shape = shape
	pad.add_child(col)

	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = _tex_trampoline
	sp.scale = Vector2(0.74, 0.74)
	pad.add_child(sp)

	# Area2D bounce booster zone (Layer 4: Zones!)
	var zone := Area2D.new()
	zone.collision_layer = GameData.LAYER_ZONES
	zone.collision_mask = GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS
	var zcol := CollisionShape2D.new()
	var zshape := RectangleShape2D.new()
	zshape.size = Vector2(160, 56)
	zcol.shape = zshape
	zcol.position = Vector2(0, -14)
	zone.add_child(zcol)
	pad.add_child(zone)

	var last_bounce_ms := [0]
	zone.body_entered.connect(func(body: Node) -> void:
		var now := Time.get_ticks_msec()
		if now - int(last_bounce_ms[0]) < 260:
			return
		last_bounce_ms[0] = now
		var up_dir := Vector2(0, -1).rotated(pad.rotation)
		if body is BuddyLimb:
			var limb := body as BuddyLimb
			limb.linear_velocity = up_dir * 1280.0 + Vector2(randf_range(-160, 160), 0)
			if buddy != null and buddy.torso != limb:
				buddy.torso.linear_velocity = up_dir * 1120.0 + Vector2(randf_range(-140, 140), 0)
			AudioManager.play_sfx("boing", -1.0, 90)
			_trampoline_combo += 1
			_trampoline_combo_timer = 2.6
			spawn_comic_popup("BOING!" if _trampoline_combo < 3 else "BOING x%d!" % _trampoline_combo,
				pad.global_position + Vector2(0, -48), Color(0.24, 0.84, 1.0))
			spawn_coin_fountain(pad.global_position + Vector2(0, -24), mini(2 + _trampoline_combo, 6))
		elif body is RigidBody2D:
			(body as RigidBody2D).linear_velocity = up_dir * 1180.0
			AudioManager.play_sfx("boing", -4.0, 90)
		var btw := pad.create_tween()
		sp.scale = Vector2(0.88, 0.56)
		btw.tween_property(sp, "scale", Vector2(0.74, 0.74), 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	)

	add_child(pad)
	_trampolines.append(pad)
	while _trampolines.size() > MAX_TRAMPOLINES:
		var old: Node2D = _trampolines.pop_front()
		if is_instance_valid(old):
			old.queue_free()

	AudioManager.play_sfx("ui_pop", -1.0, 50)
	sp.scale = Vector2(0.1, 0.1)
	create_tween().tween_property(sp, "scale", Vector2(0.74, 0.74), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _launch_origin_for(target_pos: Vector2) -> Vector2:
	# Launch from bottom center of playfield for natural slingshot feel
	return Vector2(play_rect.get_center().x + randf_range(-60, 60), play_rect.position.y + play_rect.size.y - 30.0)


func _fire_paintball(target_pos: Vector2) -> void:
	var origin := _launch_origin_for(target_pos)
	var color: Color = GameData.PAINT_COLORS[randi() % GameData.PAINT_COLORS.size()]
	var proj := _make_projectile(origin, target_pos, 1450.0, 18.0, 0.5, _tex_paintball, Vector2(0.45, 0.45), color)
	AudioManager.play_sfx("pop", -4.0, 45)
	proj.body_entered.connect(func(other: Node) -> void:
		if not is_instance_valid(proj):
			return
		var pos := proj.global_position
		decals.add_paint_splat(pos, color, 1.0)
		AudioManager.play_sfx("splat_paint", -2.0, 45)
		spawn_droplet_burst(pos, color, 8)
		if other is BuddyLimb:
			buddy.apply_splash_wet(3.2)
			spawn_comic_popup("SPLAT!", pos, color)
			spawn_coin_fountain(pos, 2)
		proj.queue_free()
	, CONNECT_ONE_SHOT)


func _fire_cream_pie(target_pos: Vector2) -> void:
	var origin := _launch_origin_for(target_pos)
	var proj := _make_projectile(origin, target_pos, 1240.0, 34.0, 1.4, _tex_pie, Vector2(0.68, 0.68), Color.WHITE)
	proj.angular_velocity = randf_range(-12.0, 12.0)
	AudioManager.play_sfx("boing", -6.0, 60)
	proj.body_entered.connect(func(other: Node) -> void:
		if not is_instance_valid(proj):
			return
		var pos := proj.global_position
		decals.add_cream_splat(pos)
		AudioManager.play_sfx("splat_pie", 0.0, 50)
		spawn_droplet_burst(pos, Color(1.0, 0.98, 0.92), 14)
		if other is BuddyLimb:
			buddy.apply_radial_impulse(pos, 520.0, 260.0)
			buddy.apply_splash_wet(4.2)
			camera.add_trauma(0.26)
			spawn_comic_popup("SPLAT!", pos, Color(1.0, 0.94, 0.82))
			spawn_coin_fountain(pos, 3)
		proj.queue_free()
	, CONNECT_ONE_SHOT)


func _fire_water_balloon(target_pos: Vector2) -> void:
	var origin := _launch_origin_for(target_pos)
	var proj := _make_projectile(origin, target_pos, 1320.0, 26.0, 1.1, _tex_balloon, Vector2(0.58, 0.58), Color.WHITE)
	AudioManager.play_sfx("pop", -3.0, 60)
	proj.body_entered.connect(func(other: Node) -> void:
		if not is_instance_valid(proj):
			return
		var pos := proj.global_position
		# Washes paint off nearby wall area!
		decals.wash_area(pos, 155.0)
		AudioManager.play_sfx("splash", 0.0, 55)
		spawn_droplet_burst(pos, Color(0.32, 0.84, 1.0), 16)
		if other is BuddyLimb:
			buddy.apply_radial_impulse(pos, 460.0, 250.0)
			buddy.apply_splash_wet(4.8)
			spawn_comic_popup("SPLASH!", pos, Color(0.28, 0.85, 1.0))
			spawn_coin_fountain(pos, 3)
		proj.queue_free()
	, CONNECT_ONE_SHOT)


func _make_projectile(origin: Vector2, target_pos: Vector2, speed: float, radius: float,
		proj_mass: float, tex: Texture2D, sc: Vector2, tint: Color) -> RigidBody2D:
	var body := RigidBody2D.new()
	body.position = origin
	body.mass = proj_mass
	body.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	body.contact_monitor = true
	body.max_contacts_reported = 3
	body.collision_layer = GameData.LAYER_TOYS
	body.collision_mask = GameData.LAYER_WALLS | GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS | GameData.LAYER_ZONES
	body.z_index = 26

	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = radius
	col.shape = sh
	body.add_child(col)

	var sp := Sprite2D.new()
	sp.texture = tex
	sp.scale = sc
	sp.modulate = tint
	body.add_child(sp)

	var dir := (target_pos - origin).normalized()
	if dir.length_squared() < 0.01:
		dir = Vector2(0, -1)
	body.linear_velocity = dir * speed
	add_child(body)

	# Auto-cleanup via child Timer so freeing body on impact frees Timer cleanly (zero lambda leaks!)
	var life_timer := Timer.new()
	life_timer.one_shot = true
	life_timer.wait_time = 2.8
	life_timer.autostart = true
	body.add_child(life_timer)
	life_timer.timeout.connect(body.queue_free)
	return body


func _fire_confetti_cannon(world_pos: Vector2) -> void:
	AudioManager.play_sfx("bomb_pop", -1.5, 80)
	AudioManager.play_sfx("giggle", -3.0, 180)
	camera.add_trauma(0.45)
	camera.trigger_hitstop(0.030)
	if buddy != null:
		buddy.apply_radial_impulse(world_pos, 1120.0, 460.0)
	for p in _props:
		if is_instance_valid(p):
			var d := p.global_position - world_pos
			if d.length() < 460.0:
				p.apply_central_impulse(d.normalized() * 980.0 * p.mass)
	spawn_comic_popup("PARTY!", world_pos, Color(1.0, 0.82, 0.18))
	spawn_confetti_burst(world_pos, 42)
	spawn_coin_fountain(world_pos, 5)


func _spawn_ball_or_duck(world_pos: Vector2) -> void:
	var is_duck := _next_spawn_is_duck
	_next_spawn_is_duck = not _next_spawn_is_duck

	var body := RigidBody2D.new()
	body.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 56.0, play_rect.position.x + play_rect.size.x - 56.0),
		clampf(world_pos.y, play_rect.position.y + 56.0, play_rect.position.y + play_rect.size.y - 56.0)
	)
	body.mass = 0.85 if is_duck else 1.25
	body.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	body.contact_monitor = true
	body.max_contacts_reported = 3
	body.collision_layer = GameData.LAYER_TOYS
	body.collision_mask = GameData.LAYER_WALLS | GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS | GameData.LAYER_ZONES
	body.z_index = 18

	var mat := PhysicsMaterial.new()
	mat.bounce = 0.72 if is_duck else 0.90
	mat.friction = 0.35 if is_duck else 0.20
	body.physics_material_override = mat

	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 36.0 if is_duck else 50.0
	col.shape = sh
	body.add_child(col)

	var sp := Sprite2D.new()
	sp.texture = _tex_duck if is_duck else _tex_beach_ball
	sp.scale = Vector2(0.56, 0.56) if is_duck else Vector2(0.62, 0.62)
	body.add_child(sp)

	body.linear_velocity = Vector2(randf_range(-240, 240), randf_range(-280, -80))
	body.angular_velocity = randf_range(-6.0, 6.0)

	body.body_entered.connect(func(_other: Node) -> void:
		if body.linear_velocity.length() > 180.0:
			AudioManager.play_sfx("squeak" if is_duck else "boing", -5.0, 110)
	)

	add_child(body)
	_register_prop(body)
	AudioManager.play_sfx("squeak" if is_duck else "pop", -2.0, 50)


func _place_turbo_fan(world_pos: Vector2) -> void:
	var fan := Node2D.new()
	fan.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 68.0, play_rect.position.x + play_rect.size.x - 68.0),
		clampf(world_pos.y, play_rect.position.y + 84.0, play_rect.position.y + play_rect.size.y - 64.0)
	)
	# Aim initially toward Buddy!
	if buddy != null:
		fan.rotation = (buddy.get_center_pos() - fan.position).angle()
	fan.z_index = 16

	var housing := Sprite2D.new()
	housing.texture = _tex_fan
	housing.scale = Vector2(0.56, 0.56)
	fan.add_child(housing)

	var blade := Sprite2D.new()
	blade.name = "Blade"
	blade.texture = _tex_blade
	blade.scale = Vector2(0.46, 0.46)
	blade.position = Vector2(-10, 0)
	fan.add_child(blade)

	# Animated wind stream lines
	for k in range(3):
		var streak := Sprite2D.new()
		streak.texture = _tex_sparkle
		streak.scale = Vector2(0.95, 0.16)
		streak.modulate = Color(0.84, 0.96, 1.0, 0.55)
		streak.position = Vector2(95 + k * 90, (k - 1) * 26)
		fan.add_child(streak)

	add_child(fan)
	_fans.append(fan)
	while _fans.size() > MAX_FANS:
		var old: Node2D = _fans.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	AudioManager.play_sfx("ui_pop", -1.0, 60)


func _apply_fan_wind(fan: Node2D) -> void:
	var fwd := Vector2(1, 0).rotated(fan.rotation)
	var right := Vector2(-fwd.y, fwd.x)
	var wind_range := 520.0
	var wind_half_w := 120.0

	if buddy != null:
		for limb: BuddyLimb in buddy.limbs.values():
			var rel := limb.global_position - fan.position
			var along := rel.dot(fwd)
			var across := absf(rel.dot(right))
			if along > 20.0 and along < wind_range and across < wind_half_w:
				var falloff := 1.0 - (along / wind_range) * 0.55
				limb.apply_central_force(fwd * 2600.0 * falloff * limb.mass)

	for p in _props:
		if not is_instance_valid(p):
			continue
		var rel := p.global_position - fan.position
		var along := rel.dot(fwd)
		var across := absf(rel.dot(right))
		if along > 20.0 and along < wind_range and across < wind_half_w:
			var falloff := 1.0 - (along / wind_range) * 0.55
			p.apply_central_force(fwd * 2900.0 * falloff * p.mass)


func _apply_vortex_pull(center: Vector2) -> void:
	var pull_radius := 640.0
	if buddy != null:
		for limb: BuddyLimb in buddy.limbs.values():
			var to_c := center - limb.global_position
			var dist := maxf(28.0, to_c.length())
			if dist < pull_radius:
				var dir := to_c / dist
				var tangent := Vector2(-dir.y, dir.x)
				var force := (dir * 2800.0 + tangent * 1550.0) * limb.mass
				limb.apply_central_force(force)
	for p in _props:
		if not is_instance_valid(p):
			continue
		var to_c := center - p.global_position
		var dist := maxf(28.0, to_c.length())
		if dist < pull_radius:
			var dir := to_c / dist
			var tangent := Vector2(-dir.y, dir.x)
			p.apply_central_force((dir * 3100.0 + tangent * 1750.0) * p.mass)


func _release_magnet_fling() -> void:
	_magnet_active = false
	_magnet_sprite.visible = false
	AudioManager.play_sfx("boing", 0.0, 70)
	camera.add_trauma(0.32)
	if buddy != null:
		buddy.apply_radial_impulse(_magnet_pos, 1080.0, 620.0)
	for p in _props:
		if is_instance_valid(p):
			var diff := p.global_position - _magnet_pos
			if diff.length() < 620.0:
				p.apply_central_impulse(diff.normalized() * 1150.0 * p.mass)
	spawn_comic_popup("WHOOSH!", _magnet_pos, Color(0.72, 0.48, 1.0))
	spawn_star_burst(_magnet_pos, 10)
	spawn_coin_fountain(_magnet_pos, 4)


func _fire_freeze_ray(world_pos: Vector2) -> void:
	var origin := _launch_origin_for(world_pos)
	var line := Line2D.new()
	line.width = 18.0
	line.default_color = Color(0.56, 0.94, 1.0, 0.92)
	line.add_point(origin)
	line.add_point(world_pos)
	line.z_index = 38
	_fx_layer.add_child(line)
	var tw := create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.28)
	tw.tween_callback(line.queue_free)

	spawn_droplet_burst(world_pos, Color(0.68, 0.95, 1.0), 12)
	if buddy != null and world_pos.distance_to(buddy.get_center_pos()) < 260.0:
		buddy.freeze_buddy(5.0)
		spawn_comic_popup("BRRR!", buddy.get_center_pos() + Vector2(0, -100), Color(0.54, 0.92, 1.0))
		spawn_coin_fountain(buddy.get_center_pos(), 3)
	else:
		AudioManager.play_sfx("ice_freeze", -3.0, 90)


func _fire_bubble_gun(world_pos: Vector2) -> void:
	if buddy != null and world_pos.distance_to(buddy.get_center_pos()) < 260.0:
		buddy.trap_in_bubble(7.5)
		spawn_comic_popup("FLOAT!", buddy.get_center_pos() + Vector2(0, -110), Color(0.62, 0.94, 1.0))
		return
	# Otherwise float a pretty ambient soap bubble upward that pops on tap
	var b := Sprite2D.new()
	b.texture = _tex_bubble
	b.position = world_pos
	var sc := randf_range(0.24, 0.42)
	b.scale = Vector2(0.05, 0.05)
	_fx_layer.add_child(b)
	AudioManager.play_sfx("pop", -4.0, 50)
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(sc, sc), 0.18).set_trans(Tween.TRANS_BACK)
	tw.set_parallel(true)
	tw.tween_property(b, "position", world_pos + Vector2(randf_range(-80, 80), -420.0), 2.2)
	tw.tween_property(b, "modulate:a", 0.0, 0.4).set_delay(1.8)
	tw.set_parallel(false)
	tw.tween_callback(b.queue_free)


func _spawn_popcorn_bomb(world_pos: Vector2) -> void:
	var body := RigidBody2D.new()
	body.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 48.0, play_rect.position.x + play_rect.size.x - 48.0),
		clampf(world_pos.y, play_rect.position.y + 48.0, play_rect.position.y + play_rect.size.y - 48.0)
	)
	body.mass = 1.6
	body.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	body.collision_layer = GameData.LAYER_TOYS
	body.collision_mask = GameData.LAYER_WALLS | GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS | GameData.LAYER_ZONES
	body.z_index = 22

	var mat := PhysicsMaterial.new()
	mat.bounce = 0.72
	mat.friction = 0.35
	body.physics_material_override = mat

	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 36.0
	col.shape = sh
	body.add_child(col)

	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = _tex_bomb
	sp.scale = Vector2(0.58, 0.58)
	body.add_child(sp)

	add_child(body)
	_register_prop(body)
	_bombs.append({"body": body, "fuse": 2.0, "tick_acc": 0.0})
	AudioManager.play_sfx("tick", -2.0, 50)


func _detonate_popcorn_bomb(pos: Vector2) -> void:
	AudioManager.play_sfx("bomb_pop", 1.0, 50)
	camera.add_trauma(0.70)
	camera.trigger_hitstop(0.038)
	if buddy != null:
		buddy.apply_radial_impulse(pos, 1550.0, 540.0)
	for p in _props:
		if is_instance_valid(p):
			var d := p.global_position - pos
			if d.length() < 540.0:
				p.apply_central_impulse(d.normalized() * 1350.0 * p.mass)

	spawn_comic_popup("POP!", pos, Color(1.0, 0.78, 0.16))
	spawn_popcorn_burst(pos, 22)
	spawn_coin_fountain(pos, 6)


func _drop_plush_anvil(world_pos: Vector2) -> void:
	var drop_x := clampf(world_pos.x, play_rect.position.x + 74.0, play_rect.position.x + play_rect.size.x - 74.0)
	var body := RigidBody2D.new()
	body.position = Vector2(drop_x, play_rect.position.y + 52.0)
	body.mass = 5.5
	body.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	body.contact_monitor = true
	body.max_contacts_reported = 3
	body.collision_layer = GameData.LAYER_TOYS
	body.collision_mask = GameData.LAYER_WALLS | GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS | GameData.LAYER_ZONES
	body.z_index = 24

	var mat := PhysicsMaterial.new()
	mat.bounce = 0.45
	mat.friction = 0.50
	body.physics_material_override = mat

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(114, 88)
	col.shape = sh
	body.add_child(col)

	var sp := Sprite2D.new()
	sp.texture = _tex_anvil
	sp.scale = Vector2(0.68, 0.68)
	body.add_child(sp)

	body.linear_velocity = Vector2(0, 420.0)
	AudioManager.play_sfx("whistle", -1.5, 120)

	var bonked := [false]
	body.body_entered.connect(func(other: Node) -> void:
		if bonked[0]:
			return
		bonked[0] = true
		var p := body.global_position
		AudioManager.play_sfx("thud_heavy", 1.0, 60)
		AudioManager.play_sfx("squeak", -3.0, 60)
		camera.add_trauma(0.62)
		camera.trigger_hitstop(0.036)
		spawn_comic_popup("BONK!", p + Vector2(0, -48), Color(1.0, 0.84, 0.22))
		spawn_star_burst(p, 10)
		if other is BuddyLimb:
			buddy.apply_radial_impulse(p, 980.0, 320.0)
			spawn_coin_fountain(p, 5)
	)

	add_child(body)
	_register_prop(body)


# =============================================================================
# JUICE: PARTICLES, COMIC POPUPS & MAGNETIC COIN FOUNTAIN
# =============================================================================
func _on_buddy_heavy_impact(pos: Vector2, speed: float) -> void:
	camera.add_trauma(clampf(speed / 1900.0, 0.22, 0.68))
	camera.trigger_hitstop(0.032)
	var words := ["BONK!", "BOING!", "POW!", "WHOA!"]
	spawn_comic_popup(words[randi() % words.size()], pos + Vector2(0, -32), Color(1.0, 0.86, 0.22))
	spawn_star_burst(pos, 7)
	spawn_coin_fountain(pos, clampi(int(speed / 320.0), 2, 6))


func _on_buddy_soft_impact(pos: Vector2, _speed: float) -> void:
	camera.add_trauma(0.10)
	spawn_coin_fountain(pos, 1)


func _on_buddy_tickled(pos: Vector2) -> void:
	spawn_music_notes(pos, 4)
	spawn_coin_fountain(pos, 2)


func _on_buddy_ice_shattered(pos: Vector2) -> void:
	camera.add_trauma(0.45)
	spawn_comic_popup("SHATTER!", pos + Vector2(0, -60), Color(0.58, 0.94, 1.0))
	spawn_droplet_burst(pos, Color(0.78, 0.96, 1.0), 18)
	spawn_coin_fountain(pos, 5)


func _on_buddy_bubble_popped(pos: Vector2) -> void:
	spawn_comic_popup("POP!", pos + Vector2(0, -60), Color(0.75, 0.94, 1.0))
	spawn_droplet_burst(pos, Color(0.84, 0.96, 1.0), 12)
	spawn_coin_fountain(pos, 3)


func spawn_comic_popup(text: String, world_pos: Vector2, color: Color) -> void:
	var holder := Node2D.new()
	holder.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 86.0, play_rect.position.x + play_rect.size.x - 86.0),
		clampf(world_pos.y, play_rect.position.y + 64.0, play_rect.position.y + play_rect.size.y - 64.0)
	)
	holder.rotation = randf_range(-0.18, 0.18)
	holder.scale = Vector2(0.2, 0.2)
	_fx_layer.add_child(holder)

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.custom_minimum_size = Vector2(240, 64)
	lbl.position = Vector2(-120, -32)
	if _font != null:
		lbl.add_theme_font_override(&"font", _font)
	lbl.add_theme_font_size_override(&"font_size", 40)
	lbl.add_theme_color_override(&"font_color", color)
	lbl.add_theme_color_override(&"font_outline_color", Color(0.16, 0.11, 0.19, 1.0))
	lbl.add_theme_constant_override(&"outline_size", 11)
	holder.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", Vector2(1.08, 1.08), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:y", holder.position.y - 54.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 0.0, 0.28).set_delay(0.42)
	tw.set_parallel(false)
	tw.tween_callback(holder.queue_free)


func spawn_coin_fountain(world_pos: Vector2, count: int) -> void:
	for i in range(count):
		var c := Sprite2D.new()
		c.texture = _tex_coin
		c.position = world_pos + Vector2(randf_range(-16, 16), randf_range(-16, 16))
		c.scale = Vector2(0.42, 0.42)
		_fx_layer.add_child(c)

		var arc_mid := c.position + Vector2(randf_range(-105, 105), randf_range(-135, -55))
		var tw := create_tween()
		tw.tween_property(c, "position", arc_mid, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.08 + float(i) * 0.04)
		tw.set_parallel(true)
		tw.tween_property(c, "position", coin_hud_target, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "scale", Vector2(0.22, 0.22), 0.36)
		tw.set_parallel(false)
		tw.tween_callback(func() -> void:
			SaveManager.add_coins(1)
			AudioManager.play_coin_pickup()
			c.queue_free()
		)


func spawn_star_burst(pos: Vector2, count: int) -> void:
	_spawn_radial_particles(pos, _tex_star, count, Color.WHITE, 120.0, 260.0, 0.45)


func spawn_droplet_burst(pos: Vector2, color: Color, count: int) -> void:
	_spawn_radial_particles(pos, _tex_droplet, count, color, 110.0, 290.0, 0.55)


func spawn_popcorn_burst(pos: Vector2, count: int) -> void:
	_spawn_radial_particles(pos, _tex_popcorn, count, Color.WHITE, 180.0, 420.0, 0.85)


func spawn_music_notes(pos: Vector2, count: int) -> void:
	for i in range(count):
		var n := Sprite2D.new()
		n.texture = _tex_note
		n.position = pos + Vector2(randf_range(-28, 28), randf_range(-20, 20))
		n.scale = Vector2(0.45, 0.45)
		n.modulate = GameData.PAINT_COLORS[randi() % GameData.PAINT_COLORS.size()]
		_fx_layer.add_child(n)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(n, "position", n.position + Vector2(randf_range(-55, 55), -110.0), 0.72).set_trans(Tween.TRANS_SINE)
		tw.tween_property(n, "modulate:a", 0.0, 0.30).set_delay(0.42)
		tw.set_parallel(false)
		tw.tween_callback(n.queue_free)


func spawn_confetti_burst(pos: Vector2, count: int) -> void:
	for i in range(count):
		var p := Sprite2D.new()
		p.texture = _tex_sparkle if (i % 4 == 0) else _tex_star
		p.position = pos
		var sc := randf_range(0.22, 0.46)
		p.scale = Vector2(sc, sc)
		p.modulate = GameData.PAINT_COLORS[randi() % GameData.PAINT_COLORS.size()]
		_fx_layer.add_child(p)
		var ang := randf() * TAU
		var dist := randf_range(120.0, 390.0)
		var apex := pos + Vector2(cos(ang) * dist, sin(ang) * dist - 60.0)
		var end_pos := apex + Vector2(randf_range(-60, 60), randf_range(180, 340))
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", apex, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", randf_range(-8.0, 8.0), 1.4)
		tw.set_parallel(false)
		tw.set_parallel(true)
		tw.tween_property(p, "position", end_pos, 1.05).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "modulate:a", 0.0, 0.35).set_delay(0.70)
		tw.set_parallel(false)
		tw.tween_callback(p.queue_free)


func _spawn_radial_particles(pos: Vector2, tex: Texture2D, count: int, tint: Color,
		min_d: float, max_d: float, dur: float) -> void:
	for i in range(count):
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.position = pos
		var sc := randf_range(0.32, 0.56)
		sp.scale = Vector2(sc, sc)
		sp.modulate = tint
		_fx_layer.add_child(sp)
		var ang := randf() * TAU
		var dist := randf_range(min_d, max_d)
		var dest := pos + Vector2(cos(ang) * dist, sin(ang) * dist + 40.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", dest, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", randf_range(-5.0, 5.0), dur)
		tw.tween_property(sp, "modulate:a", 0.0, dur * 0.45).set_delay(dur * 0.55)
		tw.set_parallel(false)
		tw.tween_callback(sp.queue_free)
