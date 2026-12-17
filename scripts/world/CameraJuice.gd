class_name CameraJuice
extends Camera2D

## Exponentially decaying trauma shake (translation + ±2 deg rotation) and
## guarded micro-hitstop (28-40ms at Engine.time_scale = 0.15) that never stacks.

var trauma: float = 0.0
var max_offset: float = 18.0
var max_roll_deg: float = 2.0
var decay_rate: float = 2.6

var _base_pos: Vector2 = Vector2(360, 640)
var _hitstop_active: bool = false
var _hitstop_cooldown_ms: int = 0


func _ready() -> void:
	ignore_rotation = false
	position = _base_pos


func set_center(center: Vector2) -> void:
	_base_pos = center
	if trauma <= 0.001:
		position = _base_pos


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func trigger_hitstop(duration_sec: float = 0.034) -> void:
	var now := Time.get_ticks_msec()
	if _hitstop_active or now < _hitstop_cooldown_ms:
		return
	_hitstop_active = true
	_hitstop_cooldown_ms = now + 260
	Engine.time_scale = 0.15
	var clamped_dur := clampf(duration_sec, 0.025, 0.045)
	var timer := get_tree().create_timer(clamped_dur, true, false, true)
	timer.timeout.connect(_end_hitstop, CONNECT_ONE_SHOT)


func _end_hitstop() -> void:
	Engine.time_scale = 1.0
	_hitstop_active = false


func _exit_tree() -> void:
	if _hitstop_active:
		Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if trauma > 0.001:
		var shake := trauma * trauma
		offset = Vector2(
			randf_range(-1.0, 1.0) * max_offset * shake,
			randf_range(-1.0, 1.0) * max_offset * shake
		)
		rotation = deg_to_rad(randf_range(-1.0, 1.0) * max_roll_deg * shake)
		position = _base_pos
		trauma = maxf(0.0, trauma - decay_rate * delta)
	else:
		offset = Vector2.ZERO
		rotation = 0.0
		position = _base_pos
