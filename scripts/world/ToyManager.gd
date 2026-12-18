class_name ToyManager
extends Node2D

## v1.1.0 Multi-Buddy (1–3 Buddies), Falling Treasure Piñata, Global Auto-Cleanup &
## Bulletproof Wood Chipper / Washer Engine.

const MAX_TRAMPOLINES := 2

var buddies: Array[BuddyRagdoll] = []
var decals: DecalCanvas
var camera: CameraJuice
var play_rect: Rect2 = Rect2(0, 0, 720, 1080)
var coin_hud_target: Vector2 = Vector2(110, 68)

var active_toy_id: String = "grab"
var room_gravity_scale: float = 1.0

var _props: Array[RigidBody2D] = []
var _trampolines: Array[Node2D] = []
var _bombs: Array[Dictionary] = []

# Machine state + strict FX tracking (prevents ANY frozen mini-Buddy from ever lingering!)
var _active_machine: Node2D = null
var _machine_type: String = ""
var _machine_busy: bool = false
var _machine_buddy: BuddyRagdoll = null
var _machine_cooldown: float = 0.0
var _machine_idle_timer: float = 0.0
var _chipper_fx_nodes: Array[Node] = []

# Falling Golden Treasure Gift Box (fun periodic surprise!)
var _treasure_box: Node2D = null
var _treasure_spawn_timer: float = 9.0
var _treasure_age: float = 0.0

# Active Tornado & handheld Buzzsaw state
var _active_tornado: Node2D = null
var _tornado_timer: float = 0.0
var _tornado_dir: float = 1.0
var _saw_sprite: Sprite2D
var _saw_hit_cooldown: float = 0.0

var _active_touches: Dictionary = {}
var _prop_grabs: Dictionary = {}
var _feather_sprite: Sprite2D
var _fx_layer: Node2D
var _flash_rect: ColorRect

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
var _tex_bomb: Texture2D
var _tex_anvil: Texture2D
var _tex_cork: Texture2D
var _tex_zap_bolt: Texture2D
var _tex_plunger: Texture2D
var _tex_rocket: Texture2D
var _tex_boom: Texture2D
var _tex_chipper: Texture2D
var _tex_washer_chassis: Texture2D
var _tex_washer_bg: Texture2D
var _tex_washer_glass: Texture2D
var _tex_fluff: Texture2D
var _tex_wood_chip: Texture2D
var _tex_pop_gun: Texture2D
var _tex_zapper_gun: Texture2D
var _tex_shockwave: Texture2D
var _tex_water_ring: Texture2D
var _tex_flame_puff: Texture2D
var _tex_smoke_puff: Texture2D
var _tex_flamethrower: Texture2D
var _tex_buzzsaw: Texture2D
var _tex_tornado: Texture2D
var _tex_treasure: Texture2D
var _tex_buddy_parts: Array[Texture2D] = []
var _tex_head_dizzy: Texture2D
var _tex_head_grabbed: Texture2D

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
	_tex_bomb = load("res://assets/sprites/toys/bouncy_bomb.png")
	_tex_anvil = load("res://assets/sprites/toys/plush_anvil.png")
	_tex_cork = load("res://assets/sprites/toys/cork.png")
	_tex_zap_bolt = load("res://assets/sprites/toys/zap_bolt.png")
	_tex_plunger = load("res://assets/sprites/toys/plunger.png")
	_tex_rocket = load("res://assets/sprites/toys/cartoon_rocket.png")
	_tex_boom = load("res://assets/sprites/toys/boom_cloud.png")
	_tex_chipper = load("res://assets/sprites/toys/wood_chipper.png")
	_tex_washer_chassis = load("res://assets/sprites/toys/washer_chassis.png")
	_tex_washer_bg = load("res://assets/sprites/toys/washer_drum_bg.png")
	_tex_washer_glass = load("res://assets/sprites/toys/washer_glass_fg.png")
	_tex_fluff = load("res://assets/sprites/toys/plush_fluff.png")
	_tex_wood_chip = load("res://assets/sprites/toys/wood_chip.png")
	_tex_pop_gun = load("res://assets/sprites/toys/pop_gun.png")
	_tex_zapper_gun = load("res://assets/sprites/toys/plasma_zapper.png")
	_tex_shockwave = load("res://assets/sprites/toys/shockwave_ring.png")
	_tex_water_ring = load("res://assets/sprites/toys/water_splash_ring.png")
	_tex_flame_puff = load("res://assets/sprites/toys/flame_puff.png")
	_tex_smoke_puff = load("res://assets/sprites/toys/smoke_puff.png")
	_tex_flamethrower = load("res://assets/sprites/toys/flamethrower.png")
	_tex_buzzsaw = load("res://assets/sprites/toys/buzzsaw.png")
	_tex_tornado = load("res://assets/sprites/toys/tornado.png")
	_tex_treasure = load("res://assets/sprites/toys/treasure_box.png")
	_tex_head_dizzy = load("res://assets/sprites/buddy/head_dizzy.png")
	_tex_head_grabbed = load("res://assets/sprites/buddy/head_grabbed.png")
	_tex_buddy_parts = [
		load("res://assets/sprites/buddy/head_dizzy.png"),
		load("res://assets/sprites/buddy/torso.png"),
		load("res://assets/sprites/buddy/lower_leg.png"),
		load("res://assets/sprites/buddy/lower_arm.png"),
		load("res://assets/sprites/buddy/upper_arm.png"),
	]

	_fx_layer = Node2D.new()
	_fx_layer.z_index = 40
	add_child(_fx_layer)

	var flash_cl := CanvasLayer.new()
	flash_cl.layer = 9
	add_child(flash_cl)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 0.94, 0.72, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_cl.add_child(_flash_rect)

	_feather_sprite = Sprite2D.new()
	_feather_sprite.texture = load("res://assets/sprites/toys/feather.png")
	_feather_sprite.scale = Vector2(0.72, 0.72)
	_feather_sprite.visible = false
	_feather_sprite.z_index = 42
	add_child(_feather_sprite)

	_saw_sprite = Sprite2D.new()
	_saw_sprite.texture = _tex_buzzsaw
	_saw_sprite.scale = Vector2(0.82, 0.82)
	_saw_sprite.visible = false
	_saw_sprite.z_index = 43
	add_child(_saw_sprite)


func setup(p_decals: DecalCanvas, p_camera: CameraJuice) -> void:
	decals = p_decals
	camera = p_camera
	SaveManager.ko_level_up.connect(_on_ko_level_up)
	SaveManager.mission_completed.connect(_on_mission_completed)


func register_buddy(b: BuddyRagdoll) -> void:
	if buddies.has(b):
		return
	buddies.append(b)
	b.heavy_impact.connect(_on_buddy_heavy_impact)
	b.soft_impact.connect(_on_buddy_soft_impact)
	b.tickled.connect(_on_buddy_tickled)
	b.ice_shattered.connect(_on_buddy_ice_shattered)
	b.bubble_popped.connect(_on_buddy_bubble_popped)
	b.ceiling_slammed.connect(_on_buddy_ceiling_slammed)


func unregister_buddy(b: BuddyRagdoll) -> void:
	if _machine_buddy == b:
		_abort_machine_fx()
	buddies.erase(b)


func _valid_buddies() -> Array[BuddyRagdoll]:
	var out: Array[BuddyRagdoll] = []
	for b in buddies:
		if is_instance_valid(b):
			out.append(b)
	return out


func _closest_visible_buddy(pos: Vector2) -> BuddyRagdoll:
	var best: BuddyRagdoll = null
	var best_d := 999999.0
	for b in _valid_buddies():
		if not b.visible:
			continue
		var d := b.get_center_pos().distance_to(pos)
		if d < best_d:
			best_d = d
			best = b
	return best


func _buddy_from_limb(limb: BuddyLimb) -> BuddyRagdoll:
	var p := limb.get_parent()
	if p is BuddyRagdoll:
		return p as BuddyRagdoll
	return null


func set_active_toy(toy_id: String) -> void:
	active_toy_id = toy_id
	_feather_sprite.visible = false
	_saw_sprite.visible = false


func set_room_gravity(g_scale: float) -> void:
	room_gravity_scale = g_scale
	for b in _valid_buddies():
		b.set_environment_gravity(room_gravity_scale, false)
	for p in _props:
		if is_instance_valid(p):
			p.gravity_scale = room_gravity_scale


func _abort_machine_fx() -> void:
	# Clean up EVERY stray mini-Buddy or sprayed part sprite immediately (fixes frozen mini-Buddy bug!)
	for n in _chipper_fx_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_chipper_fx_nodes.clear()
	if is_instance_valid(_machine_buddy):
		_machine_buddy.set_in_machine(false)
	_machine_buddy = null
	_machine_busy = false


func _track_chipper_fx(node: Node, max_life: float = 3.0) -> void:
	_chipper_fx_nodes.append(node)
	# Fail-safe self-destruct timer so NO mini-Buddy piece can EVER remain stuck on screen!
	var tmr := Timer.new()
	tmr.one_shot = true
	tmr.wait_time = max_life
	tmr.autostart = true
	node.add_child(tmr)
	tmr.timeout.connect(func() -> void:
		_chipper_fx_nodes.erase(node)
		if is_instance_valid(node):
			node.queue_free()
	)


func clear_all_props() -> void:
	_abort_machine_fx()
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()
	_props.clear()
	for t in _trampolines:
		if is_instance_valid(t):
			t.queue_free()
	_trampolines.clear()
	if is_instance_valid(_active_machine):
		_active_machine.queue_free()
	_active_machine = null
	_machine_type = ""
	if is_instance_valid(_active_tornado):
		_active_tornado.queue_free()
	_active_tornado = null
	_tornado_timer = 0.0
	if is_instance_valid(_treasure_box):
		_treasure_box.queue_free()
	_treasure_box = null
	for b in _valid_buddies():
		b.set_in_machine(false)
	_bombs.clear()
	_prop_grabs.clear()


func _screen_flash(col: Color, duration: float = 0.22) -> void:
	if _flash_rect == null:
		return
	_flash_rect.color = col
	var tw := _flash_rect.create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _spawn_shockwave(pos: Vector2, tint: Color, max_scale: float = 3.2, dur: float = 0.34) -> void:
	var sw := Sprite2D.new()
	sw.texture = _tex_shockwave
	sw.position = pos
	sw.scale = Vector2(0.18, 0.18)
	sw.modulate = tint
	sw.z_index = 39
	_fx_layer.add_child(sw)
	var tw := sw.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sw, "scale", Vector2(max_scale, max_scale), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sw, "modulate:a", 0.0, dur)
	tw.set_parallel(false)
	tw.tween_callback(sw.queue_free)


# =============================================================================
# FALLING GOLDEN TREASURE GIFT BOX / PIÑATA SURPRISE!
# =============================================================================
func _process_treasure_box(delta: float) -> void:
	if is_instance_valid(_treasure_box):
		_treasure_age += delta
		# Gentle parachuting sway downward
		_treasure_box.position.y += 58.0 * delta
		_treasure_box.position.x += sin(_treasure_age * 3.4) * 52.0 * delta
		_treasure_box.rotation = sin(_treasure_age * 3.4) * 0.14
		# Keep inside room bounds
		var max_y := play_rect.position.y + play_rect.size.y - 72.0
		if _treasure_box.position.y > max_y:
			_treasure_box.position.y = max_y

		# If ANY flying Buddy slams into the Treasure Box -> SMASH IT OPEN!!
		for b in _valid_buddies():
			if b.visible and b.get_center_pos().distance_to(_treasure_box.position) < 115.0:
				if b.torso.linear_velocity.length() > 380.0:
					_smash_treasure_box()
					return

		if _treasure_age >= GameData.TREASURE_LIFETIME_SEC:
			var old := _treasure_box
			_treasure_box = null
			var tw := old.create_tween()
			tw.set_parallel(true)
			tw.tween_property(old, "scale", Vector2(0.05, 0.05), 0.25)
			tw.tween_property(old, "modulate:a", 0.0, 0.25)
			tw.set_parallel(false)
			tw.tween_callback(old.queue_free)
	else:
		_treasure_spawn_timer -= delta
		if _treasure_spawn_timer <= 0.0:
			_treasure_spawn_timer = randf_range(16.0, 22.0)
			_spawn_treasure_box()


func _spawn_treasure_box() -> void:
	if is_instance_valid(_treasure_box):
		return
	var box := Node2D.new()
	box.position = Vector2(
		randf_range(play_rect.position.x + 110.0, play_rect.position.x + play_rect.size.x - 110.0),
		play_rect.position.y + 72.0
	)
	box.z_index = 32
	var sp := Sprite2D.new()
	sp.texture = _tex_treasure
	sp.scale = Vector2(0.62, 0.62)
	box.add_child(sp)
	add_child(box)
	_treasure_box = box
	_treasure_age = 0.0
	box.scale = Vector2(0.1, 0.1)
	box.create_tween().tween_property(box, "scale", Vector2(1.0, 1.0), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_sfx("ui_pop", -1.0, 60)


func _check_treasure_hit(pos: Vector2, radius: float = 120.0) -> bool:
	if is_instance_valid(_treasure_box) and _treasure_box.position.distance_to(pos) <= radius:
		_smash_treasure_box()
		return true
	return false


func _smash_treasure_box() -> void:
	if not is_instance_valid(_treasure_box):
		return
	var pos := _treasure_box.position
	_treasure_box.queue_free()
	_treasure_box = null

	AudioManager.play_sfx("unlock", 1.5, 40)
	AudioManager.play_sfx("bomb_pop", 0.5, 40)
	camera.add_trauma(0.42)
	_spawn_shockwave(pos, Color(1.0, 0.88, 0.25, 0.95), 2.4, 0.30)
	spawn_confetti_burst(pos, 36)
	spawn_star_burst(pos, 14)
	spawn_comic_popup("TREASURE! +35c", pos + Vector2(0, -40), Color(1.0, 0.88, 0.18))
	SaveManager.add_coins(27)
	spawn_coin_fountain(pos, 8)
	SaveManager.add_ko_damage(22.0)


# =============================================================================
# MULTI-TOUCH INPUT ROUTING (WORKS ACROSS ALL 1–3 BUDDIES + TREASURE BOX!)
# =============================================================================
func handle_touch_down(touch_id: int, world_pos: Vector2) -> void:
	for b in _valid_buddies():
		b.set_look_target(world_pos)

	# Tapping a floating Treasure Box directly pops it open with ANY tool!
	if _check_treasure_hit(world_pos, 96.0):
		return

	_active_touches[touch_id] = {"pos": world_pos, "tool": active_toy_id, "timer": 0.0}

	match active_toy_id:
		"grab":
			var grabbed := false
			# Try closest Buddy first so multi-touch can grab 2 different Buddies simultaneously!
			var sorted := _valid_buddies()
			sorted.sort_custom(func(a: BuddyRagdoll, b: BuddyRagdoll) -> bool:
				return a.get_center_pos().distance_to(world_pos) < b.get_center_pos().distance_to(world_pos)
			)
			for b in sorted:
				if b.visible and b.try_grab_at(touch_id, world_pos):
					grabbed = true
					break
			if not grabbed:
				_try_grab_prop(touch_id, world_pos)
		"feather":
			_feather_sprite.visible = true
			_feather_sprite.position = world_pos
			for b in _valid_buddies():
				if b.visible:
					b.apply_tickle_at(world_pos)
		"glove":
			_launch_spring_glove(world_pos)
		"popgun":
			_fire_pop_cork(world_pos)
		"trampoline":
			_place_trampoline(world_pos)
		"paintball":
			_fire_targeted_paintball(world_pos)
		"pie":
			_fire_targeted_cream_pie(world_pos)
		"balloon":
			_fire_targeted_water_balloon(world_pos)
		"zapper":
			_fire_plasma_zapper(world_pos)
		"plunger":
			_fire_plunger_shot(world_pos)
		"bazooka":
			_fire_cartoon_rocket(world_pos)
		"bomb":
			_spawn_mega_bomb(world_pos)
		"anvil":
			_drop_plush_anvil(world_pos)
		"chipper":
			_spawn_machine("chipper", world_pos)
		"mixer":
			_spawn_machine("mixer", world_pos)
		"freeze":
			_fire_freeze_ray(world_pos)
		"balls":
			_spawn_ball_or_duck(world_pos)
		"flame":
			_fire_flamethrower_burst(world_pos)
		"saw":
			_saw_sprite.visible = true
			_saw_sprite.position = world_pos
			_apply_buzzsaw_at(world_pos)
		"laser":
			_fire_orbital_mega_laser(world_pos)
		"tornado":
			_spawn_tornado(world_pos)
		_:
			var cb := _closest_visible_buddy(world_pos)
			if cb != null:
				cb.try_grab_at(touch_id, world_pos)


func handle_touch_drag(touch_id: int, world_pos: Vector2) -> void:
	for b in _valid_buddies():
		b.set_look_target(world_pos)
	if _active_touches.has(touch_id):
		_active_touches[touch_id]["pos"] = world_pos

	for b in _valid_buddies():
		if b.is_grabbing(touch_id):
			b.move_grab(touch_id, world_pos)
			return
	if _prop_grabs.has(touch_id):
		_prop_grabs[touch_id]["target"] = world_pos
		return

	var tool := String(_active_touches.get(touch_id, {}).get("tool", active_toy_id))
	if tool == "feather":
		_feather_sprite.visible = true
		_feather_sprite.position = world_pos
		_feather_sprite.rotation = sin(Time.get_ticks_msec() * 0.025) * 0.35
		for b in _valid_buddies():
			if b.visible:
				b.apply_tickle_at(world_pos)
	elif tool == "saw":
		_saw_sprite.visible = true
		_saw_sprite.position = world_pos


func handle_touch_up(touch_id: int) -> void:
	var info: Dictionary = _active_touches.get(touch_id, {})
	_active_touches.erase(touch_id)

	for b in _valid_buddies():
		if b.is_grabbing(touch_id):
			b.release_grab(touch_id)
	if _prop_grabs.has(touch_id):
		_prop_grabs.erase(touch_id)

	var tool := String(info.get("tool", ""))
	if tool == "feather":
		_feather_sprite.visible = false
	elif tool == "saw":
		_saw_sprite.visible = false


# =============================================================================
# PHYSICS UPDATE: RAPID FIRE, TREASURE, BUZZSAW, TORNADO, MACHINES, BOMBS
# =============================================================================
func _physics_process(delta: float) -> void:
	_prune_invalid_props()
	_process_treasure_box(delta)

	if _trampoline_combo_timer > 0.0:
		_trampoline_combo_timer -= delta
		if _trampoline_combo_timer <= 0.0:
			_trampoline_combo = 0
	if _machine_cooldown > 0.0:
		_machine_cooldown -= delta
	if _saw_hit_cooldown > 0.0:
		_saw_hit_cooldown -= delta

	for tid in _active_touches.keys():
		var tinfo: Dictionary = _active_touches[tid]
		var tool := String(tinfo["tool"])
		if tool == "paintball" or tool == "popgun" or tool == "flame":
			tinfo["timer"] = float(tinfo["timer"]) + delta
			var rate := 0.14 if tool == "paintball" else (0.15 if tool == "popgun" else 0.12)
			if float(tinfo["timer"]) >= rate:
				tinfo["timer"] = 0.0
				if tool == "paintball":
					_fire_targeted_paintball(Vector2(tinfo["pos"]))
				elif tool == "popgun":
					_fire_pop_cork(Vector2(tinfo["pos"]))
				else:
					_fire_flamethrower_burst(Vector2(tinfo["pos"]))
		elif tool == "saw" and _saw_sprite.visible:
			_saw_sprite.rotation += delta * 26.0
			_saw_sprite.position = Vector2(tinfo["pos"])
			_apply_buzzsaw_at(Vector2(tinfo["pos"]))

	for tid in _prop_grabs.keys():
		var g: Dictionary = _prop_grabs[tid]
		var body: RigidBody2D = g["body"]
		if not is_instance_valid(body):
			_prop_grabs.erase(tid)
			continue
		var diff := Vector2(g["target"]) - body.global_position
		body.apply_central_force((diff * 95.0 - body.linear_velocity * 12.0) * body.mass)

	if is_instance_valid(_active_tornado):
		_process_tornado(delta)

	# Machine suction (pulls nearest visible Buddy in!) & global idle auto-despawn (8s)
	if is_instance_valid(_active_machine) and not _machine_busy:
		_machine_idle_timer += delta
		if _machine_idle_timer >= GameData.MACHINE_IDLE_LIFETIME_SEC:
			_despawn_active_machine()
		elif _machine_cooldown <= 0.0:
			var intake_pos := _active_machine.global_position + (Vector2(0, -76) if _machine_type == "chipper" else Vector2(0, 12))
			var target_b := _closest_visible_buddy(intake_pos)
			if target_b != null:
				var dist := target_b.get_center_pos().distance_to(intake_pos)
				if dist < 265.0:
					var dir := (intake_pos - target_b.get_center_pos()).normalized()
					target_b.torso.apply_central_force(dir * 2900.0 * target_b.torso.mass)
				if dist < 110.0:
					_run_machine_sequence(_active_machine, _machine_type, target_b)

	# Ticking Mega Bombs
	for i in range(_bombs.size() - 1, -1, -1):
		var b: Dictionary = _bombs[i]
		var body: RigidBody2D = b["body"]
		if not is_instance_valid(body):
			_bombs.remove_at(i)
			continue
		b["fuse"] = float(b["fuse"]) - delta
		b["tick_acc"] = float(b["tick_acc"]) + delta
		var tick_rate := 0.22 if float(b["fuse"]) > 0.55 else 0.09
		if float(b["tick_acc"]) >= tick_rate:
			b["tick_acc"] = 0.0
			AudioManager.play_sfx("tick", -2.0, 45)
			var sp := body.get_node_or_null("Sprite") as Sprite2D
			if sp != null:
				var big := sp.scale.x < 0.72
				sp.scale = Vector2(0.84, 0.84) if big else Vector2(0.64, 0.64)
				sp.modulate = Color(1.35, 0.65, 0.45) if big else Color.WHITE
		if float(b["fuse"]) <= 0.0:
			var bpos := body.global_position
			_props.erase(body)
			body.queue_free()
			_bombs.remove_at(i)
			_detonate_mega_bomb(bpos)


func _prune_invalid_props() -> void:
	for i in range(_props.size() - 1, -1, -1):
		var p := _props[i]
		if not is_instance_valid(p):
			_props.remove_at(i)
		elif p.linear_velocity.length() > 3000.0:
			p.linear_velocity = p.linear_velocity.normalized() * 3000.0


func _register_prop(body: RigidBody2D, lifetime: float = GameData.PROP_LIFETIME_SEC) -> void:
	body.gravity_scale = room_gravity_scale
	_props.append(body)
	while _props.size() > GameData.MAX_PROPS:
		var oldest: RigidBody2D = _props.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()

	if lifetime > 0.0:
		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = lifetime
		timer.autostart = true
		body.add_child(timer)
		timer.timeout.connect(func() -> void:
			if not is_instance_valid(body):
				return
			var tw := body.create_tween()
			tw.set_parallel(true)
			tw.tween_property(body, "scale", Vector2(0.05, 0.05), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_property(body, "modulate:a", 0.0, 0.22)
			tw.set_parallel(false)
			tw.tween_callback(body.queue_free)
		)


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
# MULTI-BUDDY HIT & BLAST HELPERS (WITH DOUBLE / TRIPLE BONK CELEBRATIONS!)
# =============================================================================
func _blast_buddies(origin: Vector2, launch_speed: float, upward_boost: float = 0.0, max_radius: float = 540.0) -> Array[BuddyRagdoll]:
	_check_treasure_hit(origin, max_radius * 0.55)
	var hit_list: Array[BuddyRagdoll] = []
	for b in _valid_buddies():
		if not b.visible:
			continue
		var dist_c := b.get_center_pos().distance_to(origin)
		if dist_c > max_radius:
			continue
		var falloff := clampf(1.0 - (dist_c / max_radius) * 0.45, 0.55, 1.0)
		var base_dir := (b.get_center_pos() - origin).normalized()
		if base_dir.length_squared() < 0.01:
			base_dir = Vector2(randf_range(-0.4, 0.4), -1.0).normalized()
		for limb: BuddyLimb in b.limbs.values():
			var vel := base_dir * launch_speed * falloff + Vector2(randf_range(-220, 220), -upward_boost * falloff)
			limb.linear_velocity = vel
			limb.angular_velocity = randf_range(-24.0, 24.0)
			limb.trigger_squash(0.34)
		if b.is_frozen:
			b.unfreeze(true)
		else:
			b.set_expression(BuddyRagdoll.ExpressionState.DIZZY, 2.2)
		hit_list.append(b)
	_celebrate_multi_hit(hit_list.size(), origin)
	return hit_list


func _hit_buddies_near(hit_pos: Vector2, radius: float, impulse_strength: float, ko_dmg: float,
		push_dir: Vector2 = Vector2.ZERO) -> Array[BuddyRagdoll]:
	_check_treasure_hit(hit_pos, radius)
	var hit_list: Array[BuddyRagdoll] = []
	for b in _valid_buddies():
		if not b.visible:
			continue
		var hit := false
		for limb: BuddyLimb in b.limbs.values():
			if limb.global_position.distance_to(hit_pos) <= radius:
				hit = true
				break
		if not hit and b.get_center_pos().distance_to(hit_pos) <= radius * 1.15:
			hit = true
		if hit:
			var origin := hit_pos - push_dir * 70.0 if push_dir.length_squared() > 0.01 else hit_pos
			b.apply_radial_impulse(origin, impulse_strength, radius * 2.2)
			SaveManager.add_ko_damage(ko_dmg)
			hit_list.append(b)

	for p in _props:
		if is_instance_valid(p) and p.global_position.distance_to(hit_pos) < radius * 1.6:
			var d := (p.global_position - hit_pos)
			var dir := push_dir if (push_dir.length_squared() > 0.01) else (d.normalized() if d.length() > 1.0 else Vector2(0, -1))
			p.apply_central_impulse(dir * impulse_strength * 0.85 * p.mass)

	_celebrate_multi_hit(hit_list.size(), hit_pos)
	return hit_list


func _celebrate_multi_hit(count: int, pos: Vector2) -> void:
	if count >= 3:
		spawn_comic_popup("TRIPLE BONK!!", pos + Vector2(0, -105), Color(1.0, 0.90, 0.16))
		spawn_coin_fountain(pos, 6)
	elif count == 2:
		spawn_comic_popup("DOUBLE BONK!", pos + Vector2(0, -98), Color(1.0, 0.84, 0.24))
		spawn_coin_fountain(pos, 3)


func _spawn_targeted_flight(tex: Texture2D, target_pos: Vector2, sc: Vector2, tint: Color,
		flight_time: float, spin_rad: float, on_arrive: Callable) -> void:
	var from_left := target_pos.x >= play_rect.get_center().x
	var start_pos := Vector2(
		play_rect.position.x + (36.0 if from_left else play_rect.size.x - 36.0),
		clampf(target_pos.y + 110.0, play_rect.position.y + 70.0, play_rect.position.y + play_rect.size.y - 70.0)
	)
	var ring := Sprite2D.new()
	ring.texture = _tex_sparkle
	ring.position = target_pos
	ring.scale = Vector2(0.65, 0.65)
	ring.modulate = Color(tint.r, tint.g, tint.b, 0.85)
	_fx_layer.add_child(ring)
	var rtw := ring.create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring, "scale", Vector2(0.12, 0.12), flight_time)
	rtw.tween_property(ring, "modulate:a", 0.0, flight_time)
	rtw.set_parallel(false)
	rtw.tween_callback(ring.queue_free)

	var proj := Sprite2D.new()
	proj.texture = tex
	proj.position = start_pos
	proj.scale = sc
	proj.modulate = tint
	proj.rotation = (target_pos - start_pos).angle()
	proj.z_index = 36
	_fx_layer.add_child(proj)

	var tw := proj.create_tween()
	tw.set_parallel(true)
	tw.tween_property(proj, "position", target_pos, flight_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if absf(spin_rad) > 0.01:
		tw.tween_property(proj, "rotation", proj.rotation + spin_rad, flight_time)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		proj.queue_free()
		on_arrive.call(start_pos)
	)


func _show_muzzle_gun(tex: Texture2D, target_pos: Vector2) -> void:
	var from_left := target_pos.x >= play_rect.get_center().x
	var pos := Vector2(
		play_rect.position.x + (54.0 if from_left else play_rect.size.x - 54.0),
		clampf(target_pos.y + 80.0, play_rect.position.y + 90.0, play_rect.position.y + play_rect.size.y - 90.0)
	)
	var gun := Sprite2D.new()
	gun.texture = tex
	gun.position = pos
	gun.scale = Vector2(0.76, 0.76)
	var ang := (target_pos - pos).angle()
	gun.rotation = ang
	if not from_left:
		gun.flip_v = true
	gun.z_index = 41
	_fx_layer.add_child(gun)

	var recoil := -Vector2.from_angle(ang) * 26.0
	var tw := gun.create_tween()
	tw.tween_property(gun, "position", pos + recoil, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(gun, "position", pos, 0.08)
	tw.tween_property(gun, "modulate:a", 0.0, 0.14)
	tw.tween_callback(gun.queue_free)


# =============================================================================
# TAB 1: PUNCH, POP GUN, TICKLE, MEGA TRAMPOLINE
# =============================================================================
func _launch_spring_glove(target_pos: Vector2) -> void:
	var from_left := target_pos.x < play_rect.get_center().x
	var start_pos := Vector2(play_rect.position.x - 40.0 if from_left else play_rect.position.x + play_rect.size.x + 40.0,
		clampf(target_pos.y, play_rect.position.y + 80.0, play_rect.position.y + play_rect.size.y - 80.0))

	var root := Node2D.new()
	root.position = start_pos
	root.rotation = (target_pos - start_pos).angle()
	root.z_index = 36
	_fx_layer.add_child(root)

	var spring := Sprite2D.new()
	spring.texture = _tex_spring
	spring.rotation = PI * 0.5
	spring.position = Vector2(30, 0)
	spring.scale = Vector2(0.65, 0.25)
	root.add_child(spring)

	var glove := Sprite2D.new()
	glove.texture = _tex_glove
	glove.scale = Vector2(0.84, 0.84)
	glove.position = Vector2(40, 0)
	root.add_child(glove)

	var dist := start_pos.distance_to(target_pos)
	AudioManager.play_sfx("boing", -1.0, 80)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(glove, "position:x", dist, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(spring, "position:x", dist * 0.5, 0.12)
	tw.tween_property(spring, "scale:y", maxf(0.4, dist / 115.0), 0.12)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		var dir := (target_pos - start_pos).normalized()
		if not _hit_buddies_near(target_pos, 195.0, 1420.0, 18.0, dir).is_empty():
			camera.add_trauma(0.48)
			camera.trigger_hitstop(0.034)
			AudioManager.play_sfx("thud_heavy", 0.5, 60)
			SaveManager.record_mission_event("hit")
			spawn_comic_popup("POW!", target_pos, Color(1.0, 0.32, 0.22))
			spawn_star_burst(target_pos, 10)
			spawn_coin_fountain(target_pos, 4)
	)
	tw.tween_interval(0.10)
	tw.set_parallel(true)
	tw.tween_property(glove, "position:x", 20.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(spring, "position:x", 10.0, 0.17)
	tw.tween_property(spring, "scale:y", 0.15, 0.17)
	tw.set_parallel(false)
	tw.tween_callback(root.queue_free)


func _fire_pop_cork(target_pos: Vector2) -> void:
	AudioManager.play_sfx("pop_gun", 0.0, 50)
	_show_muzzle_gun(_tex_pop_gun, target_pos)
	_spawn_targeted_flight(_tex_cork, target_pos, Vector2(0.68, 0.68), Color.WHITE, 0.11, 8.0, func(start_pos: Vector2) -> void:
		var dir := (target_pos - start_pos).normalized()
		spawn_star_burst(target_pos, 6)
		if not _hit_buddies_near(target_pos, 160.0, 880.0, 11.0, dir).is_empty():
			camera.add_trauma(0.24)
			AudioManager.play_sfx("thud_med", -1.0, 55)
			SaveManager.record_mission_event("hit")
			spawn_comic_popup("POP!", target_pos, Color(1.0, 0.84, 0.24))
			spawn_coin_fountain(target_pos, 2)
	)


func _place_trampoline(world_pos: Vector2) -> void:
	var pad := StaticBody2D.new()
	pad.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 88.0, play_rect.position.x + play_rect.size.x - 88.0),
		clampf(world_pos.y, play_rect.position.y + 130.0, play_rect.position.y + play_rect.size.y - 36.0)
	)
	var center_x := play_rect.get_center().x
	pad.rotation = clampf((center_x - pad.position.x) * -0.0011, -0.30, 0.30)
	pad.collision_layer = GameData.LAYER_TOYS
	pad.collision_mask = GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS
	pad.z_index = 15

	var mat := PhysicsMaterial.new()
	mat.bounce = 1.0
	mat.friction = 0.15
	pad.physics_material_override = mat

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(166, 36)
	col.shape = shape
	pad.add_child(col)

	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = _tex_trampoline
	sp.scale = Vector2(0.78, 0.78)
	pad.add_child(sp)

	var zone := Area2D.new()
	zone.collision_layer = GameData.LAYER_ZONES
	zone.collision_mask = GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS
	var zcol := CollisionShape2D.new()
	var zshape := RectangleShape2D.new()
	zshape.size = Vector2(174, 66)
	zcol.shape = zshape
	zcol.position = Vector2(0, -18)
	zone.add_child(zcol)
	pad.add_child(zone)

	var despawn_pad := func() -> void:
		if not is_instance_valid(pad):
			return
		_trampolines.erase(pad)
		var dtw := pad.create_tween()
		dtw.set_parallel(true)
		dtw.tween_property(pad, "scale", Vector2(0.05, 0.05), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		dtw.tween_property(pad, "modulate:a", 0.0, 0.22)
		dtw.set_parallel(false)
		dtw.tween_callback(pad.queue_free)

	var last_bounce_ms := [0]
	var bounce_uses := [0]
	zone.body_entered.connect(func(body: Node) -> void:
		var now := Time.get_ticks_msec()
		if now - int(last_bounce_ms[0]) < 240:
			return
		last_bounce_ms[0] = now
		var up_dir := Vector2(0, -1).rotated(pad.rotation)
		if body is BuddyLimb:
			var b := _buddy_from_limb(body as BuddyLimb)
			if b != null:
				var horiz := randf_range(-260.0, 260.0)
				for l: BuddyLimb in b.limbs.values():
					l.linear_velocity = up_dir * 2280.0 + Vector2(horiz, 0.0)
					l.angular_velocity = randf_range(-14.0, 14.0)
					l.trigger_squash(0.28)
				b.set_expression(BuddyRagdoll.ExpressionState.FLYING, 1.4)
			AudioManager.play_sfx("boing", 1.5, 80)
			AudioManager.play_voice("big_hurt", false, 850)
			camera.add_trauma(0.32)
			SaveManager.add_ko_damage(12.0)
			_trampoline_combo += 1
			_trampoline_combo_timer = 3.0
			_spawn_shockwave(pad.global_position, Color(0.32, 0.90, 1.0, 0.85), 1.6, 0.24)
			spawn_star_burst(pad.global_position + Vector2(0, -24), 8)
			spawn_comic_popup("MEGA BOING!" if _trampoline_combo < 2 else "SUPER BOING x%d!" % _trampoline_combo,
				pad.global_position + Vector2(0, -56), Color(0.24, 0.88, 1.0))
			spawn_coin_fountain(pad.global_position + Vector2(0, -24), mini(2 + _trampoline_combo, 5))
			bounce_uses[0] = int(bounce_uses[0]) + 1
			if int(bounce_uses[0]) >= 4:
				despawn_pad.call()
		elif body is RigidBody2D:
			(body as RigidBody2D).linear_velocity = up_dir * 1850.0
			AudioManager.play_sfx("boing", -2.0, 90)
		if is_instance_valid(pad):
			var btw := pad.create_tween()
			sp.scale = Vector2(0.96, 0.48)
			btw.tween_property(sp, "scale", Vector2(0.78, 0.78), 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	)

	var tmr := Timer.new()
	tmr.one_shot = true
	tmr.wait_time = GameData.TRAMPOLINE_LIFETIME_SEC
	tmr.autostart = true
	pad.add_child(tmr)
	tmr.timeout.connect(despawn_pad)

	add_child(pad)
	_trampolines.append(pad)
	while _trampolines.size() > MAX_TRAMPOLINES:
		var old: Node2D = _trampolines.pop_front()
		if is_instance_valid(old):
			old.queue_free()

	AudioManager.play_sfx("ui_pop", -1.0, 50)
	sp.scale = Vector2(0.1, 0.1)
	pad.create_tween().tween_property(sp, "scale", Vector2(0.78, 0.78), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# =============================================================================
# TAB 2: PAINT, PIE, WATER, ZAPPER
# =============================================================================
func _fire_targeted_paintball(target_pos: Vector2) -> void:
	var color: Color = GameData.PAINT_COLORS[randi() % GameData.PAINT_COLORS.size()]
	AudioManager.play_sfx("pop", -3.0, 45)
	_spawn_targeted_flight(_tex_paintball, target_pos, Vector2(0.52, 0.52), color, 0.13, 6.0, func(start_pos: Vector2) -> void:
		decals.add_paint_splat(target_pos, color, 1.15)
		AudioManager.play_sfx("splat_paint", 0.0, 45)
		spawn_droplet_burst(target_pos, color, 14)
		var dir := (target_pos - start_pos).normalized()
		var hits := _hit_buddies_near(target_pos, 165.0, 620.0, 10.0, dir)
		if not hits.is_empty():
			for b in hits:
				b.add_body_splat(target_pos, color, false)
				b.apply_splash_wet(2.8)
			SaveManager.record_mission_event("splat")
			spawn_comic_popup("SPLAT!", target_pos, color)
			spawn_coin_fountain(target_pos, 2)
	)


func _fire_targeted_cream_pie(target_pos: Vector2) -> void:
	AudioManager.play_sfx("boing", -4.0, 55)
	_spawn_targeted_flight(_tex_pie, target_pos, Vector2(0.78, 0.78), Color.WHITE, 0.17, 9.5, func(start_pos: Vector2) -> void:
		decals.add_cream_splat(target_pos)
		AudioManager.play_sfx("splat_pie", 1.0, 50)
		spawn_droplet_burst(target_pos, Color(1.0, 0.98, 0.92), 20)
		var dir := (target_pos - start_pos).normalized()
		var hits := _hit_buddies_near(target_pos, 180.0, 820.0, 15.0, dir)
		if not hits.is_empty():
			for b in hits:
				b.add_body_splat(target_pos, Color.WHITE, true)
				b.apply_splash_wet(4.2)
			camera.add_trauma(0.32)
			SaveManager.record_mission_event("splat")
			spawn_comic_popup("PIE FACE!", target_pos, Color(1.0, 0.96, 0.84))
			spawn_coin_fountain(target_pos, 3)
	)


func _fire_targeted_water_balloon(target_pos: Vector2) -> void:
	AudioManager.play_sfx("pop", -2.0, 55)
	_spawn_targeted_flight(_tex_balloon, target_pos, Vector2(0.68, 0.68), Color.WHITE, 0.15, 4.0, func(start_pos: Vector2) -> void:
		decals.wash_area(target_pos, 220.0)
		AudioManager.play_sfx("splash", 1.5, 50)

		var wave := Sprite2D.new()
		wave.texture = _tex_water_ring
		wave.position = target_pos
		wave.scale = Vector2(0.25, 0.25)
		wave.z_index = 38
		_fx_layer.add_child(wave)
		var wtw := wave.create_tween()
		wtw.set_parallel(true)
		wtw.tween_property(wave, "scale", Vector2(2.35, 2.35), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		wtw.tween_property(wave, "modulate:a", 0.0, 0.30)
		wtw.set_parallel(false)
		wtw.tween_callback(wave.queue_free)

		spawn_droplet_burst(target_pos, Color(0.24, 0.82, 1.0), 26)
		var dir := (target_pos - start_pos).normalized()
		var hits := _hit_buddies_near(target_pos, 215.0, 920.0, 14.0, dir)
		if not hits.is_empty():
			for b in hits:
				b.apply_soaked_wash(5.5)
			camera.add_trauma(0.30)
			spawn_comic_popup("SOAKED!!", target_pos, Color(0.24, 0.86, 1.0))
			spawn_coin_fountain(target_pos, 3)
	)


func _fire_plasma_zapper(target_pos: Vector2) -> void:
	_show_muzzle_gun(_tex_zapper_gun, target_pos)
	var from_left := target_pos.x >= play_rect.get_center().x
	var origin := Vector2(
		play_rect.position.x + (32.0 if from_left else play_rect.size.x - 32.0),
		clampf(target_pos.y + 80.0, play_rect.position.y + 80.0, play_rect.position.y + play_rect.size.y - 80.0)
	)
	for b_idx in range(2):
		var beam := Line2D.new()
		beam.width = 16.0 if b_idx == 0 else 9.0
		beam.default_color = Color(1.0, 0.96, 0.25, 1.0) if b_idx == 0 else Color(0.45, 0.95, 1.0, 1.0)
		beam.z_index = 39
		for i in range(8):
			var t := float(i) / 7.0
			var pt := origin.lerp(target_pos, t)
			if i > 0 and i < 7:
				pt += Vector2(randf_range(-28, 28), randf_range(-28, 28))
			beam.add_point(pt)
		_fx_layer.add_child(beam)
		var btw := beam.create_tween()
		btw.tween_property(beam, "modulate:a", 0.0, 0.28)
		btw.tween_callback(beam.queue_free)

	var bolt := Sprite2D.new()
	bolt.texture = _tex_zap_bolt
	bolt.position = target_pos
	bolt.scale = Vector2(0.92, 0.92)
	_fx_layer.add_child(bolt)
	var ztw := bolt.create_tween()
	ztw.tween_property(bolt, "scale", Vector2(1.45, 1.45), 0.16)
	ztw.tween_property(bolt, "modulate:a", 0.0, 0.18)
	ztw.tween_callback(bolt.queue_free)

	AudioManager.play_sfx("zap_electric", 1.0, 65)
	_screen_flash(Color(0.75, 0.96, 1.0, 0.28), 0.14)
	spawn_star_burst(target_pos, 12)
	var hits := _hit_buddies_near(target_pos, 200.0, 1020.0, 18.0)
	if not hits.is_empty():
		for b in hits:
			b.apply_electric_shock(0.75)
		camera.add_trauma(0.46)
		camera.trigger_hitstop(0.034)
		AudioManager.play_voice("zap", true, 500)
		SaveManager.record_mission_event("zap_or_rocket")
		spawn_comic_popup("BZZZT!!", target_pos + Vector2(0, -45), Color(1.0, 0.95, 0.22))
		spawn_coin_fountain(target_pos, 4)


# =============================================================================
# TAB 3: MEGA BOMB, PLUNGER, ROCKET, PLUSH ANVIL
# =============================================================================
func _spawn_mega_bomb(world_pos: Vector2) -> void:
	var body := RigidBody2D.new()
	body.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 54.0, play_rect.position.x + play_rect.size.x - 54.0),
		clampf(world_pos.y, play_rect.position.y + 54.0, play_rect.position.y + play_rect.size.y - 54.0)
	)
	body.mass = 1.8
	body.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	body.collision_layer = GameData.LAYER_TOYS
	body.collision_mask = GameData.LAYER_WALLS | GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS | GameData.LAYER_ZONES
	body.z_index = 22

	var mat := PhysicsMaterial.new()
	mat.bounce = 0.65
	mat.friction = 0.35
	body.physics_material_override = mat

	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 40.0
	col.shape = sh
	body.add_child(col)

	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = _tex_bomb
	sp.scale = Vector2(0.66, 0.66)
	body.add_child(sp)

	add_child(body)
	_register_prop(body, 0.0)
	_bombs.append({"body": body, "fuse": 1.35, "tick_acc": 0.0})
	AudioManager.play_sfx("tick", -1.0, 50)


func _detonate_mega_bomb(pos: Vector2) -> void:
	AudioManager.play_sfx("mega_boom", 2.5, 40)
	AudioManager.play_sfx("rocket_boom", 1.5, 40)
	camera.add_trauma(0.95)
	camera.trigger_hitstop(0.044)
	_screen_flash(Color(1.0, 0.90, 0.55, 0.72), 0.28)
	_spawn_shockwave(pos, Color(1.0, 0.85, 0.35, 1.0), 3.6, 0.38)
	decals.add_scorch_mark(pos, 1.45)

	for layer_i in range(3):
		var cl := Sprite2D.new()
		cl.texture = _tex_boom
		cl.position = pos + Vector2(randf_range(-24, 24), randf_range(-24, 24))
		cl.scale = Vector2(0.3, 0.3)
		cl.modulate = [Color(1.0, 0.98, 0.72), Color(1.0, 0.54, 0.16), Color(0.38, 0.34, 0.42)][layer_i]
		cl.z_index = 39 - layer_i
		_fx_layer.add_child(cl)
		var target_sc: float = float([1.55, 2.25, 2.75][layer_i])
		var tw := cl.create_tween()
		tw.set_parallel(true)
		tw.tween_property(cl, "scale", Vector2(target_sc, target_sc), 0.24 + layer_i * 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(cl, "modulate:a", 0.0, 0.40).set_delay(0.18 + layer_i * 0.06)
		tw.set_parallel(false)
		tw.tween_callback(cl.queue_free)

	var hits := _blast_buddies(pos, 2450.0, 1250.0, 660.0)
	if not hits.is_empty():
		for b in hits:
			b.apply_soot(4.2)
		AudioManager.play_voice("big_hurt", true, 300)
		SaveManager.add_ko_damage(32.0 * float(hits.size()))
		SaveManager.record_mission_event("blast")
		spawn_coin_fountain(pos, 8)

	for p in _props:
		if is_instance_valid(p):
			var d := p.global_position - pos
			if d.length() < 620.0:
				p.linear_velocity = d.normalized() * 2200.0 + Vector2(0, -900.0)

	spawn_comic_popup("MEGA KABOOM!!", pos + Vector2(0, -64), Color(1.0, 0.42, 0.12))
	spawn_star_burst(pos, 18)
	spawn_popcorn_burst(pos, 16)


func _fire_plunger_shot(target_pos: Vector2) -> void:
	AudioManager.play_sfx("boing", -2.0, 60)
	_spawn_targeted_flight(_tex_plunger, target_pos, Vector2(0.78, 0.78), Color.WHITE, 0.14, 0.0, func(start_pos: Vector2) -> void:
		AudioManager.play_sfx("plunger_thwock", 1.5, 50)
		var dir := (target_pos - start_pos).normalized()
		spawn_star_burst(target_pos, 10)
		if not _hit_buddies_near(target_pos, 185.0, 1380.0, 18.0, dir).is_empty():
			camera.add_trauma(0.45)
			camera.trigger_hitstop(0.032)
			spawn_comic_popup("THWOCK!", target_pos, Color(1.0, 0.42, 0.48))
			spawn_coin_fountain(target_pos, 4)
	)


func _fire_cartoon_rocket(target_pos: Vector2) -> void:
	AudioManager.play_sfx("rocket_whoosh", 1.0, 80)
	_spawn_targeted_flight(_tex_rocket, target_pos, Vector2(0.88, 0.88), Color.WHITE, 0.22, 0.0, func(_start_pos: Vector2) -> void:
		AudioManager.play_sfx("mega_boom", 2.0, 50)
		camera.add_trauma(0.88)
		camera.trigger_hitstop(0.042)
		_screen_flash(Color(1.0, 0.86, 0.45, 0.58), 0.22)
		_spawn_shockwave(target_pos, Color(1.0, 0.65, 0.22, 1.0), 3.0, 0.34)
		decals.add_scorch_mark(target_pos, 1.25)

		var boom := Sprite2D.new()
		boom.texture = _tex_boom
		boom.position = target_pos
		boom.scale = Vector2(0.3, 0.3)
		boom.z_index = 38
		_fx_layer.add_child(boom)
		var tw := boom.create_tween()
		tw.set_parallel(true)
		tw.tween_property(boom, "scale", Vector2(2.1, 2.1), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(boom, "modulate:a", 0.0, 0.36).set_delay(0.18)
		tw.set_parallel(false)
		tw.tween_callback(boom.queue_free)

		var hits := _blast_buddies(target_pos, 2250.0, 1100.0, 440.0)
		if not hits.is_empty():
			for b in hits:
				b.apply_soot(3.5)
			AudioManager.play_voice("big_hurt", true, 350)
			SaveManager.add_ko_damage(30.0 * float(hits.size()))
			SaveManager.record_mission_event("zap_or_rocket")
			spawn_coin_fountain(target_pos, 7)
		spawn_comic_popup("KABOOM!!", target_pos + Vector2(0, -52), Color(1.0, 0.42, 0.14))
		spawn_star_burst(target_pos, 16)
		spawn_confetti_burst(target_pos, 18)
	)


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
	sp.scale = Vector2(0.72, 0.72)
	body.add_child(sp)

	body.linear_velocity = Vector2(0, 620.0)
	AudioManager.play_sfx("whistle", -0.5, 120)

	var bonked := [false]
	body.body_entered.connect(func(_other: Node) -> void:
		if bonked[0]:
			return
		bonked[0] = true
		var p := body.global_position
		AudioManager.play_sfx("thud_heavy", 1.5, 60)
		AudioManager.play_sfx("squeak", -2.0, 60)
		camera.add_trauma(0.72)
		camera.trigger_hitstop(0.038)
		_spawn_shockwave(p, Color(1.0, 0.88, 0.35, 0.9), 2.1, 0.28)
		spawn_comic_popup("MEGA BONK!", p + Vector2(0, -48), Color(1.0, 0.84, 0.22))
		spawn_star_burst(p, 14)
		var hits := _blast_buddies(p, 1550.0, 750.0, 290.0)
		if not hits.is_empty():
			AudioManager.play_voice("big_hurt", true, 450)
			SaveManager.add_ko_damage(26.0 * float(hits.size()))
			spawn_coin_fountain(p, 6)
	)

	add_child(body)
	_register_prop(body, 4.5)


# =============================================================================
# TAB 4: BULLETPROOF WOOD CHIPPER, TRANSPARENT WASHING MACHINE, FREEZE, DUCKS
# =============================================================================
func _despawn_active_machine() -> void:
	_abort_machine_fx()
	if not is_instance_valid(_active_machine):
		_active_machine = null
		return
	var m := _active_machine
	_active_machine = null
	_machine_type = ""
	_machine_idle_timer = 0.0
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector2(0.05, 0.05), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(m, "modulate:a", 0.0, 0.24)
	tw.set_parallel(false)
	tw.tween_callback(m.queue_free)


func _spawn_machine(mtype: String, world_pos: Vector2) -> void:
	# If a machine is currently mid-run, safely abort & restore Buddy + delete all FX sprites first!
	_abort_machine_fx()
	if is_instance_valid(_active_machine):
		_active_machine.queue_free()
	_machine_idle_timer = 0.0
	_machine_type = mtype

	var m := Node2D.new()
	m.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 130.0, play_rect.position.x + play_rect.size.x - 130.0),
		play_rect.position.y + play_rect.size.y - 106.0
	)
	m.z_index = 26

	if mtype == "chipper":
		var sp := Sprite2D.new()
		sp.name = "Body"
		sp.texture = _tex_chipper
		sp.scale = Vector2(0.94, 0.94)
		m.add_child(sp)
	else:
		var body_grp := Node2D.new()
		body_grp.name = "Body"
		body_grp.scale = Vector2(0.94, 0.94)
		m.add_child(body_grp)

		var bg := Sprite2D.new()
		bg.texture = _tex_washer_bg
		bg.z_index = 0
		body_grp.add_child(bg)

		var spin_buddy := Node2D.new()
		spin_buddy.name = "SpinBuddy"
		spin_buddy.position = Vector2(0, 26)
		spin_buddy.visible = false
		spin_buddy.z_index = 1
		var b_torso := Sprite2D.new()
		b_torso.texture = _tex_buddy_parts[1]
		b_torso.scale = Vector2(0.30, 0.30)
		b_torso.position = Vector2(0, 20)
		spin_buddy.add_child(b_torso)
		var b_head := Sprite2D.new()
		b_head.texture = _tex_head_dizzy
		b_head.scale = Vector2(0.34, 0.34)
		b_head.position = Vector2(0, -18)
		spin_buddy.add_child(b_head)
		var b_leg := Sprite2D.new()
		b_leg.texture = _tex_buddy_parts[2]
		b_leg.scale = Vector2(0.28, 0.28)
		b_leg.position = Vector2(22, 32)
		b_leg.rotation = -0.7
		spin_buddy.add_child(b_leg)
		var b_arm := Sprite2D.new()
		b_arm.texture = _tex_buddy_parts[3]
		b_arm.scale = Vector2(0.28, 0.28)
		b_arm.position = Vector2(-28, -4)
		b_arm.rotation = 0.8
		spin_buddy.add_child(b_arm)
		body_grp.add_child(spin_buddy)

		var glass := Sprite2D.new()
		glass.name = "Glass"
		glass.texture = _tex_washer_glass
		glass.z_index = 2
		body_grp.add_child(glass)

		var chassis := Sprite2D.new()
		chassis.texture = _tex_washer_chassis
		chassis.z_index = 3
		body_grp.add_child(chassis)

	add_child(m)
	_active_machine = m
	AudioManager.play_sfx("ui_pop", 0.0, 50)
	m.scale = Vector2(0.15, 0.15)
	m.create_tween().tween_property(m, "scale", Vector2(1.0, 1.0), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var nearest := _closest_visible_buddy(m.position)
	if nearest != null and nearest.get_center_pos().distance_to(m.position) < 240.0:
		_run_machine_sequence(m, mtype, nearest)


func _run_machine_sequence(machine: Node2D, mtype: String, target_b: BuddyRagdoll) -> void:
	if _machine_busy or not is_instance_valid(target_b):
		return
	_machine_busy = true
	_machine_buddy = target_b
	_machine_idle_timer = 0.0
	var is_chipper := (mtype == "chipper")
	var start_buddy_pos := target_b.get_center_pos()
	target_b.set_in_machine(true)

	AudioManager.play_sfx("chipper_rumble" if is_chipper else "mixer_spin", 1.5, 50)
	AudioManager.play_voice("machine_chipper" if is_chipper else "machine_mixer", true, 250)

	var body_node := machine.get_node_or_null("Body") as Node2D
	if is_chipper:
		_run_graphic_chipper(machine, body_node, start_buddy_pos, target_b)
	else:
		_run_graphic_washer(machine, body_node, target_b)


func _run_graphic_chipper(machine: Node2D, body_node: Node2D, start_pos: Vector2, target_b: BuddyRagdoll) -> void:
	var intake_top := machine.position + Vector2(-8, -118)
	var intake_deep := machine.position + Vector2(-8, -36)
	var sucked := Node2D.new()
	sucked.position = start_pos
	sucked.z_index = 25
	var s_torso := Sprite2D.new()
	s_torso.texture = _tex_buddy_parts[1]
	s_torso.scale = Vector2(0.55, 0.55)
	sucked.add_child(s_torso)
	var s_head := Sprite2D.new()
	s_head.texture = _tex_head_grabbed
	s_head.scale = Vector2(0.58, 0.58)
	s_head.position = Vector2(0, -88)
	sucked.add_child(s_head)
	var s_leg_l := Sprite2D.new()
	s_leg_l.texture = _tex_buddy_parts[2]
	s_leg_l.scale = Vector2(0.52, 0.52)
	s_leg_l.position = Vector2(-24, 92)
	sucked.add_child(s_leg_l)
	var s_leg_r := Sprite2D.new()
	s_leg_r.texture = _tex_buddy_parts[2]
	s_leg_r.scale = Vector2(0.52, 0.52)
	s_leg_r.position = Vector2(24, 92)
	sucked.add_child(s_leg_r)
	_fx_layer.add_child(sucked)
	_track_chipper_fx(sucked, 1.5) # Guaranteed cleanup!

	spawn_comic_popup("INTO THE CHIPPER!", machine.position + Vector2(0, -165), Color(1.0, 0.78, 0.16))

	var tw := machine.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sucked, "position", intake_top, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sucked, "rotation", 0.35, 0.22)
	tw.set_parallel(false)
	tw.set_parallel(true)
	tw.tween_property(sucked, "position", intake_deep, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(sucked, "scale", Vector2(0.28, 0.22), 0.32)
	tw.tween_property(sucked, "rotation", -0.45, 0.32)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		_chipper_fx_nodes.erase(sucked)
		if is_instance_valid(sucked):
			sucked.queue_free()
	)

	var sprayed_parts: Array[Sprite2D] = []
	var landing_spot := Vector2(
		clampf(machine.position.x + 210.0, play_rect.position.x + 120.0, play_rect.position.x + play_rect.size.x - 120.0),
		play_rect.position.y + play_rect.size.y - 120.0
	)
	if machine.position.x > play_rect.get_center().x + 60.0:
		landing_spot.x = clampf(machine.position.x - 210.0, play_rect.position.x + 120.0, play_rect.position.x + play_rect.size.x - 120.0)

	for i in range(11):
		var ox := randf_range(-16.0, 16.0)
		var oy := randf_range(-10.0, 6.0)
		tw.tween_property(body_node, "position", Vector2(ox, oy), 0.085)
		tw.parallel().tween_property(body_node, "rotation", randf_range(-0.15, 0.15), 0.085)
		if i < 9:
			var step_i := i
			tw.tween_callback(func() -> void:
				if not is_instance_valid(machine):
					return
				camera.add_trauma(0.26)
				var spout := machine.position + Vector2(106, -34)
				var part := Sprite2D.new()
				if step_i < _tex_buddy_parts.size():
					part.texture = _tex_buddy_parts[step_i]
					part.scale = Vector2(0.46, 0.46)
				elif step_i % 2 == 0:
					part.texture = _tex_fluff
					part.scale = Vector2(0.62, 0.62)
				else:
					part.texture = _tex_wood_chip
					part.scale = Vector2(0.68, 0.68)
				part.position = spout
				part.z_index = 36
				_fx_layer.add_child(part)
				_track_chipper_fx(part, 2.5) # Guaranteed cleanup!
				sprayed_parts.append(part)

				var mid := spout + Vector2(randf_range(90, 210), randf_range(-210, -85))
				var land := landing_spot + Vector2(randf_range(-110, 110), randf_range(-35, 35))
				var ptw := part.create_tween()
				ptw.set_parallel(true)
				ptw.tween_property(part, "position", mid, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				ptw.tween_property(part, "rotation", randf_range(-10.0, 10.0), 0.65)
				ptw.set_parallel(false)
				ptw.tween_property(part, "position", land, 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				spawn_star_burst(spout, 3)
			)

	tw.tween_property(body_node, "position", Vector2.ZERO, 0.08)
	tw.parallel().tween_property(body_node, "rotation", 0.0, 0.08)
	tw.tween_interval(0.30)
	tw.tween_callback(func() -> void:
		for p in sprayed_parts:
			if is_instance_valid(p):
				var ztw := p.create_tween()
				ztw.set_parallel(true)
				ztw.tween_property(p, "position", landing_spot + Vector2(0, -60), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				ztw.tween_property(p, "scale", Vector2(0.1, 0.1), 0.22)
				ztw.set_parallel(false)
				ztw.tween_callback(p.queue_free)
	)
	tw.tween_interval(0.24)
	tw.tween_callback(func() -> void:
		if is_instance_valid(target_b):
			target_b.set_in_machine(false)
			target_b.launch_from_position(landing_spot + Vector2(0, -70), Vector2(randf_range(-220, 220), -620.0))
			AudioManager.play_sfx("boing", 1.0, 50)
			AudioManager.play_voice("big_hurt", false, 500)
			camera.add_trauma(0.55)
			SaveManager.add_ko_damage(42.0)
			SaveManager.record_mission_event("chipper_run")
			spawn_comic_popup("POOF! RE-STUFFED!", landing_spot + Vector2(0, -140), Color(1.0, 0.88, 0.22))
			spawn_confetti_burst(landing_spot + Vector2(0, -60), 26)
			spawn_coin_fountain(landing_spot + Vector2(0, -60), 8)
		_machine_buddy = null
		_machine_busy = false
		_machine_cooldown = 1.4
		_despawn_active_machine()
	)


func _run_graphic_washer(machine: Node2D, body_node: Node2D, target_b: BuddyRagdoll) -> void:
	var spin_buddy := body_node.get_node_or_null("SpinBuddy") as Node2D
	var glass := body_node.get_node_or_null("Glass") as Sprite2D
	if spin_buddy != null:
		spin_buddy.visible = true
		spin_buddy.rotation = 0.0

	spawn_comic_popup("SPIN CYCLE!", machine.position + Vector2(0, -165), Color(0.45, 0.88, 1.0))

	var tw := machine.create_tween()
	for i in range(14):
		var hop_y := -18.0 if (i % 2 == 0) else 4.0
		var tilt := randf_range(-0.14, 0.14)
		tw.set_parallel(true)
		tw.tween_property(body_node, "position", Vector2(randf_range(-14, 14), hop_y), 0.10)
		tw.tween_property(body_node, "rotation", tilt, 0.10)
		if spin_buddy != null:
			tw.tween_property(spin_buddy, "rotation", float(i + 1) * 2.35, 0.10)
			tw.tween_property(spin_buddy, "position", Vector2(cos(float(i) * 1.4) * 22.0, 26.0 + sin(float(i) * 1.4) * 18.0), 0.10)
		if glass != null:
			tw.tween_property(glass, "rotation", -float(i + 1) * 0.45, 0.10)
		tw.set_parallel(false)
		if i % 3 == 0:
			tw.tween_callback(func() -> void:
				if not is_instance_valid(machine):
					return
				camera.add_trauma(0.18)
				spawn_droplet_burst(machine.position + Vector2(0, -40), Color(0.68, 0.94, 1.0), 8)
			)

	tw.tween_property(body_node, "position", Vector2.ZERO, 0.08)
	tw.parallel().tween_property(body_node, "rotation", 0.0, 0.08)
	tw.tween_callback(func() -> void:
		if spin_buddy != null:
			spin_buddy.visible = false
		if is_instance_valid(target_b):
			var exit_pos := machine.position + Vector2(0, -90)
			target_b.set_in_machine(false)
			target_b.launch_from_position(exit_pos, Vector2(randf_range(-880, 880), -1480.0))
			target_b.apply_soaked_wash(5.0)
			AudioManager.play_sfx("bomb_pop", 1.2, 50)
			AudioManager.play_sfx("splash", 1.0, 50)
			camera.add_trauma(0.62)
			camera.trigger_hitstop(0.036)
			SaveManager.add_ko_damage(42.0)
			SaveManager.record_mission_event("mixer_run")
			spawn_comic_popup("SO DIZZY!!", exit_pos, Color(0.45, 0.90, 1.0))
			spawn_droplet_burst(exit_pos, Color(0.75, 0.96, 1.0), 22)
			spawn_star_burst(exit_pos, 10)
			spawn_coin_fountain(exit_pos, 8)
		_machine_buddy = null
		_machine_busy = false
		_machine_cooldown = 1.4
		_despawn_active_machine()
	)


func _fire_freeze_ray(world_pos: Vector2) -> void:
	var from_left := world_pos.x >= play_rect.get_center().x
	var origin := Vector2(play_rect.position.x + (32.0 if from_left else play_rect.size.x - 32.0), world_pos.y)
	var line := Line2D.new()
	line.width = 20.0
	line.default_color = Color(0.56, 0.94, 1.0, 0.94)
	line.add_point(origin)
	line.add_point(world_pos)
	line.z_index = 38
	_fx_layer.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.28)
	tw.tween_callback(line.queue_free)

	spawn_droplet_burst(world_pos, Color(0.68, 0.95, 1.0), 16)
	var froze_any := false
	for b in _valid_buddies():
		if b.visible and world_pos.distance_to(b.get_center_pos()) < 260.0:
			b.freeze_buddy(5.0)
			SaveManager.add_ko_damage(16.0)
			spawn_comic_popup("BRRR!!", b.get_center_pos() + Vector2(0, -100), Color(0.54, 0.92, 1.0))
			spawn_coin_fountain(b.get_center_pos(), 3)
			froze_any = true
	if not froze_any:
		AudioManager.play_sfx("ice_freeze", -3.0, 90)


func _spawn_ball_or_duck(world_pos: Vector2) -> void:
	var is_duck := _next_spawn_is_duck
	_next_spawn_is_duck = not _next_spawn_is_duck

	var body := RigidBody2D.new()
	body.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 56.0, play_rect.position.x + play_rect.size.x - 56.0),
		clampf(world_pos.y, play_rect.position.y + 56.0, play_rect.position.y + play_rect.size.y - 56.0)
	)
	body.mass = 0.90 if is_duck else 1.25
	body.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	body.contact_monitor = true
	body.max_contacts_reported = 3
	body.collision_layer = GameData.LAYER_TOYS
	body.collision_mask = GameData.LAYER_WALLS | GameData.LAYER_RAGDOLL | GameData.LAYER_TOYS | GameData.LAYER_ZONES
	body.z_index = 18

	var mat := PhysicsMaterial.new()
	mat.bounce = 0.78 if is_duck else 0.92
	mat.friction = 0.30 if is_duck else 0.20
	body.physics_material_override = mat

	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 36.0 if is_duck else 48.0
	col.shape = sh
	body.add_child(col)

	var sp := Sprite2D.new()
	sp.texture = _tex_duck if is_duck else _tex_beach_ball
	sp.scale = Vector2(0.56, 0.56) if is_duck else Vector2(0.60, 0.60)
	body.add_child(sp)

	var vel := Vector2(randf_range(-240, 240), randf_range(-260, -80))
	var cb := _closest_visible_buddy(body.position)
	if cb != null:
		vel = (cb.get_center_pos() - body.position).normalized() * 720.0
	body.linear_velocity = vel
	body.angular_velocity = randf_range(-6.0, 6.0)

	body.body_entered.connect(func(_other: Node) -> void:
		if body.linear_velocity.length() > 180.0:
			AudioManager.play_sfx("squeak" if is_duck else "boing", -5.0, 110)
	)

	add_child(body)
	_register_prop(body, GameData.PROP_LIFETIME_SEC)
	AudioManager.play_sfx("squeak" if is_duck else "pop", -2.0, 50)


# =============================================================================
# TAB 5: 4 SECRET SUPER-WEAPONS (MULTI-BUDDY READY!)
# =============================================================================
func _fire_flamethrower_burst(target_pos: Vector2) -> void:
	_show_muzzle_gun(_tex_flamethrower, target_pos)
	AudioManager.play_sfx("flame_roar", 0.5, 110)
	var from_left := target_pos.x >= play_rect.get_center().x
	var origin := Vector2(
		play_rect.position.x + (72.0 if from_left else play_rect.size.x - 72.0),
		clampf(target_pos.y + 80.0, play_rect.position.y + 80.0, play_rect.position.y + play_rect.size.y - 80.0)
	)
	for i in range(3):
		var fl := Sprite2D.new()
		fl.texture = _tex_flame_puff
		fl.position = origin
		fl.scale = Vector2(0.35, 0.35)
		fl.z_index = 39
		_fx_layer.add_child(fl)
		var dest := target_pos + Vector2(randf_range(-65, 65), randf_range(-55, 55))
		var tw := fl.create_tween()
		tw.set_parallel(true)
		tw.tween_property(fl, "position", dest, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(fl, "scale", Vector2(1.05, 1.05), 0.24)
		tw.tween_property(fl, "rotation", randf_range(-3.0, 3.0), 0.24)
		tw.tween_property(fl, "modulate:a", 0.0, 0.14).set_delay(0.14)
		tw.set_parallel(false)
		tw.tween_callback(fl.queue_free)

	var hits := _hit_buddies_near(target_pos, 215.0, 720.0, 12.0)
	if not hits.is_empty():
		for b in hits:
			b.apply_soot(4.5)
		camera.add_trauma(0.24)
		AudioManager.play_voice("fire", false, 850)
		SaveManager.record_mission_event("fire_hit")
		spawn_comic_popup("HOT! HOT!", target_pos + Vector2(0, -50), Color(1.0, 0.45, 0.12))
		spawn_coin_fountain(target_pos, 2)


func _apply_buzzsaw_at(world_pos: Vector2) -> void:
	if _saw_hit_cooldown > 0.0:
		return
	_check_treasure_hit(world_pos, 110.0)
	var hits := _blast_buddies(world_pos, 1580.0, 680.0, 175.0)
	if not hits.is_empty():
		_saw_hit_cooldown = 0.24
		AudioManager.play_sfx("saw_buzz", 1.2, 80)
		AudioManager.play_voice("saw", false, 950)
		camera.add_trauma(0.45)
		camera.trigger_hitstop(0.028)
		SaveManager.add_ko_damage(18.0 * float(hits.size()))
		SaveManager.record_mission_event("saw_hit")
		spawn_star_burst(world_pos, 10)
		_spawn_radial_particles(world_pos, _tex_fluff, 8, Color.WHITE, 120.0, 310.0, 0.65)
		spawn_comic_popup("BZZZZ!!", world_pos + Vector2(0, -55), Color(1.0, 0.88, 0.22))
		spawn_coin_fountain(world_pos, 4)


func _fire_orbital_mega_laser(target_pos: Vector2) -> void:
	var x := clampf(target_pos.x, play_rect.position.x + 60.0, play_rect.position.x + play_rect.size.x - 60.0)
	var top_y := play_rect.position.y - 40.0
	var bot_y := play_rect.position.y + play_rect.size.y

	AudioManager.play_sfx("mega_laser", 2.0, 120)
	camera.add_trauma(0.90)
	camera.trigger_hitstop(0.042)
	_screen_flash(Color(0.55, 0.94, 1.0, 0.68), 0.30)
	_spawn_shockwave(Vector2(x, bot_y - 30.0), Color(0.45, 0.94, 1.0, 1.0), 3.4, 0.40)
	decals.add_scorch_mark(Vector2(x, bot_y - 40.0), 1.5)

	var outer := Line2D.new()
	outer.width = 135.0
	outer.default_color = Color(0.22, 0.82, 1.0, 0.85)
	outer.add_point(Vector2(x, top_y))
	outer.add_point(Vector2(x, bot_y))
	outer.z_index = 39
	_fx_layer.add_child(outer)

	var core := Line2D.new()
	core.width = 58.0
	core.default_color = Color(1.0, 1.0, 1.0, 0.98)
	core.add_point(Vector2(x, top_y))
	core.add_point(Vector2(x, bot_y))
	core.z_index = 40
	_fx_layer.add_child(core)

	for beam: Line2D in [outer, core]:
		var tw: Tween = beam.create_tween()
		tw.set_parallel(true)
		tw.tween_property(beam, "width", 4.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(beam, "modulate:a", 0.0, 0.45)
		tw.set_parallel(false)
		tw.tween_callback(beam.queue_free)

	if is_instance_valid(_treasure_box) and absf(_treasure_box.position.x - x) < 160.0:
		_smash_treasure_box()

	var hit_cnt := 0
	for b in _valid_buddies():
		if b.visible and absf(b.get_center_pos().x - x) < 215.0:
			for limb: BuddyLimb in b.limbs.values():
				limb.linear_velocity = Vector2(randf_range(-520, 520), -2350.0)
				limb.angular_velocity = randf_range(-24, 24)
			b.apply_electric_shock(0.85)
			b.apply_soot(3.5)
			SaveManager.add_ko_damage(36.0)
			spawn_coin_fountain(Vector2(x, b.get_center_pos().y), 6)
			hit_cnt += 1
	if hit_cnt > 0:
		AudioManager.play_voice("laser", true, 400)
		SaveManager.record_mission_event("laser_hit")
		_celebrate_multi_hit(hit_cnt, Vector2(x, target_pos.y))
	spawn_comic_popup("MEGA LASER!!", Vector2(x, target_pos.y - 60.0), Color(0.45, 0.96, 1.0))
	spawn_star_burst(Vector2(x, bot_y - 40.0), 18)


func _spawn_tornado(world_pos: Vector2) -> void:
	if is_instance_valid(_active_tornado):
		_active_tornado.queue_free()
	var t := Node2D.new()
	t.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 120.0, play_rect.position.x + play_rect.size.x - 120.0),
		play_rect.position.y + play_rect.size.y - 165.0
	)
	t.z_index = 34
	var sp := Sprite2D.new()
	sp.name = "Funnel"
	sp.texture = _tex_tornado
	sp.scale = Vector2(1.35, 1.55)
	t.add_child(sp)
	add_child(t)

	_active_tornado = t
	_tornado_timer = GameData.TORNADO_LIFETIME_SEC
	_tornado_dir = 1.0 if t.position.x < play_rect.get_center().x else -1.0
	AudioManager.play_sfx("mixer_spin", 1.5, 80)
	AudioManager.play_voice("tornado", true, 300)
	spawn_comic_popup("TORNADO!!", t.position + Vector2(0, -160), Color(0.62, 0.88, 1.0))


func _process_tornado(delta: float) -> void:
	_tornado_timer -= delta
	var sp := _active_tornado.get_node_or_null("Funnel") as Sprite2D
	if sp != null:
		sp.scale.x = 1.35 * (1.0 + 0.16 * sin(Time.get_ticks_msec() * 0.025))
		sp.skew = sin(Time.get_ticks_msec() * 0.014) * 0.16

	_active_tornado.position.x += _tornado_dir * 310.0 * delta
	if _active_tornado.position.x < play_rect.position.x + 115.0:
		_tornado_dir = 1.0
	elif _active_tornado.position.x > play_rect.position.x + play_rect.size.x - 115.0:
		_tornado_dir = -1.0

	var vortex_center := _active_tornado.position + Vector2(0, -70)
	for b in _valid_buddies():
		if not b.visible:
			continue
		if vortex_center.distance_to(b.get_center_pos()) < 380.0:
			camera.add_trauma(0.14)
			for limb: BuddyLimb in b.limbs.values():
				var to_c := vortex_center - limb.global_position
				var dir := to_c.normalized()
				var swirl := Vector2(-dir.y, dir.x) * 2600.0
				limb.apply_central_force((dir * 2800.0 + swirl + Vector2(0, -2100.0)) * limb.mass)
				limb.angular_velocity = clampf(limb.angular_velocity + 12.0 * delta, -22.0, 22.0)
			if randf() < delta * 2.2:
				SaveManager.add_ko_damage(6.0)
				spawn_star_burst(b.get_center_pos(), 3)

	if _tornado_timer <= 0.0:
		_blast_buddies(_active_tornado.position, 2100.0, 1200.0, 520.0)
		spawn_coin_fountain(_active_tornado.position, 6)
		var old := _active_tornado
		_active_tornado = null
		var tw := old.create_tween()
		tw.set_parallel(true)
		tw.tween_property(old, "scale", Vector2(0.05, 0.05), 0.25)
		tw.tween_property(old, "modulate:a", 0.0, 0.25)
		tw.set_parallel(false)
		tw.tween_callback(old.queue_free)


# =============================================================================
# JUICE: MISSION & KO CELEBRATIONS, PARTICLES, COMIC POPUPS, COINS
# =============================================================================
func _on_buddy_ceiling_slammed(pos: Vector2) -> void:
	SaveManager.record_mission_event("ceiling")
	spawn_comic_popup("CEILING SLAM!", pos + Vector2(0, 48), Color(1.0, 0.88, 0.22))


func _on_mission_completed(_mission: Dictionary, unlocked_toy_id: String) -> void:
	AudioManager.play_sfx("ko_fanfare", 2.0, 50)
	AudioManager.play_voice("ko", true, 200)
	camera.add_trauma(0.55)
	var center := play_rect.get_center()
	spawn_confetti_burst(center, 52)
	spawn_star_burst(center, 18)
	if unlocked_toy_id != "":
		var info := GameData.get_toy(unlocked_toy_id)
		spawn_comic_popup("UNLOCKED %s!" % String(info["name"]).to_upper(), center - Vector2(0, 60), Color(1.0, 0.90, 0.16))


func _on_ko_level_up(new_level: int, unlocked_toy_id: String) -> void:
	AudioManager.play_sfx("ko_fanfare", 1.5, 50)
	AudioManager.play_voice("ko", true, 200)
	camera.add_trauma(0.55)
	var center := play_rect.get_center()
	spawn_confetti_burst(center, 42)
	var msg := "K.O.! LV %d!" % new_level
	if unlocked_toy_id != "":
		var info := GameData.get_toy(unlocked_toy_id)
		msg = "K.O.! UNLOCKED %s!" % String(info["name"]).to_upper()
	spawn_comic_popup(msg, center - Vector2(0, 80), Color(1.0, 0.88, 0.16))


func _on_buddy_heavy_impact(pos: Vector2, speed: float) -> void:
	camera.add_trauma(clampf(speed / 1900.0, 0.22, 0.68))
	camera.trigger_hitstop(0.032)
	SaveManager.add_ko_damage(clampf(speed / 95.0, 8.0, 22.0))
	var words := ["OUCH!", "BONK!", "POW!", "WHOA!", "YOWZA!"]
	spawn_comic_popup(words[randi() % words.size()], pos + Vector2(0, -32), Color(1.0, 0.86, 0.22))
	spawn_star_burst(pos, 7)
	spawn_coin_fountain(pos, clampi(int(speed / 320.0), 2, 5))


func _on_buddy_soft_impact(pos: Vector2, _speed: float) -> void:
	camera.add_trauma(0.10)
	SaveManager.add_ko_damage(4.0)
	spawn_coin_fountain(pos, 1)


func _on_buddy_tickled(pos: Vector2) -> void:
	SaveManager.add_ko_damage(6.0)
	spawn_music_notes(pos, 4)
	spawn_coin_fountain(pos, 2)


func _on_buddy_ice_shattered(pos: Vector2) -> void:
	camera.add_trauma(0.48)
	SaveManager.add_ko_damage(22.0)
	spawn_comic_popup("SHATTER!", pos + Vector2(0, -60), Color(0.58, 0.94, 1.0))
	spawn_droplet_burst(pos, Color(0.78, 0.96, 1.0), 20)
	spawn_coin_fountain(pos, 5)


func _on_buddy_bubble_popped(pos: Vector2) -> void:
	SaveManager.add_ko_damage(10.0)
	spawn_comic_popup("POP!", pos + Vector2(0, -60), Color(0.75, 0.94, 1.0))
	spawn_droplet_burst(pos, Color(0.84, 0.96, 1.0), 12)
	spawn_coin_fountain(pos, 3)


func spawn_comic_popup(text: String, world_pos: Vector2, color: Color) -> void:
	var holder := Node2D.new()
	holder.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 120.0, play_rect.position.x + play_rect.size.x - 120.0),
		clampf(world_pos.y, play_rect.position.y + 68.0, play_rect.position.y + play_rect.size.y - 68.0)
	)
	holder.rotation = randf_range(-0.14, 0.14)
	holder.scale = Vector2(0.2, 0.2)
	_fx_layer.add_child(holder)

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.custom_minimum_size = Vector2(480, 72)
	lbl.position = Vector2(-240, -36)
	if _font != null:
		lbl.add_theme_font_override(&"font", _font)
	lbl.add_theme_font_size_override(&"font_size", 42)
	lbl.add_theme_color_override(&"font_color", color)
	lbl.add_theme_color_override(&"font_outline_color", Color(0.16, 0.11, 0.19, 1.0))
	lbl.add_theme_constant_override(&"outline_size", 11)
	holder.add_child(lbl)

	var tw := holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", Vector2(1.08, 1.08), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:y", holder.position.y - 58.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 0.0, 0.30).set_delay(0.45)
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
		var tw := c.create_tween()
		tw.tween_property(c, "position", arc_mid, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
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
	_spawn_radial_particles(pos, _tex_star, count, Color.WHITE, 120.0, 280.0, 0.45)


func spawn_droplet_burst(pos: Vector2, color: Color, count: int) -> void:
	_spawn_radial_particles(pos, _tex_droplet, count, color, 110.0, 320.0, 0.58)


func spawn_popcorn_burst(pos: Vector2, count: int) -> void:
	_spawn_radial_particles(pos, _tex_popcorn, count, Color.WHITE, 180.0, 440.0, 0.85)


func spawn_music_notes(pos: Vector2, count: int) -> void:
	for i in range(count):
		var n := Sprite2D.new()
		n.texture = _tex_note
		n.position = pos + Vector2(randf_range(-28, 28), randf_range(-20, 20))
		n.scale = Vector2(0.45, 0.45)
		n.modulate = GameData.PAINT_COLORS[randi() % GameData.PAINT_COLORS.size()]
		_fx_layer.add_child(n)
		var tw := n.create_tween()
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
		var tw := p.create_tween()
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
		var sc := randf_range(0.32, 0.58)
		sp.scale = Vector2(sc, sc)
		sp.modulate = tint
		_fx_layer.add_child(sp)
		var ang := randf() * TAU
		var dist := randf_range(min_d, max_d)
		var dest := pos + Vector2(cos(ang) * dist, sin(ang) * dist + 40.0)
		var tw := sp.create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", dest, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", randf_range(-5.0, 5.0), dur)
		tw.tween_property(sp, "modulate:a", 0.0, dur * 0.45).set_delay(dur * 0.55)
		tw.set_parallel(false)
		tw.tween_callback(sp.queue_free)
