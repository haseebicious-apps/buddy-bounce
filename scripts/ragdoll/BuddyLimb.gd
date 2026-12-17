class_name BuddyLimb
extends RigidBody2D

## Individual articulated ragdoll limb with CCD, impact impulse detection, and squash-stretch shader feedback.

signal impact_occurred(limb: BuddyLimb, world_pos: Vector2, impact_speed: float, other_body: Node)

@export var limb_name: String = "Limb"

var sprite: Sprite2D
var _prev_velocity: Vector2 = Vector2.ZERO
var _squash_val: float = 0.0
var _last_impact_ms: int = 0


func _ready() -> void:
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 4
	# Layer 2 (Ragdoll); Mask Layers 1 (Walls), 3 (Toys), 4 (Zones) ONLY — NEVER Layer 2!
	collision_layer = GameData.LAYER_RAGDOLL
	collision_mask = GameData.LAYER_WALLS | GameData.LAYER_TOYS | GameData.LAYER_ZONES

	var mat := PhysicsMaterial.new()
	mat.bounce = 0.35
	mat.friction = 0.55
	physics_material_override = mat

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if absf(_squash_val) > 0.002:
		_squash_val = lerpf(_squash_val, 0.0, clampf(delta * 14.0, 0.0, 1.0))
		_apply_shader_param(&"squash_amount", _squash_val)
	_prev_velocity = linear_velocity


func trigger_squash(amount: float) -> void:
	_squash_val = clampf(amount, -0.35, 0.35)
	_apply_shader_param(&"squash_amount", _squash_val)


func set_freeze_shader(amount: float) -> void:
	_apply_shader_param(&"freeze_amount", amount)


func set_wet_shader(amount: float) -> void:
	_apply_shader_param(&"wet_amount", amount)


func _apply_shader_param(param: StringName, val: float) -> void:
	if sprite != null and sprite.material is ShaderMaterial:
		(sprite.material as ShaderMaterial).set_shader_parameter(param, val)


func _on_body_entered(other: Node) -> void:
	if other is BuddyLimb:
		return
	var now := Time.get_ticks_msec()
	if now - _last_impact_ms < 75:
		return

	var rel_vel := _prev_velocity
	if other is RigidBody2D:
		rel_vel -= (other as RigidBody2D).linear_velocity
	var speed := rel_vel.length()
	if speed < 175.0:
		return

	_last_impact_ms = now
	var squash := clampf(speed / 2400.0, 0.08, 0.34)
	trigger_squash(squash)
	impact_occurred.emit(self, global_position, speed, other)
