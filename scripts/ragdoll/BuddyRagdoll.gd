class_name BuddyRagdoll
extends Node2D

## 10-part articulated 2D plush ragdoll with PinJoint2D limits, posture recovery,
## anti-tunneling watchdog, multi-touch spring grab/fling, expression state machine,
## 8 swappable outfits, Freeze Ray ice cube, and Giant Soap Bubble states.

signal heavy_impact(world_pos: Vector2, speed: float)
signal soft_impact(world_pos: Vector2, speed: float)
signal tickled(world_pos: Vector2)
signal ice_shattered(world_pos: Vector2)
signal bubble_popped(world_pos: Vector2)
signal ceiling_slammed(world_pos: Vector2)

enum ExpressionState { IDLE, GRABBED, FLYING, DIZZY, LAUGHING, FROZEN, SPLASHED }

const MAX_LIMB_SPEED := 3200.0
const FLING_MAX_SPEED := 2350.0
const RING_BUF_SIZE := 5

var limbs: Dictionary = {}          # name -> BuddyLimb
var joints: Array[PinJoint2D] = []
var head: BuddyLimb
var torso: BuddyLimb
var pelvis: BuddyLimb
var buddy_index: int = 0
var spawn_x_offset: float = 0.0

# Live expression & eyes
var expression: ExpressionState = ExpressionState.IDLE
var _expr_timer: float = 0.0
var _blink_timer: float = 2.4
var _is_blinking: bool = false
var _wet_timer: float = 0.0
var _last_touch_pos: Vector2 = Vector2(360, 540)
var _head_textures: Dictionary = {}
var _pupil_l: Sprite2D
var _pupil_r: Sprite2D
var _dizzy_ring: Node2D
var _outfit_head_layer: Node2D
var _outfit_torso_layer: Node2D

# Multi-touch grab spring state: touch_id -> {limb, local_anchor, target_pos, history: Array, rub_dist, rub_timer}
var _grabs: Dictionary = {}

# Elemental states: Freeze Cube & Soap Bubble
var is_frozen: bool = false
var _freeze_timer: float = 0.0
var _ice_overlay: Sprite2D

var is_bubbled: bool = false
var _bubble_timer: float = 0.0
var _bubble_overlay: Sprite2D

var _base_shader: Shader
var _room_rect: Rect2 = Rect2(0, 0, 720, 1280)
var _gravity_scale_env: float = 1.0
var _zero_g: bool = false
var _impact_grace_timer: float = 0.75
var _floor_shadow: Sprite2D
var _depth_scale: float = 1.0
var _speech_panel: PanelContainer
var _speech_label: Label
var _speech_tween: Tween
var _font: Font

# Visible stick-on body/face splats, soaking wet drips, soot-toast & electric shock!
var _body_splats: Array[Sprite2D] = []
var _soot_timer: float = 0.0
var _electric_timer: float = 0.0
var _drip_acc: float = 0.0
var _smoke_acc: float = 0.0
var _tex_paint_1: Texture2D
var _tex_paint_2: Texture2D
var _tex_cream: Texture2D
var _tex_droplet: Texture2D
var _tex_smoke: Texture2D


func _ready() -> void:
	_base_shader = load("res://shaders/buddy_juice.gdshader") as Shader
	_font = load("res://assets/fonts/Outfit-Bold.ttf") as Font
	_tex_paint_1 = load("res://assets/sprites/toys/paint_splat_1.png")
	_tex_paint_2 = load("res://assets/sprites/toys/paint_splat_2.png")
	_tex_cream = load("res://assets/sprites/toys/cream_splat.png")
	_tex_droplet = load("res://assets/sprites/toys/droplet.png")
	_tex_smoke = load("res://assets/sprites/toys/smoke_puff.png")
	_preload_head_textures()
	_build_floor_shadow()
	_build_ragdoll(Vector2(360 + spawn_x_offset, 520))
	if buddy_index == 0:
		_build_speech_bubble()
		apply_outfit(SaveManager.selected_outfit)
		SaveManager.outfit_changed.connect(apply_outfit)
		AudioManager.voice_spoken.connect(_on_voice_spoken)
	else:
		# Give extra Buddies fun distinct outfits so kids can easily tell all 2–3 Buddies apart!
		var alt_outfits := ["pirate", "dino", "crown", "superhero", "clown", "beanie"]
		apply_outfit(alt_outfits[(buddy_index * 2 + randi() % 2) % alt_outfits.size()])


func _preload_head_textures() -> void:
	_head_textures = {
		"idle": load("res://assets/sprites/buddy/head_idle.png"),
		"blink": load("res://assets/sprites/buddy/head_blink.png"),
		"grabbed": load("res://assets/sprites/buddy/head_grabbed.png"),
		"flying": load("res://assets/sprites/buddy/head_flying.png"),
		"dizzy": load("res://assets/sprites/buddy/head_dizzy.png"),
		"laughing": load("res://assets/sprites/buddy/head_laughing.png"),
		"frozen": load("res://assets/sprites/buddy/head_frozen.png"),
		"splashed": load("res://assets/sprites/buddy/head_splashed.png"),
	}


func set_room_rect(rect: Rect2) -> void:
	_room_rect = rect


func set_environment_gravity(g_scale: float, zero_g: bool) -> void:
	_gravity_scale_env = g_scale
	_zero_g = zero_g
	_update_limb_gravity()


func _update_limb_gravity() -> void:
	var gs := 0.0 if _zero_g else _gravity_scale_env
	if is_bubbled:
		gs = -0.18
	for limb: BuddyLimb in limbs.values():
		limb.gravity_scale = gs


func _make_limb(l_name: String, pos: Vector2, limb_mass: float, tex_path: String,
		sprite_scale: Vector2, shape: Shape2D, z_ord: int) -> BuddyLimb:
	var b := BuddyLimb.new()
	b.name = l_name
	b.limb_name = l_name
	b.position = pos
	b.mass = limb_mass
	b.linear_damp = 0.22
	b.angular_damp = 1.15
	b.z_index = z_ord

	var col := CollisionShape2D.new()
	col.shape = shape
	b.add_child(col)

	var sp := Sprite2D.new()
	sp.texture = load(tex_path)
	sp.scale = sprite_scale
	if _base_shader != null:
		var sm := ShaderMaterial.new()
		sm.shader = _base_shader
		sp.material = sm
	b.add_child(sp)
	b.sprite = sp
	b.set_meta("base_scale", sprite_scale)

	add_child(b)
	b.impact_occurred.connect(_on_limb_impact)
	limbs[l_name] = b
	return b


func _connect_joint(a: BuddyLimb, b: BuddyLimb, world_anchor: Vector2,
		lim_lo_deg: float, lim_hi_deg: float, softness: float = 0.06) -> PinJoint2D:
	var j := PinJoint2D.new()
	j.position = world_anchor
	j.node_a = a.get_path()
	j.node_b = b.get_path()
	j.softness = softness
	j.angular_limit_enabled = true
	j.angular_limit_lower = deg_to_rad(lim_lo_deg)
	j.angular_limit_upper = deg_to_rad(lim_hi_deg)
	j.disable_collision = true
	add_child(j)
	joints.append(j)
	return j


func _build_ragdoll(center: Vector2) -> void:
	# Generous adorable toy proportions (~340px tall total — unmistakable star of the room!)
	var cap_uarm := CapsuleShape2D.new()
	cap_uarm.radius = 22.0
	cap_uarm.height = 68.0

	var cap_larm := CapsuleShape2D.new()
	cap_larm.radius = 20.0
	cap_larm.height = 66.0

	var cap_uleg := CapsuleShape2D.new()
	cap_uleg.radius = 25.0
	cap_uleg.height = 74.0

	var cap_lleg := CapsuleShape2D.new()
	cap_lleg.radius = 25.0
	cap_lleg.height = 76.0

	var torso_shape := CapsuleShape2D.new()
	torso_shape.radius = 48.0
	torso_shape.height = 122.0

	var pelvis_shape := CapsuleShape2D.new()
	pelvis_shape.radius = 40.0
	pelvis_shape.height = 80.0

	var head_shape := CircleShape2D.new()
	head_shape.radius = 66.0

	# Core chain: Pelvis (2.2) -> Torso (3.0) -> Head (1.4)
	torso = _make_limb("Torso", center + Vector2(0, 0), 3.0,
		"res://assets/sprites/buddy/torso.png", Vector2(0.58, 0.58), torso_shape, 10)
	pelvis = _make_limb("Pelvis", center + Vector2(0, 72), 2.2,
		"res://assets/sprites/buddy/pelvis.png", Vector2(0.58, 0.58), pelvis_shape, 9)
	head = _make_limb("Head", center + Vector2(0, -110), 1.4,
		"res://assets/sprites/buddy/head_idle.png", Vector2(0.62, 0.62), head_shape, 14)

	# Arms: UpperArmL/R (0.65) -> LowerArmL/R (0.45)
	var u_arm_l := _make_limb("UpperArmL", center + Vector2(-64, -18), 0.65,
		"res://assets/sprites/buddy/upper_arm.png", Vector2(0.57, 0.57), cap_uarm, 8)
	var l_arm_l := _make_limb("LowerArmL", center + Vector2(-64, 44), 0.45,
		"res://assets/sprites/buddy/lower_arm.png", Vector2(0.57, 0.57), cap_larm, 11)

	var u_arm_r := _make_limb("UpperArmR", center + Vector2(64, -18), 0.65,
		"res://assets/sprites/buddy/upper_arm.png", Vector2(0.57, 0.57), cap_uarm, 8)
	var l_arm_r := _make_limb("LowerArmR", center + Vector2(64, 44), 0.45,
		"res://assets/sprites/buddy/lower_arm.png", Vector2(0.57, 0.57), cap_larm, 11)

	# Legs: UpperLegL/R (0.85) -> LowerLegL/R (0.55)
	var u_leg_l := _make_limb("UpperLegL", center + Vector2(-30, 122), 0.85,
		"res://assets/sprites/buddy/upper_leg.png", Vector2(0.58, 0.58), cap_uleg, 7)
	var l_leg_l := _make_limb("LowerLegL", center + Vector2(-30, 188), 0.55,
		"res://assets/sprites/buddy/lower_leg.png", Vector2(0.58, 0.58), cap_lleg, 8)

	var u_leg_r := _make_limb("UpperLegR", center + Vector2(30, 122), 0.85,
		"res://assets/sprites/buddy/upper_leg.png", Vector2(0.58, 0.58), cap_uleg, 7)
	var l_leg_r := _make_limb("LowerLegR", center + Vector2(30, 188), 0.55,
		"res://assets/sprites/buddy/lower_leg.png", Vector2(0.58, 0.58), cap_lleg, 8)

	# Articulated PinJoint2D connections with comical anatomical limits
	_connect_joint(pelvis, torso, center + Vector2(0, 46), -24.0, 24.0, 0.04)
	_connect_joint(torso, head, center + Vector2(0, -52), -35.0, 35.0, 0.04)
	_connect_joint(torso, u_arm_l, center + Vector2(-54, -40), -140.0, 140.0, 0.06)
	_connect_joint(u_arm_l, l_arm_l, center + Vector2(-64, 14), -125.0, 35.0, 0.06)
	_connect_joint(torso, u_arm_r, center + Vector2(54, -40), -140.0, 140.0, 0.06)
	_connect_joint(u_arm_r, l_arm_r, center + Vector2(64, 14), -35.0, 125.0, 0.06)
	_connect_joint(pelvis, u_leg_l, center + Vector2(-28, 88), -95.0, 95.0, 0.05)
	_connect_joint(u_leg_l, l_leg_l, center + Vector2(-30, 155), -25.0, 120.0, 0.05)
	_connect_joint(pelvis, u_leg_r, center + Vector2(28, 88), -95.0, 95.0, 0.05)
	_connect_joint(u_leg_r, l_leg_r, center + Vector2(30, 155), -120.0, 25.0, 0.05)

	# Live eye-tracking pupils (visible in IDLE non-blinking state)
	var pupil_tex := load("res://assets/sprites/buddy/eye_pupil.png") as Texture2D
	_pupil_l = Sprite2D.new()
	_pupil_l.texture = pupil_tex
	_pupil_l.scale = Vector2(0.30, 0.30)
	_pupil_l.position = Vector2(-22, -5)
	_pupil_l.z_index = 2
	head.add_child(_pupil_l)

	_pupil_r = Sprite2D.new()
	_pupil_r.texture = pupil_tex
	_pupil_r.scale = Vector2(0.30, 0.30)
	_pupil_r.position = Vector2(22, -5)
	_pupil_r.z_index = 2
	head.add_child(_pupil_r)

	# Orbiting dizzy stars ring on head
	_dizzy_ring = Node2D.new()
	_dizzy_ring.position = Vector2(0, -72)
	_dizzy_ring.visible = false
	_dizzy_ring.z_index = 5
	var star_tex := load("res://assets/sprites/toys/star_particle.png") as Texture2D
	for i in range(3):
		var st := Sprite2D.new()
		st.texture = star_tex
		st.scale = Vector2(0.50, 0.50)
		_dizzy_ring.add_child(st)
	head.add_child(_dizzy_ring)

	# Outfit attachment layers
	_outfit_head_layer = Node2D.new()
	_outfit_head_layer.scale = Vector2(1.26, 1.26)
	_outfit_head_layer.z_index = 4
	head.add_child(_outfit_head_layer)

	_outfit_torso_layer = Node2D.new()
	_outfit_torso_layer.scale = Vector2(1.26, 1.26)
	_outfit_torso_layer.z_index = -3
	torso.add_child(_outfit_torso_layer)

	# Ice cube overlay (centered on torso)
	_ice_overlay = Sprite2D.new()
	_ice_overlay.texture = load("res://assets/sprites/toys/ice_cube.png")
	_ice_overlay.scale = Vector2(1.04, 1.10)
	_ice_overlay.position = Vector2(0, -8)
	_ice_overlay.z_index = 22
	_ice_overlay.visible = false
	torso.add_child(_ice_overlay)

	# Soap bubble overlay (centered on torso)
	_bubble_overlay = Sprite2D.new()
	_bubble_overlay.texture = load("res://assets/sprites/toys/soap_bubble.png")
	_bubble_overlay.scale = Vector2(1.18, 1.18)
	_bubble_overlay.position = Vector2(0, -8)
	_bubble_overlay.z_index = 24
	_bubble_overlay.visible = false
	torso.add_child(_bubble_overlay)


func apply_outfit(outfit_id: String) -> void:
	for c in _outfit_head_layer.get_children():
		c.queue_free()
	for c in _outfit_torso_layer.get_children():
		c.queue_free()

	match outfit_id:
		"pirate":
			_add_acc(_outfit_head_layer, "res://assets/sprites/outfits/pirate_hat.png", Vector2(0, -52), Vector2(0.54, 0.54))
		"astronaut":
			_add_acc(_outfit_head_layer, "res://assets/sprites/outfits/astronaut_helmet.png", Vector2(0, 2), Vector2(0.52, 0.52))
		"crown":
			_add_acc(_outfit_head_layer, "res://assets/sprites/outfits/crown.png", Vector2(0, -54), Vector2(0.46, 0.46))
		"superhero":
			_add_acc(_outfit_head_layer, "res://assets/sprites/outfits/superhero_mask.png", Vector2(0, -5), Vector2(0.46, 0.46))
			_add_acc(_outfit_torso_layer, "res://assets/sprites/outfits/superhero_cape.png", Vector2(0, 20), Vector2(0.56, 0.56))
		"dino":
			_add_acc(_outfit_head_layer, "res://assets/sprites/outfits/dino_hoodie.png", Vector2(0, -4), Vector2(0.54, 0.54))
		"clown":
			_add_acc(_outfit_head_layer, "res://assets/sprites/outfits/clown_wig.png", Vector2(0, -28), Vector2(0.54, 0.54))
			_add_acc(_outfit_head_layer, "res://assets/sprites/outfits/clown_nose.png", Vector2(0, 8), Vector2(0.38, 0.38))
		"beanie":
			_add_acc(_outfit_head_layer, "res://assets/sprites/outfits/winter_beanie.png", Vector2(0, -46), Vector2(0.52, 0.52))
		_:
			pass


func _add_acc(parent: Node, tex_path: String, pos: Vector2, sc: Vector2) -> void:
	var sp := Sprite2D.new()
	sp.texture = load(tex_path)
	sp.position = pos
	sp.scale = sc
	parent.add_child(sp)


func _physics_process(delta: float) -> void:
	if _impact_grace_timer > 0.0:
		_impact_grace_timer -= delta
	_process_grabs(delta)
	_process_posture_recovery(delta)
	_process_elemental_states(delta)
	_process_watchdog()
	_process_expressions(delta)
	_process_depth_perspective(delta)


func _process_grabs(delta: float) -> void:
	var now_sec := Time.get_ticks_msec() * 0.001
	for tid in _grabs.keys():
		var g: Dictionary = _grabs[tid]
		var limb: BuddyLimb = g["limb"]
		if not is_instance_valid(limb):
			_grabs.erase(tid)
			continue
		var local_anchor: Vector2 = g["local_anchor"]
		var target_pos: Vector2 = g["target_pos"]
		var world_anchor := limb.to_global(local_anchor)
		var diff := target_pos - world_anchor

		# Damped PD spring controller with clamped max force so it never explodes!
		var stiffness := 135.0
		var damping := 16.0
		var point_vel := limb.linear_velocity + Vector2(-limb.angular_velocity * (world_anchor - limb.global_position).y,
			limb.angular_velocity * (world_anchor - limb.global_position).x)
		var force := diff * stiffness * limb.mass - point_vel * damping * limb.mass
		var max_force := 26000.0 * limb.mass
		if force.length() > max_force:
			force = force.normalized() * max_force
		limb.apply_force(force, world_anchor - limb.global_position)

		# Gentle rapid rub on Buddy triggers tickle giggles!
		g["rub_timer"] = float(g["rub_timer"]) + delta
		if float(g["rub_dist"]) > 180.0 and diff.length() < 90.0:
			g["rub_dist"] = 0.0
			if not is_frozen:
				set_expression(ExpressionState.LAUGHING, 1.4)
				AudioManager.play_sfx("giggle", -2.0, 260)
				tickled.emit(world_anchor)
		elif float(g["rub_timer"]) > 0.65:
			g["rub_timer"] = 0.0
			g["rub_dist"] = 0.0

		# Record ring buffer point if idle hold
		var hist: Array = g["history"]
		if hist.is_empty() or (now_sec - float(hist[-1]["t"])) > 0.016:
			hist.append({"p": target_pos, "t": now_sec})
			if hist.size() > RING_BUF_SIZE:
				hist.pop_front()


func _process_posture_recovery(delta: float) -> void:
	if is_frozen or is_bubbled or _zero_g or not _grabs.is_empty():
		return
	var speed := torso.linear_velocity.length()
	if speed < 340.0:
		var calm := clampf(1.0 - speed / 340.0, 0.0, 1.0)
		# Soft "Weeble-Wobble" self-righting posture so Buddy sits upright smiling on the floor!
		var p_err := wrapf(-pelvis.rotation, -PI, PI)
		pelvis.apply_torque((p_err * 240000.0 - pelvis.angular_velocity * 24000.0) * calm)

		var t_err := wrapf(-torso.rotation, -PI, PI)
		torso.apply_torque((t_err * 360000.0 - torso.angular_velocity * 32000.0) * calm)

		var h_err := wrapf(-head.rotation, -PI, PI)
		head.apply_torque((h_err * 150000.0 - head.angular_velocity * 14000.0) * calm)

		# Gentle sub-gravity head/torso righting when seated on the floor (never floats!)
		var floor_y := _room_rect.position.y + _room_rect.size.y
		if pelvis.global_position.y > floor_y - 165.0:
			head.apply_central_force(Vector2(0.0, -head.mass * 680.0) * calm)
			torso.apply_central_force(Vector2(0.0, -torso.mass * 320.0) * calm)

	# Subtle cozy breathing idle animation when resting (respects 2.5D depth scale!)
	var base_ts := Vector2(0.58, 0.58) * _depth_scale
	if speed < 55.0 and expression == ExpressionState.IDLE:
		var breath := sin(Time.get_ticks_msec() * 0.004) * 0.022
		torso.sprite.scale = Vector2(base_ts.x * (1.0 + breath), base_ts.y * (1.0 - breath))
	else:
		torso.sprite.scale = torso.sprite.scale.lerp(base_ts, clampf(delta * 10.0, 0.0, 1.0))


func _process_elemental_states(delta: float) -> void:
	if is_frozen:
		_freeze_timer -= delta
		# Keep limbs rigid relative to torso while sliding in ice cube!
		for limb: BuddyLimb in limbs.values():
			if limb != torso:
				limb.angular_velocity *= 0.72
				limb.linear_velocity = limb.linear_velocity.lerp(torso.linear_velocity, 0.35)
		if _freeze_timer <= 0.0:
			unfreeze(false)

	if is_bubbled:
		_bubble_timer -= delta
		# Gentle buoyant float with playful sway
		var sway_x := sin(Time.get_ticks_msec() * 0.0028) * 140.0
		torso.apply_central_force(Vector2(sway_x, -260.0) * torso.mass)
		torso.linear_velocity = torso.linear_velocity.clamp(Vector2(-240, -220), Vector2(240, 160))
		_bubble_overlay.scale = Vector2.ONE * (0.95 + sin(Time.get_ticks_msec() * 0.006) * 0.03)
		if _bubble_timer <= 0.0:
			pop_bubble()

	if _wet_timer > 0.0:
		_wet_timer -= delta
		var wet_val := clampf(_wet_timer / 4.5, 0.0, 1.0)
		for limb: BuddyLimb in limbs.values():
			limb.set_wet_shader(wet_val)
		# Continuous visible dripping water drops falling off drenched Buddy!
		_drip_acc += delta
		if _drip_acc >= 0.11 and visible:
			_drip_acc = 0.0
			_spawn_body_drip()

	if _soot_timer > 0.0:
		_soot_timer -= delta
		_smoke_acc += delta
		if _smoke_acc >= 0.16 and visible:
			_smoke_acc = 0.0
			_spawn_body_smoke()

	if _electric_timer > 0.0:
		_electric_timer -= delta
		for limb: BuddyLimb in limbs.values():
			limb.apply_central_impulse(Vector2(randf_range(-160, 160), randf_range(-160, 160)) * limb.mass)


func _process_watchdog() -> void:
	# Anti-tunneling velocity clamp + out-of-bounds soft warp
	var expanded := _room_rect.grow(110.0)
	var out_of_bounds := false
	for limb: BuddyLimb in limbs.values():
		var spd := limb.linear_velocity.length()
		if spd > MAX_LIMB_SPEED:
			limb.linear_velocity = limb.linear_velocity.normalized() * MAX_LIMB_SPEED
		if not expanded.has_point(limb.global_position):
			out_of_bounds = true

	if out_of_bounds:
		reset_to_center()


func _process_expressions(delta: float) -> void:
	var spd := torso.linear_velocity.length()
	if is_frozen:
		expression = ExpressionState.FROZEN
	elif not _grabs.is_empty():
		if expression != ExpressionState.LAUGHING:
			expression = ExpressionState.GRABBED
	else:
		if _expr_timer > 0.0:
			_expr_timer -= delta
			if _expr_timer <= 0.0:
				expression = ExpressionState.IDLE
		if expression == ExpressionState.IDLE and spd > 900.0:
			expression = ExpressionState.FLYING
		elif expression == ExpressionState.FLYING and spd < 620.0:
			expression = ExpressionState.IDLE

	# Blink timer in IDLE
	if expression == ExpressionState.IDLE:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_is_blinking = not _is_blinking
			_blink_timer = 0.13 if _is_blinking else randf_range(2.2, 4.1)
	else:
		_is_blinking = false

	# Update Head texture
	var tex_key := "idle"
	match expression:
		ExpressionState.IDLE:
			tex_key = "blink" if _is_blinking else "idle"
		ExpressionState.GRABBED:
			tex_key = "grabbed"
		ExpressionState.FLYING:
			tex_key = "flying"
		ExpressionState.DIZZY:
			tex_key = "dizzy"
		ExpressionState.LAUGHING:
			tex_key = "laughing"
		ExpressionState.FROZEN:
			tex_key = "frozen"
		ExpressionState.SPLASHED:
			tex_key = "splashed"

	if _head_textures.has(tex_key) and head.sprite.texture != _head_textures[tex_key]:
		head.sprite.texture = _head_textures[tex_key]

	# Live eye tracking in IDLE non-blinking state
	var show_pupils := (expression == ExpressionState.IDLE and not _is_blinking)
	_pupil_l.visible = show_pupils
	_pupil_r.visible = show_pupils
	if show_pupils:
		var local_look := head.to_local(_last_touch_pos)
		var dir := local_look.normalized() * minf(local_look.length() * 0.025, 6.5)
		_pupil_l.position = _pupil_l.position.lerp(Vector2(-22, -5) + dir, clampf(delta * 14.0, 0.0, 1.0))
		_pupil_r.position = _pupil_r.position.lerp(Vector2(22, -5) + dir, clampf(delta * 14.0, 0.0, 1.0))

	# Orbiting dizzy stars animation
	_dizzy_ring.visible = (expression == ExpressionState.DIZZY)
	if _dizzy_ring.visible:
		var t := Time.get_ticks_msec() * 0.0055
		var stars := _dizzy_ring.get_children()
		for i in range(stars.size()):
			var a := t + float(i) * (TAU / float(stars.size()))
			(stars[i] as Sprite2D).position = Vector2(cos(a) * 44.0, sin(a) * 14.0)


# =============================================================================
# PUBLIC INTERACTION API
# =============================================================================
func set_look_target(world_pos: Vector2) -> void:
	_last_touch_pos = world_pos


func set_expression(expr: ExpressionState, duration: float = 1.6) -> void:
	if is_frozen and expr != ExpressionState.FROZEN:
		return
	expression = expr
	_expr_timer = duration


func get_center_pos() -> Vector2:
	return torso.global_position


func try_grab_at(touch_id: int, world_pos: Vector2) -> bool:
	_last_touch_pos = world_pos
	# If bubbled, tapping Buddy pops the bubble!
	if is_bubbled and world_pos.distance_to(torso.global_position) < 155.0:
		pop_bubble()
		return true

	# Find closest limb within generous kid-friendly grab radius
	var best_limb: BuddyLimb = null
	var best_dist := 96.0
	for limb: BuddyLimb in limbs.values():
		var d := limb.global_position.distance_to(world_pos)
		if d < best_dist:
			best_dist = d
			best_limb = limb

	if best_limb == null:
		return false

	var now_sec := Time.get_ticks_msec() * 0.001
	_grabs[touch_id] = {
		"limb": best_limb,
		"local_anchor": best_limb.to_local(world_pos),
		"target_pos": world_pos,
		"history": [{"p": world_pos, "t": now_sec}],
		"rub_dist": 0.0,
		"rub_timer": 0.0,
	}
	AudioManager.play_sfx("squeak", -5.0, 90)
	AudioManager.play_voice("grab", false, 1000)
	if not is_frozen:
		set_expression(ExpressionState.GRABBED, 0.5)
	return true


func move_grab(touch_id: int, world_pos: Vector2) -> void:
	_last_touch_pos = world_pos
	if not _grabs.has(touch_id):
		return
	var g: Dictionary = _grabs[touch_id]
	var prev_pos: Vector2 = g["target_pos"]
	g["target_pos"] = world_pos
	g["rub_dist"] = float(g["rub_dist"]) + prev_pos.distance_to(world_pos)

	var hist: Array = g["history"]
	hist.append({"p": world_pos, "t": Time.get_ticks_msec() * 0.001})
	if hist.size() > RING_BUF_SIZE:
		hist.pop_front()


func release_grab(touch_id: int) -> void:
	if not _grabs.has(touch_id):
		return
	var g: Dictionary = _grabs[touch_id]
	_grabs.erase(touch_id)
	var limb: BuddyLimb = g["limb"]
	if not is_instance_valid(limb):
		return

	# Compute velocity-smoothed fling vector from 5-frame ring buffer
	var hist: Array = g["history"]
	if hist.size() >= 2:
		var first: Dictionary = hist[0]
		var last: Dictionary = hist[-1]
		var dt := maxf(0.016, float(last["t"]) - float(first["t"]))
		var vel: Vector2 = (Vector2(last["p"]) - Vector2(first["p"])) / dt
		if vel.length() > FLING_MAX_SPEED:
			vel = vel.normalized() * FLING_MAX_SPEED
		if vel.length() > 220.0:
			# Share partial momentum across torso so whole body flings smoothly!
			limb.linear_velocity = vel
			torso.linear_velocity = torso.linear_velocity.lerp(vel * 0.82, 0.55)
			if vel.length() > 950.0 and not is_frozen:
				set_expression(ExpressionState.FLYING, 1.0)
				AudioManager.play_sfx("boing", -4.0, 120)
				AudioManager.play_voice("big_hurt", false, 800)


func is_grabbing(touch_id: int) -> bool:
	return _grabs.has(touch_id)


func apply_radial_impulse(origin: Vector2, strength: float, radius: float = 420.0) -> void:
	for limb: BuddyLimb in limbs.values():
		var diff := limb.global_position - origin
		var dist := maxf(18.0, diff.length())
		if dist < radius:
			var falloff := 1.0 - (dist / radius) * 0.65
			var dir := diff.normalized()
			limb.apply_central_impulse(dir * strength * falloff * limb.mass)
			limb.trigger_squash(clampf(strength / 1800.0, 0.12, 0.32))
	if is_frozen and strength > 520.0:
		unfreeze(true)
	elif strength > 650.0 and not is_frozen:
		set_expression(ExpressionState.DIZZY, 1.8)
		AudioManager.play_voice("big_hurt" if strength > 980.0 else "hurt", false, 620)
	elif strength > 280.0 and not is_frozen:
		AudioManager.play_voice("hurt", false, 680)


func _spawn_body_drip() -> void:
	var drip := Sprite2D.new()
	drip.texture = _tex_droplet
	drip.position = torso.global_position + Vector2(randf_range(-56, 56), randf_range(-85, 45))
	drip.scale = Vector2(0.42, 0.48)
	drip.modulate = Color(0.32, 0.84, 1.0, 0.92)
	drip.z_index = 20
	add_child(drip)
	var tw := drip.create_tween()
	tw.set_parallel(true)
	tw.tween_property(drip, "position:y", drip.position.y + randf_range(95, 165), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(drip, "modulate:a", 0.0, 0.18).set_delay(0.24)
	tw.set_parallel(false)
	tw.tween_callback(drip.queue_free)


func _spawn_body_smoke() -> void:
	var sm := Sprite2D.new()
	sm.texture = _tex_smoke
	sm.position = head.global_position + Vector2(randf_range(-34, 34), -48.0)
	sm.scale = Vector2(0.36, 0.36)
	sm.modulate = Color(0.85, 0.82, 0.88, 0.72)
	sm.z_index = 21
	add_child(sm)
	var tw := sm.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sm, "position", sm.position + Vector2(randf_range(-38, 38), -110.0), 0.68)
	tw.tween_property(sm, "scale", Vector2(0.82, 0.82), 0.68)
	tw.tween_property(sm, "modulate:a", 0.0, 0.35).set_delay(0.33)
	tw.set_parallel(false)
	tw.tween_callback(sm.queue_free)


func add_body_splat(world_pos: Vector2, color: Color, is_pie: bool = false) -> void:
	# Stick vibrant paint or whipped cream DIRECTLY onto Buddy's face/torso/limb!
	var best_limb: BuddyLimb = head
	var best_d := 99999.0
	for limb: BuddyLimb in limbs.values():
		var d := limb.global_position.distance_to(world_pos)
		if d < best_d:
			best_d = d
			best_limb = limb

	var sp := Sprite2D.new()
	sp.texture = _tex_cream if is_pie else (_tex_paint_1 if randf() < 0.5 else _tex_paint_2)
	var local_p := best_limb.to_local(world_pos).limit_length(36.0)
	sp.position = local_p
	sp.rotation = randf() * TAU
	var sc := randf_range(0.46, 0.62) if is_pie else randf_range(0.34, 0.52)
	sp.scale = Vector2(sc, sc)
	sp.modulate = Color.WHITE if is_pie else Color(color.r, color.g, color.b, 0.94)
	sp.z_index = 6
	best_limb.add_child(sp)
	_body_splats.append(sp)

	# Auto-fade stick-on body/face splats using global BODY_SPLAT_LIFETIME_SEC!
	var stw := sp.create_tween()
	stw.tween_interval(maxf(1.0, GameData.BODY_SPLAT_LIFETIME_SEC - 1.2))
	stw.tween_property(sp, "modulate:a", 0.0, 1.2)
	stw.tween_callback(func() -> void:
		_body_splats.erase(sp)
		if is_instance_valid(sp):
			sp.queue_free()
	)

	while _body_splats.size() > GameData.MAX_BODY_SPLATS:
		var old: Sprite2D = _body_splats.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func clear_body_splats() -> void:
	for sp in _body_splats:
		if is_instance_valid(sp):
			sp.queue_free()
	_body_splats.clear()
	_soot_timer = 0.0


func apply_soaked_wash(duration: float = 5.5) -> void:
	clear_body_splats()
	_wet_timer = maxf(_wet_timer, duration)
	if not is_frozen:
		set_expression(ExpressionState.SPLASHED, 2.2)
		AudioManager.play_voice("water", false, 800)


func apply_soot(duration: float = 4.2) -> void:
	_soot_timer = maxf(_soot_timer, duration)
	if not is_frozen:
		set_expression(ExpressionState.DIZZY, 2.0)


func apply_electric_shock(duration: float = 0.72) -> void:
	_electric_timer = maxf(_electric_timer, duration)
	if not is_frozen:
		set_expression(ExpressionState.DIZZY, 1.8)


func apply_splash_wet(duration: float = 4.2) -> void:
	_wet_timer = maxf(_wet_timer, duration)
	if not is_frozen:
		set_expression(ExpressionState.SPLASHED, 1.7)
		AudioManager.play_voice("splat", false, 900)


func apply_tickle_at(world_pos: Vector2) -> bool:
	_last_touch_pos = world_pos
	for limb: BuddyLimb in limbs.values():
		if limb.global_position.distance_to(world_pos) < 88.0:
			# Comical wiggly giggle impulse!
			limb.apply_central_impulse(Vector2(randf_range(-190, 190), randf_range(-240, -80)) * limb.mass)
			limb.trigger_squash(0.16)
			if not is_frozen:
				set_expression(ExpressionState.LAUGHING, 1.5)
			AudioManager.play_sfx("giggle", -1.5, 220)
			AudioManager.play_voice("tickle", false, 950)
			tickled.emit(world_pos)
			return true
	return false


func freeze_buddy(duration: float = 5.0) -> void:
	if is_bubbled:
		pop_bubble()
	is_frozen = true
	_freeze_timer = duration
	_ice_overlay.visible = true
	set_expression(ExpressionState.FROZEN, duration)
	for limb: BuddyLimb in limbs.values():
		limb.set_freeze_shader(1.0)
		var mat := limb.physics_material_override as PhysicsMaterial
		if mat != null:
			mat.friction = 0.04
			mat.bounce = 0.45
	AudioManager.play_sfx("ice_freeze", -1.0, 120)
	AudioManager.play_voice("freeze", true, 500)


func unfreeze(shattered: bool) -> void:
	if not is_frozen:
		return
	is_frozen = false
	_freeze_timer = 0.0
	_ice_overlay.visible = false
	for limb: BuddyLimb in limbs.values():
		limb.set_freeze_shader(0.0)
		var mat := limb.physics_material_override as PhysicsMaterial
		if mat != null:
			mat.friction = 0.55
			mat.bounce = 0.35
	if shattered:
		AudioManager.play_sfx("ice_shatter", 0.0, 100)
		set_expression(ExpressionState.DIZZY, 1.5)
		ice_shattered.emit(torso.global_position)
	else:
		_impact_grace_timer = 0.75
	set_expression(ExpressionState.IDLE, 0.2)


func trap_in_bubble(duration: float = 7.5) -> void:
	if is_frozen:
		unfreeze(false)
	is_bubbled = true
	_bubble_timer = duration
	_bubble_overlay.visible = true
	_update_limb_gravity()
	set_expression(ExpressionState.LAUGHING, 2.2)
	AudioManager.play_sfx("pop", -2.0, 80)


func pop_bubble() -> void:
	if not is_bubbled:
		return
	is_bubbled = false
	_bubble_timer = 0.0
	_bubble_overlay.visible = false
	_update_limb_gravity()
	AudioManager.play_sfx("pop", 0.0, 50)
	bubble_popped.emit(torso.global_position)
	set_expression(ExpressionState.GRABBED, 0.9)


func launch_from_position(pos: Vector2, vel: Vector2) -> void:
	_grabs.clear()
	for limb: BuddyLimb in limbs.values():
		var rel := limb.global_position - torso.global_position
		var clamped_rel := rel.limit_length(72.0)
		PhysicsServer2D.body_set_state(
			limb.get_rid(),
			PhysicsServer2D.BODY_STATE_TRANSFORM,
			Transform2D(randf_range(-0.6, 0.6), pos + clamped_rel)
		)
		limb.linear_velocity = vel + Vector2(randf_range(-110, 110), randf_range(-110, 110))
		limb.angular_velocity = randf_range(-16.0, 16.0)
	set_expression(ExpressionState.DIZZY, 2.2)


func _build_floor_shadow() -> void:
	_floor_shadow = Sprite2D.new()
	_floor_shadow.texture = load("res://assets/sprites/toys/floor_shadow.png")
	_floor_shadow.z_index = 3
	_floor_shadow.modulate = Color(1, 1, 1, 0.72)
	add_child(_floor_shadow)


func _build_speech_bubble() -> void:
	_speech_panel = PanelContainer.new()
	_speech_panel.z_index = 48
	_speech_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.99, 0.94, 0.96)
	sb.border_color = Color(0.18, 0.12, 0.24, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.10, 0.06, 0.18, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	_speech_panel.add_theme_stylebox_override(&"panel", sb)

	_speech_label = Label.new()
	_speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font != null:
		_speech_label.add_theme_font_override(&"font", _font)
	_speech_label.add_theme_font_size_override(&"font_size", 24)
	_speech_label.add_theme_color_override(&"font_color", Color(0.18, 0.11, 0.24))
	_speech_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech_panel.add_child(_speech_label)
	add_child(_speech_panel)


func _on_voice_spoken(caption: String) -> void:
	if _speech_panel == null or _speech_label == null or caption == "":
		return
	_speech_label.text = caption
	_speech_panel.visible = true
	_speech_panel.modulate.a = 1.0
	_speech_panel.reset_size()
	if _speech_tween != null and _speech_tween.is_valid():
		_speech_tween.kill()
	_speech_tween = create_tween()
	_speech_tween.tween_interval(1.15)
	_speech_tween.tween_property(_speech_panel, "modulate:a", 0.0, 0.30)
	_speech_tween.tween_callback(func() -> void: _speech_panel.visible = false)


func _process_depth_perspective(delta: float) -> void:
	if torso == null:
		return
	# True 2.5D depth: further back (higher Y) = slightly smaller (0.82x),
	# closer to front/lower floor = larger (1.18x) so Buddy feels genuinely 3D!
	var norm_y := clampf((torso.global_position.y - _room_rect.position.y) / maxf(1.0, _room_rect.size.y), 0.0, 1.0)
	var target_s := lerpf(0.82, 1.18, norm_y)
	_depth_scale = lerpf(_depth_scale, target_s, clampf(delta * 10.0, 0.0, 1.0))

	var shade := lerpf(0.92, 1.02, norm_y)
	var tint := Color(shade, shade, shade, 1.0)
	if _electric_timer > 0.0:
		# Bright flashing cartoon electric shock strobe!
		var flash := (Time.get_ticks_msec() / 45) % 2 == 0
		tint = Color(1.4, 1.4, 0.45, 1.0) if flash else Color(0.45, 1.35, 1.5, 1.0)
	elif _soot_timer > 0.0:
		# Comical Tom-and-Jerry toasted charcoal soot tint!
		var st := clampf(_soot_timer / 1.5, 0.0, 1.0)
		tint = tint.lerp(Color(0.32, 0.27, 0.25, 1.0), st * 0.85)
	elif _wet_timer > 0.4:
		# Visibly drenched blue-glossy wet tint!
		var wt := clampf(_wet_timer / 3.0, 0.0, 1.0)
		tint = tint.lerp(Color(0.74, 0.90, 1.08, 1.0), wt * 0.65)
	for limb: BuddyLimb in limbs.values():
		if limb.sprite != null:
			var bscale: Vector2 = limb.get_meta("base_scale")
			if limb != torso:
				limb.sprite.scale = bscale * _depth_scale
			limb.sprite.modulate = tint

	# Scale live eyes, outfits, ice cube & bubble proportionally
	if _pupil_l != null:
		_pupil_l.scale = Vector2(0.30, 0.30) * _depth_scale
	if _pupil_r != null:
		_pupil_r.scale = Vector2(0.30, 0.30) * _depth_scale
	if _outfit_head_layer != null:
		_outfit_head_layer.scale = Vector2(1.26, 1.26) * _depth_scale
	if _outfit_torso_layer != null:
		_outfit_torso_layer.scale = Vector2(1.26, 1.26) * _depth_scale

	# Update live 3D ground contact shadow on floor!
	if _floor_shadow != null:
		_floor_shadow.visible = visible
		var floor_y := _room_rect.position.y + _room_rect.size.y
		var height_above := maxf(0.0, floor_y - pelvis.global_position.y)
		var air_t := clampf(height_above / 750.0, 0.0, 1.0)
		_floor_shadow.position = Vector2(torso.global_position.x, floor_y - 10.0)
		var sh_scale := lerpf(1.48, 0.52, air_t) * _depth_scale
		_floor_shadow.scale = Vector2(sh_scale, sh_scale * 0.72)
		_floor_shadow.modulate.a = lerpf(0.76, 0.16, air_t)

	# Keep speech bubble floating cleanly above Buddy's head (inside screen bounds!)
	if _speech_panel != null and _speech_panel.visible:
		var anchor := head.global_position + Vector2(0, -108.0 * _depth_scale) if visible else torso.global_position + Vector2(0, -140.0)
		var sz := _speech_panel.size
		var bx := clampf(anchor.x - sz.x * 0.5, _room_rect.position.x + 16.0, _room_rect.position.x + _room_rect.size.x - sz.x - 16.0)
		var by := clampf(anchor.y - sz.y, _room_rect.position.y + 12.0, _room_rect.position.y + _room_rect.size.y - sz.y - 20.0)
		_speech_panel.position = Vector2(bx, by)


func set_in_machine(in_machine: bool) -> void:
	visible = not in_machine
	for limb: BuddyLimb in limbs.values():
		limb.freeze = in_machine
		if in_machine:
			limb.linear_velocity = Vector2.ZERO
			limb.angular_velocity = 0.0


func reset_to_center() -> void:
	_grabs.clear()
	unfreeze(false)
	if is_bubbled:
		is_bubbled = false
		_bubble_overlay.visible = false
		_update_limb_gravity()

	# Spawn Buddy sitting comfortably near the lower-center (offset nicely for 1, 2, or 3 Buddies!)
	var center := Vector2(
		clampf(_room_rect.get_center().x + spawn_x_offset,
			_room_rect.position.x + 110.0,
			_room_rect.position.x + _room_rect.size.x - 110.0),
		clampf(_room_rect.position.y + _room_rect.size.y - 235.0,
			_room_rect.position.y + 180.0,
			_room_rect.position.y + _room_rect.size.y - 190.0)
	)
	var offsets := {
		"Torso": Vector2(0, 0),
		"Pelvis": Vector2(0, 72),
		"Head": Vector2(0, -110),
		"UpperArmL": Vector2(-64, -18),
		"LowerArmL": Vector2(-64, 44),
		"UpperArmR": Vector2(64, -18),
		"LowerArmR": Vector2(64, 44),
		"UpperLegL": Vector2(-30, 122),
		"LowerLegL": Vector2(-30, 188),
		"UpperLegR": Vector2(30, 122),
		"LowerLegR": Vector2(30, 188),
	}
	# Temporarily disconnect joints so resetting transforms causes ZERO snap recoil!
	var joint_specs: Array[Dictionary] = []
	for j in joints:
		joint_specs.append({"j": j, "a": j.node_a, "b": j.node_b})
		j.node_a = NodePath()
		j.node_b = NodePath()

	for lname: String in offsets.keys():
		if limbs.has(lname):
			var limb: BuddyLimb = limbs[lname]
			limb.position = center + Vector2(offsets[lname])
			limb.rotation = 0.0
			PhysicsServer2D.body_set_state(
				limb.get_rid(),
				PhysicsServer2D.BODY_STATE_TRANSFORM,
				Transform2D(0.0, center + Vector2(offsets[lname]))
			)
			limb.linear_velocity = Vector2.ZERO
			limb.angular_velocity = 0.0

	var joint_offsets: Array[Vector2] = [
		Vector2(0, 46),
		Vector2(0, -52),
		Vector2(-54, -40),
		Vector2(-64, 14),
		Vector2(54, -40),
		Vector2(64, 14),
		Vector2(-28, 88),
		Vector2(-30, 155),
		Vector2(28, 88),
		Vector2(30, 155),
	]
	for i in range(mini(joint_specs.size(), joint_offsets.size())):
		var j: PinJoint2D = joint_specs[i]["j"]
		j.position = center + joint_offsets[i]
		j.node_a = joint_specs[i]["a"]
		j.node_b = joint_specs[i]["b"]

	_impact_grace_timer = 0.75
	set_expression(ExpressionState.IDLE, 0.2)


func _on_limb_impact(limb: BuddyLimb, world_pos: Vector2, speed: float, other: Node) -> void:
	if _impact_grace_timer > 0.0:
		return
	if other != null and other.name == "Ceiling" and speed >= 450.0:
		ceiling_slammed.emit(world_pos)
	if is_frozen and speed > 620.0:
		unfreeze(true)
		heavy_impact.emit(world_pos, speed)
		return

	if speed >= 750.0:
		if not is_frozen:
			set_expression(ExpressionState.DIZZY, 1.75)
		AudioManager.play_sfx("thud_heavy", -1.0, 95)
		AudioManager.play_voice("big_hurt" if speed > 1250.0 else "hurt", false, 600)
		heavy_impact.emit(world_pos, speed)
	elif speed >= 420.0:
		AudioManager.play_sfx("thud_med", -3.0, 85)
		AudioManager.play_voice("hurt", false, 780)
		soft_impact.emit(world_pos, speed)
	else:
		AudioManager.play_sfx("thud_soft", -6.0, 95)
		if limb == head:
			soft_impact.emit(world_pos, speed)
