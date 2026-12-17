class_name ToyManager
extends Node2D

## v2.0 Toy, Gun & Contraption Sandbox Engine for Buddy Bounce:
## - Dedicated Grab & Fling Hand mode (from floating bottom-right circular button)
## - Exact tap-targeted guns & launchers (Paintball, Cream Pie, Water Balloon, Pop-Cork Gun,
##   Plasma Zapper, Plunger Bow, Toy Bazooka Rocket) — NEVER hits floor at bottom center!
## - Funny Cartoon Contraptions: Cartoon Wood Chipper & Spin-Cycle Mixer!
## - Auto-despawning props (9s lifetime, max 8) so the screen stays crisp & never cluttered!
## - Kick-the-Buddy KO Progress Bar damage awards + celebratory KO Level-Up fanfare!

const MAX_PROPS := 8
const PROP_LIFETIME := 9.0
const MAX_TRAMPOLINES := 3

var buddy: BuddyRagdoll
var decals: DecalCanvas
var camera: CameraJuice
var play_rect: Rect2 = Rect2(0, 0, 720, 1080)
var coin_hud_target: Vector2 = Vector2(110, 68)

var active_toy_id: String = "grab"
var room_gravity_scale: float = 1.0

# Active tracked objects
var _props: Array[RigidBody2D] = []
var _trampolines: Array[Node2D] = []
var _bombs: Array[Dictionary] = []
var _active_machine: Node2D = null
var _machine_type: String = ""
var _machine_busy: bool = false
var _machine_cooldown: float = 0.0

# Active touch interactions
var _active_touches: Dictionary = {}   # touch_id -> {pos, tool, timer}
var _prop_grabs: Dictionary = {}       # touch_id -> {body, target}
var _feather_sprite: Sprite2D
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
var _tex_bomb: Texture2D
var _tex_anvil: Texture2D
var _tex_cork: Texture2D
var _tex_zap_bolt: Texture2D
var _tex_plunger: Texture2D
var _tex_rocket: Texture2D
var _tex_boom: Texture2D
var _tex_chipper: Texture2D
var _tex_mixer: Texture2D
var _tex_washer_chassis: Texture2D
var _tex_washer_bg: Texture2D
var _tex_washer_glass: Texture2D
var _tex_fluff: Texture2D
var _tex_wood_chip: Texture2D
var _tex_pop_gun: Texture2D
var _tex_zapper_gun: Texture2D
var _tex_buddy_parts: Array[Texture2D] = []
var _tex_head_dizzy: Texture2D
var _tex_head_grabbed: Texture2D
var _machine_idle_timer: float = 0.0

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
	_tex_mixer = load("res://assets/sprites/toys/spin_mixer.png")
	_tex_washer_chassis = load("res://assets/sprites/toys/washer_chassis.png")
	_tex_washer_bg = load("res://assets/sprites/toys/washer_drum_bg.png")
	_tex_washer_glass = load("res://assets/sprites/toys/washer_glass_fg.png")
	_tex_fluff = load("res://assets/sprites/toys/plush_fluff.png")
	_tex_wood_chip = load("res://assets/sprites/toys/wood_chip.png")
	_tex_pop_gun = load("res://assets/sprites/toys/pop_gun.png")
	_tex_zapper_gun = load("res://assets/sprites/toys/plasma_zapper.png")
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

	_feather_sprite = Sprite2D.new()
	_feather_sprite.texture = load("res://assets/sprites/toys/feather.png")
	_feather_sprite.scale = Vector2(0.72, 0.72)
	_feather_sprite.visible = false
	_feather_sprite.z_index = 42
	add_child(_feather_sprite)


func setup(p_buddy: BuddyRagdoll, p_decals: DecalCanvas, p_camera: CameraJuice) -> void:
	buddy = p_buddy
	decals = p_decals
	camera = p_camera
	buddy.heavy_impact.connect(_on_buddy_heavy_impact)
	buddy.soft_impact.connect(_on_buddy_soft_impact)
	buddy.tickled.connect(_on_buddy_tickled)
	buddy.ice_shattered.connect(_on_buddy_ice_shattered)
	buddy.bubble_popped.connect(_on_buddy_bubble_popped)
	SaveManager.ko_level_up.connect(_on_ko_level_up)


func set_active_toy(toy_id: String) -> void:
	active_toy_id = toy_id
	_feather_sprite.visible = false


func set_room_gravity(g_scale: float) -> void:
	room_gravity_scale = g_scale
	if buddy != null:
		buddy.set_environment_gravity(room_gravity_scale, false)
	for p in _props:
		if is_instance_valid(p):
			p.gravity_scale = room_gravity_scale


func clear_all_props() -> void:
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
	_machine_busy = false
	if buddy != null:
		buddy.set_in_machine(false)
	_bombs.clear()
	_prop_grabs.clear()


# =============================================================================
# MULTI-TOUCH INPUT ROUTING
# =============================================================================
func handle_touch_down(touch_id: int, world_pos: Vector2) -> void:
	if buddy != null:
		buddy.set_look_target(world_pos)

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
			_spawn_popcorn_bomb(world_pos)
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
	if tool == "feather":
		_feather_sprite.visible = true
		_feather_sprite.position = world_pos
		_feather_sprite.rotation = sin(Time.get_ticks_msec() * 0.025) * 0.35
		buddy.apply_tickle_at(world_pos)


func handle_touch_up(touch_id: int) -> void:
	var info: Dictionary = _active_touches.get(touch_id, {})
	_active_touches.erase(touch_id)

	if buddy.is_grabbing(touch_id):
		buddy.release_grab(touch_id)
	if _prop_grabs.has(touch_id):
		_prop_grabs.erase(touch_id)

	if String(info.get("tool", "")) == "feather":
		_feather_sprite.visible = false


# =============================================================================
# PHYSICS UPDATE: RAPID FIRE, MACHINES, BOMBS, PROP LIFETIME CLEANUP
# =============================================================================
func _physics_process(delta: float) -> void:
	_prune_invalid_props()

	if _trampoline_combo_timer > 0.0:
		_trampoline_combo_timer -= delta
		if _trampoline_combo_timer <= 0.0:
			_trampoline_combo = 0

	if _machine_cooldown > 0.0:
		_machine_cooldown -= delta

	# Hold-to-rapid-fire for Pop Gun & Paintball Blaster!
	for tid in _active_touches.keys():
		var tinfo: Dictionary = _active_touches[tid]
		var tool := String(tinfo["tool"])
		if tool == "paintball" or tool == "popgun":
			tinfo["timer"] = float(tinfo["timer"]) + delta
			var rate := 0.14 if tool == "paintball" else 0.16
			if float(tinfo["timer"]) >= rate:
				tinfo["timer"] = 0.0
				if tool == "paintball":
					_fire_targeted_paintball(Vector2(tinfo["pos"]))
				else:
					_fire_pop_cork(Vector2(tinfo["pos"]))

	# Spring-dragged props
	for tid in _prop_grabs.keys():
		var g: Dictionary = _prop_grabs[tid]
		var body: RigidBody2D = g["body"]
		if not is_instance_valid(body):
			_prop_grabs.erase(tid)
			continue
		var diff := Vector2(g["target"]) - body.global_position
		body.apply_central_force((diff * 95.0 - body.linear_velocity * 12.0) * body.mass)

	# Funny Machine suction, trigger & idle auto-despawn (12s idle -> smoothly disappears!)
	if is_instance_valid(_active_machine) and not _machine_busy:
		_machine_idle_timer += delta
		if _machine_idle_timer >= 12.0:
			_despawn_active_machine()
		elif _machine_cooldown <= 0.0 and buddy != null and buddy.visible:
			var intake_pos := _active_machine.global_position + (Vector2(0, -76) if _machine_type == "chipper" else Vector2(0, 12))
			var dist := buddy.get_center_pos().distance_to(intake_pos)
			if dist < 265.0:
				var dir := (intake_pos - buddy.get_center_pos()).normalized()
				buddy.torso.apply_central_force(dir * 2900.0 * buddy.torso.mass)
			if dist < 110.0:
				_run_machine_sequence(_active_machine, _machine_type)

	# Ticking Popcorn Bombs
	for i in range(_bombs.size() - 1, -1, -1):
		var b: Dictionary = _bombs[i]
		var body: RigidBody2D = b["body"]
		if not is_instance_valid(body):
			_bombs.remove_at(i)
			continue
		b["fuse"] = float(b["fuse"]) - delta
		b["tick_acc"] = float(b["tick_acc"]) + delta
		var tick_rate := 0.25 if float(b["fuse"]) > 0.65 else 0.12
		if float(b["tick_acc"]) >= tick_rate:
			b["tick_acc"] = 0.0
			AudioManager.play_sfx("tick", -4.0, 45)
			var sp := body.get_node_or_null("Sprite") as Sprite2D
			if sp != null:
				sp.scale = Vector2(0.70, 0.70) if sp.scale.x < 0.62 else Vector2(0.56, 0.56)
		if float(b["fuse"]) <= 0.0:
			var bpos := body.global_position
			_props.erase(body)
			body.queue_free()
			_bombs.remove_at(i)
			_detonate_popcorn_bomb(bpos)


func _prune_invalid_props() -> void:
	for i in range(_props.size() - 1, -1, -1):
		var p := _props[i]
		if not is_instance_valid(p):
			_props.remove_at(i)
		elif p.linear_velocity.length() > 2900.0:
			p.linear_velocity = p.linear_velocity.normalized() * 2900.0


func _register_prop(body: RigidBody2D, lifetime: float = PROP_LIFETIME) -> void:
	body.gravity_scale = room_gravity_scale
	_props.append(body)
	while _props.size() > MAX_PROPS:
		var oldest: RigidBody2D = _props.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()

	# Auto-despawn smoothly after `lifetime` seconds so the screen NEVER gets cluttered!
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
# EXACT TAP-TARGETED PROJECTILE HELPER (ALWAYS FLIES TO EXACT TAPPED SPOT!)
# =============================================================================
func _spawn_targeted_flight(tex: Texture2D, target_pos: Vector2, sc: Vector2, tint: Color,
		flight_time: float, spin_rad: float, on_arrive: Callable) -> void:
	# Launch from nearest side/bottom edge well INSIDE play_rect -> NEVER clipped by walls!
	var from_left := target_pos.x >= play_rect.get_center().x
	var start_pos := Vector2(
		play_rect.position.x + (36.0 if from_left else play_rect.size.x - 36.0),
		clampf(target_pos.y + 120.0, play_rect.position.y + 70.0, play_rect.position.y + play_rect.size.y - 70.0)
	)

	# Brief crisp target reticle pulse at tapped spot so controls feel 100% responsive & obvious!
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


func _hit_buddy_near(hit_pos: Vector2, radius: float, impulse_strength: float, ko_dmg: float,
		push_dir: Vector2 = Vector2.ZERO) -> bool:
	if buddy == null or not buddy.visible:
		return false
	var hit := false
	for limb: BuddyLimb in buddy.limbs.values():
		if limb.global_position.distance_to(hit_pos) <= radius:
			hit = true
			break
	if not hit and buddy.get_center_pos().distance_to(hit_pos) <= radius * 1.15:
		hit = true
	if hit:
		var origin := hit_pos - push_dir * 70.0 if push_dir.length_squared() > 0.01 else hit_pos
		buddy.apply_radial_impulse(origin, impulse_strength, radius * 2.2)
		SaveManager.add_ko_damage(ko_dmg)
	# Also push nearby props!
	for p in _props:
		if is_instance_valid(p) and p.global_position.distance_to(hit_pos) < radius * 1.6:
			var d := (p.global_position - hit_pos)
			var dir := push_dir if (push_dir.length_squared() > 0.01) else (d.normalized() if d.length() > 1.0 else Vector2(0, -1))
			p.apply_central_impulse(dir * impulse_strength * 0.85 * p.mass)
	return hit


# =============================================================================
# TAB 1: SLAPSTICK & FUN (PUNCH, POP GUN, TICKLE, TRAMPOLINE)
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
	glove.scale = Vector2(0.82, 0.82)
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
		if _hit_buddy_near(target_pos, 185.0, 1320.0, 18.0, dir):
			camera.add_trauma(0.45)
			camera.trigger_hitstop(0.032)
			AudioManager.play_sfx("thud_heavy", 0.5, 60)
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


func _fire_pop_cork(target_pos: Vector2) -> void:
	AudioManager.play_sfx("pop_gun", 0.0, 50)
	_show_muzzle_gun(_tex_pop_gun, target_pos)
	_spawn_targeted_flight(_tex_cork, target_pos, Vector2(0.68, 0.68), Color.WHITE, 0.11, 8.0, func(start_pos: Vector2) -> void:
		var dir := (target_pos - start_pos).normalized()
		spawn_star_burst(target_pos, 5)
		if _hit_buddy_near(target_pos, 150.0, 820.0, 11.0, dir):
			camera.add_trauma(0.24)
			AudioManager.play_sfx("thud_med", -1.0, 55)
			spawn_comic_popup("POP!", target_pos, Color(1.0, 0.84, 0.24))
			spawn_coin_fountain(target_pos, 2)
	)


func _place_trampoline(world_pos: Vector2) -> void:
	var pad := StaticBody2D.new()
	pad.position = Vector2(
		clampf(world_pos.x, play_rect.position.x + 88.0, play_rect.position.x + play_rect.size.x - 88.0),
		clampf(world_pos.y, play_rect.position.y + 110.0, play_rect.position.y + play_rect.size.y - 36.0)
	)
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
			AudioManager.play_voice("big_hurt", false, 1000)
			SaveManager.add_ko_damage(8.0)
			_trampoline_combo += 1
			_trampoline_combo_timer = 2.6
			spawn_comic_popup("BOING!" if _trampoline_combo < 3 else "BOING x%d!" % _trampoline_combo,
				pad.global_position + Vector2(0, -48), Color(0.24, 0.84, 1.0))
			spawn_coin_fountain(pad.global_position + Vector2(0, -24), mini(2 + _trampoline_combo, 5))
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
	pad.create_tween().tween_property(sp, "scale", Vector2(0.74, 0.74), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# =============================================================================
# TAB 2: SPLATS & ZAPPERS (EXACT TAP-TARGETED PAINTBALL, PIE, WATER, ZAPPER!)
# =============================================================================
func _fire_targeted_paintball(target_pos: Vector2) -> void:
	var color: Color = GameData.PAINT_COLORS[randi() % GameData.PAINT_COLORS.size()]
	AudioManager.play_sfx("pop", -3.0, 45)
	_spawn_targeted_flight(_tex_paintball, target_pos, Vector2(0.48, 0.48), color, 0.13, 6.0, func(start_pos: Vector2) -> void:
		decals.add_paint_splat(target_pos, color, 1.05)
		AudioManager.play_sfx("splat_paint", -1.0, 45)
		spawn_droplet_burst(target_pos, color, 10)
		var dir := (target_pos - start_pos).normalized()
		if _hit_buddy_near(target_pos, 145.0, 540.0, 9.0, dir):
			buddy.apply_splash_wet(3.2)
			spawn_comic_popup("SPLAT!", target_pos, color)
			spawn_coin_fountain(target_pos, 2)
	)


func _fire_targeted_cream_pie(target_pos: Vector2) -> void:
	AudioManager.play_sfx("boing", -4.0, 55)
	_spawn_targeted_flight(_tex_pie, target_pos, Vector2(0.72, 0.72), Color.WHITE, 0.18, 9.5, func(start_pos: Vector2) -> void:
		decals.add_cream_splat(target_pos)
		AudioManager.play_sfx("splat_pie", 0.5, 50)
		spawn_droplet_burst(target_pos, Color(1.0, 0.98, 0.92), 16)
		var dir := (target_pos - start_pos).normalized()
		if _hit_buddy_near(target_pos, 165.0, 720.0, 14.0, dir):
			buddy.apply_splash_wet(4.2)
			camera.add_trauma(0.28)
			spawn_comic_popup("SPLAT!", target_pos, Color(1.0, 0.95, 0.82))
			spawn_coin_fountain(target_pos, 3)
	)


func _fire_targeted_water_balloon(target_pos: Vector2) -> void:
	AudioManager.play_sfx("pop", -2.0, 55)
	_spawn_targeted_flight(_tex_balloon, target_pos, Vector2(0.62, 0.62), Color.WHITE, 0.16, 4.0, func(start_pos: Vector2) -> void:
		decals.wash_area(target_pos, 175.0)
		AudioManager.play_sfx("splash", 0.5, 50)
		spawn_droplet_burst(target_pos, Color(0.32, 0.84, 1.0), 18)
		var dir := (target_pos - start_pos).normalized()
		if _hit_buddy_near(target_pos, 165.0, 620.0, 11.0, dir):
			buddy.apply_splash_wet(4.8)
			spawn_comic_popup("SPLASH!", target_pos, Color(0.28, 0.85, 1.0))
			spawn_coin_fountain(target_pos, 3)
	)


func _fire_plasma_zapper(target_pos: Vector2) -> void:
	_show_muzzle_gun(_tex_zapper_gun, target_pos)
	var from_left := target_pos.x >= play_rect.get_center().x
	var origin := Vector2(
		play_rect.position.x + (32.0 if from_left else play_rect.size.x - 32.0),
		clampf(target_pos.y + 80.0, play_rect.position.y + 80.0, play_rect.position.y + play_rect.size.y - 80.0)
	)
	# Zig-zag cartoon lightning beam straight to tap!
	var beam := Line2D.new()
	beam.width = 14.0
	beam.default_color = Color(1.0, 0.94, 0.24, 1.0)
	beam.z_index = 39
	for i in range(7):
		var t := float(i) / 6.0
		var pt := origin.lerp(target_pos, t)
		if i > 0 and i < 6:
			pt += Vector2(randf_range(-24, 24), randf_range(-24, 24))
		beam.add_point(pt)
	_fx_layer.add_child(beam)
	var btw := beam.create_tween()
	btw.tween_property(beam, "modulate:a", 0.0, 0.24)
	btw.tween_callback(beam.queue_free)

	var bolt := Sprite2D.new()
	bolt.texture = _tex_zap_bolt
	bolt.position = target_pos
	bolt.scale = Vector2(0.82, 0.82)
	_fx_layer.add_child(bolt)
	var ztw := bolt.create_tween()
	ztw.tween_property(bolt, "scale", Vector2(1.25, 1.25), 0.14)
	ztw.tween_property(bolt, "modulate:a", 0.0, 0.16)
	ztw.tween_callback(bolt.queue_free)

	AudioManager.play_sfx("zap_electric", 0.5, 65)
	spawn_star_burst(target_pos, 9)
	if _hit_buddy_near(target_pos, 185.0, 880.0, 16.0):
		camera.add_trauma(0.38)
		camera.trigger_hitstop(0.030)
		AudioManager.play_voice("zap", true, 520)
		spawn_comic_popup("BZZZT!", target_pos + Vector2(0, -40), Color(1.0, 0.94, 0.22))
		spawn_coin_fountain(target_pos, 4)


# =============================================================================
# TAB 3: BIG GUNS & BOOM (PLUNGER BOW, TOY BAZOOKA ROCKET, POPCORN BOMB, ANVIL)
# =============================================================================
func _fire_plunger_shot(target_pos: Vector2) -> void:
	AudioManager.play_sfx("boing", -2.0, 60)
	_spawn_targeted_flight(_tex_plunger, target_pos, Vector2(0.75, 0.75), Color.WHITE, 0.14, 0.0, func(start_pos: Vector2) -> void:
		AudioManager.play_sfx("plunger_thwock", 1.0, 50)
		var dir := (target_pos - start_pos).normalized()
		spawn_star_burst(target_pos, 8)
		if _hit_buddy_near(target_pos, 175.0, 1250.0, 18.0, dir):
			camera.add_trauma(0.42)
			camera.trigger_hitstop(0.032)
			spawn_comic_popup("THWOCK!", target_pos, Color(1.0, 0.42, 0.48))
			spawn_coin_fountain(target_pos, 4)
	)


func _fire_cartoon_rocket(target_pos: Vector2) -> void:
	AudioManager.play_sfx("rocket_whoosh", 0.5, 80)
	_spawn_targeted_flight(_tex_rocket, target_pos, Vector2(0.84, 0.84), Color.WHITE, 0.24, 0.0, func(_start_pos: Vector2) -> void:
		AudioManager.play_sfx("rocket_boom", 1.5, 60)
		camera.add_trauma(0.78)
		camera.trigger_hitstop(0.040)

		# Giant Cartoon Boom Cloud popup!
		var boom := Sprite2D.new()
		boom.texture = _tex_boom
		boom.position = target_pos
		boom.scale = Vector2(0.25, 0.25)
		boom.z_index = 38
		_fx_layer.add_child(boom)
		var tw := boom.create_tween()
		tw.set_parallel(true)
		tw.tween_property(boom, "scale", Vector2(1.45, 1.45), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(boom, "modulate:a", 0.0, 0.34).set_delay(0.18)
		tw.set_parallel(false)
		tw.tween_callback(boom.queue_free)

		if _hit_buddy_near(target_pos, 290.0, 1750.0, 28.0):
			AudioManager.play_voice("big_hurt", true, 450)
			spawn_coin_fountain(target_pos, 6)
		spawn_comic_popup("KABOOM!", target_pos + Vector2(0, -45), Color(1.0, 0.45, 0.14))
		spawn_star_burst(target_pos, 14)
		spawn_confetti_burst(target_pos, 18)
	)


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
	_register_prop(body, 0.0) # Detonates itself at 1.6s!
	_bombs.append({"body": body, "fuse": 1.6, "tick_acc": 0.0})
	AudioManager.play_sfx("tick", -2.0, 50)


func _detonate_popcorn_bomb(pos: Vector2) -> void:
	AudioManager.play_sfx("bomb_pop", 1.2, 50)
	camera.add_trauma(0.72)
	camera.trigger_hitstop(0.038)
	if _hit_buddy_near(pos, 320.0, 1650.0, 26.0):
		AudioManager.play_voice("big_hurt", true, 480)
		spawn_coin_fountain(pos, 6)
	spawn_comic_popup("KABOOM!", pos, Color(1.0, 0.78, 0.16))
	spawn_popcorn_burst(pos, 22)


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
	sp.scale = Vector2(0.70, 0.70)
	body.add_child(sp)

	body.linear_velocity = Vector2(0, 520.0)
	AudioManager.play_sfx("whistle", -1.0, 120)

	var bonked := [false]
	body.body_entered.connect(func(other: Node) -> void:
		if bonked[0]:
			return
		bonked[0] = true
		var p := body.global_position
		AudioManager.play_sfx("thud_heavy", 1.2, 60)
		AudioManager.play_sfx("squeak", -3.0, 60)
		camera.add_trauma(0.66)
		camera.trigger_hitstop(0.036)
		spawn_comic_popup("BONK!", p + Vector2(0, -48), Color(1.0, 0.84, 0.22))
		spawn_star_burst(p, 12)
		if other is BuddyLimb or (buddy != null and buddy.get_center_pos().distance_to(p) < 190.0):
			buddy.apply_radial_impulse(p, 1080.0, 320.0)
			AudioManager.play_voice("big_hurt", true, 500)
			SaveManager.add_ko_damage(24.0)
			spawn_coin_fountain(p, 5)
	)

	add_child(body)
	_register_prop(body, 5.0) # Auto-vanishes cleanly after 5s!


# =============================================================================
# TAB 4: FUNNY CARTOON MACHINES (WOOD CHIPPER, SPIN MIXER) + FREEZE + DUCKS
# =============================================================================
func _despawn_active_machine() -> void:
	if not is_instance_valid(_active_machine):
		_active_machine = null
		return
	var m := _active_machine
	_active_machine = null
	_machine_type = ""
	_machine_busy = false
	_machine_idle_timer = 0.0
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector2(0.05, 0.05), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(m, "modulate:a", 0.0, 0.24)
	tw.set_parallel(false)
	tw.tween_callback(m.queue_free)


func _spawn_machine(mtype: String, world_pos: Vector2) -> void:
	if is_instance_valid(_active_machine):
		_active_machine.queue_free()
	_machine_busy = false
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
		# 4-layer transparent porthole Washing Machine so Buddy VISIBLY spins inside the soapy glass drum!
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

	if buddy != null and buddy.visible and buddy.get_center_pos().distance_to(m.position) < 240.0:
		_run_machine_sequence(m, mtype)


func _run_machine_sequence(machine: Node2D, mtype: String) -> void:
	if _machine_busy or buddy == null:
		return
	_machine_busy = true
	_machine_idle_timer = 0.0
	var is_chipper := (mtype == "chipper")
	var start_buddy_pos := buddy.get_center_pos()
	buddy.set_in_machine(true)

	AudioManager.play_sfx("chipper_rumble" if is_chipper else "mixer_spin", 1.5, 50)
	AudioManager.play_voice("machine_chipper" if is_chipper else "machine_mixer", true, 250)

	var body_node := machine.get_node_or_null("Body") as Node2D
	if is_chipper:
		_run_graphic_chipper(machine, body_node, start_buddy_pos)
	else:
		_run_graphic_washer(machine, body_node, start_buddy_pos)


func _run_graphic_chipper(machine: Node2D, body_node: Node2D, start_pos: Vector2) -> void:
	# PHASE 1: Visibly pull screaming Buddy DOWN into the yellow hopper intake!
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
	tw.tween_callback(sucked.queue_free)

	# PHASE 2: Machine shakes violently while spraying flying cartoon Buddy plush parts + stuffing + wood chips!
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
				camera.add_trauma(0.25)
				var spout := machine.position + Vector2(106, -34)
				# Spray cartoon plush parts (head, sneaker, mitten, torso!) + cotton fluff + wood chips!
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
	tw.tween_interval(0.32)

	# PHASE 3: Cartoon "POOF! RE-STUFFED!" — all plush pieces zip magnetically back into whole dizzy Buddy!
	tw.tween_callback(func() -> void:
		for p in sprayed_parts:
			if is_instance_valid(p):
				var ztw := p.create_tween()
				ztw.set_parallel(true)
				ztw.tween_property(p, "position", landing_spot + Vector2(0, -60), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				ztw.tween_property(p, "scale", Vector2(0.1, 0.1), 0.24)
				ztw.set_parallel(false)
				ztw.tween_callback(p.queue_free)
	)
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void:
		if buddy != null:
			buddy.set_in_machine(false)
			buddy.launch_from_position(landing_spot + Vector2(0, -70), Vector2(randf_range(-220, 220), -580.0))
			AudioManager.play_sfx("boing", 1.0, 50)
			AudioManager.play_voice("big_hurt", false, 500)
			camera.add_trauma(0.55)
			SaveManager.add_ko_damage(42.0)
			spawn_comic_popup("POOF! RE-STUFFED!", landing_spot + Vector2(0, -140), Color(1.0, 0.88, 0.22))
			spawn_confetti_burst(landing_spot + Vector2(0, -60), 26)
			spawn_coin_fountain(landing_spot + Vector2(0, -60), 8)
		_machine_busy = false
		_machine_cooldown = 1.4
		# Auto-despawn the Wood Chipper cleanly after finishing its show!
		_despawn_active_machine()
	)


func _run_graphic_washer(machine: Node2D, body_node: Node2D, _start_pos: Vector2) -> void:
	# Show Buddy VISIBLY spinning violently inside the transparent soapy glass porthole!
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
			# Wild fast tumble + cartoon squash inside the soapy glass window!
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
				spawn_droplet_burst(machine.position + Vector2(0, -40), Color(0.68, 0.94, 1.0), 6)
			)

	tw.tween_property(body_node, "position", Vector2.ZERO, 0.08)
	tw.parallel().tween_property(body_node, "rotation", 0.0, 0.08)
	tw.tween_callback(func() -> void:
		if spin_buddy != null:
			spin_buddy.visible = false
		if buddy != null:
			var exit_pos := machine.position + Vector2(0, -90)
			buddy.set_in_machine(false)
			buddy.launch_from_position(exit_pos, Vector2(randf_range(-780, 780), -1320.0))
			buddy.apply_splash_wet(4.5)
			AudioManager.play_sfx("bomb_pop", 1.2, 50)
			AudioManager.play_sfx("splash", 0.5, 50)
			camera.add_trauma(0.62)
			camera.trigger_hitstop(0.036)
			SaveManager.add_ko_damage(42.0)
			spawn_comic_popup("SO DIZZY!!", exit_pos, Color(0.45, 0.90, 1.0))
			spawn_droplet_burst(exit_pos, Color(0.75, 0.96, 1.0), 18)
			spawn_star_burst(exit_pos, 10)
			spawn_coin_fountain(exit_pos, 8)
		_machine_busy = false
		_machine_cooldown = 1.4
		# Auto-despawn Washing Machine cleanly after finishing spin cycle!
		_despawn_active_machine()
	)


func _fire_freeze_ray(world_pos: Vector2) -> void:
	var from_left := world_pos.x >= play_rect.get_center().x
	var origin := Vector2(play_rect.position.x + (32.0 if from_left else play_rect.size.x - 32.0), world_pos.y)
	var line := Line2D.new()
	line.width = 18.0
	line.default_color = Color(0.56, 0.94, 1.0, 0.92)
	line.add_point(origin)
	line.add_point(world_pos)
	line.z_index = 38
	_fx_layer.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.28)
	tw.tween_callback(line.queue_free)

	spawn_droplet_burst(world_pos, Color(0.68, 0.95, 1.0), 12)
	if buddy != null and world_pos.distance_to(buddy.get_center_pos()) < 260.0:
		buddy.freeze_buddy(5.0)
		SaveManager.add_ko_damage(15.0)
		spawn_comic_popup("BRRR!", buddy.get_center_pos() + Vector2(0, -100), Color(0.54, 0.92, 1.0))
		spawn_coin_fountain(buddy.get_center_pos(), 3)
	else:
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
	mat.bounce = 0.76 if is_duck else 0.92
	mat.friction = 0.32 if is_duck else 0.20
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

	# Toss gently toward Buddy so spawning ducks feels immediately fun!
	var vel := Vector2(randf_range(-240, 240), randf_range(-260, -80))
	if buddy != null and buddy.visible:
		vel = (buddy.get_center_pos() - body.position).normalized() * 680.0
	body.linear_velocity = vel
	body.angular_velocity = randf_range(-6.0, 6.0)

	body.body_entered.connect(func(_other: Node) -> void:
		if body.linear_velocity.length() > 180.0:
			AudioManager.play_sfx("squeak" if is_duck else "boing", -5.0, 110)
	)

	add_child(body)
	_register_prop(body, PROP_LIFETIME) # Auto-disappears cleanly after 9s!
	AudioManager.play_sfx("squeak" if is_duck else "pop", -2.0, 50)


# =============================================================================
# JUICE: KO CELEBRATION, PARTICLES, COMIC POPUPS & MAGNETIC COIN FOUNTAIN
# =============================================================================
func _on_ko_level_up(new_level: int, unlocked_toy_id: String) -> void:
	AudioManager.play_sfx("ko_fanfare", 1.5, 50)
	AudioManager.play_voice("ko", true, 200)
	camera.add_trauma(0.60)
	var center := play_rect.get_center()
	spawn_confetti_burst(center, 46)
	spawn_star_burst(center, 16)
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
	camera.add_trauma(0.45)
	SaveManager.add_ko_damage(20.0)
	spawn_comic_popup("SHATTER!", pos + Vector2(0, -60), Color(0.58, 0.94, 1.0))
	spawn_droplet_burst(pos, Color(0.78, 0.96, 1.0), 18)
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
	lbl.custom_minimum_size = Vector2(460, 72)
	lbl.position = Vector2(-230, -36)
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
		var sc := randf_range(0.32, 0.56)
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
