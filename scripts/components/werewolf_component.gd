class_name WerewolfComponent extends Node

# Turns its player into the werewolf at night, and back at day.
#
# Every machine already knows who the werewolf is and whether it's night
# (from the RoundManager), so each machine changes its own copy of the player
# at the same moment. No extra network messages are needed. Health is the one
# exception: the player's own machine converts it and shares it, the same way
# damage works (see HealthComponent.set_max_health()).

const SPEED_MULTIPLIER: float = 1.5
const MODEL_SCALE: float = 1.2
const MAX_HEALTH: int = 200
const COLOR: Color = Color(0.2, 0.16, 0.13)

# The leap: while transformed, hold "leap" (Shift) to charge it, then let go
# to leap the way we're looking, on the ground or in the air. Only our own
# machine reads the key: our position is already shared, so everyone sees the
# leap like any other movement.
const LEAP_CHARGE_TIME: float = 1.0 # Seconds of holding to reach full power
const LEAP_MIN_SPEED: float = 300 * Player.SOURCE_UNIT # A quick tap: 7.5 m/s, about 3 m
const LEAP_MAX_SPEED: float = 700 * Player.SOURCE_UNIT # Full charge: 17.5 m/s, about 18 m
const LEAP_COOLDOWN: float = 3.0 # Seconds after a leap before charging again
const LEAP_MIN_ANGLE: float = PI / 12.0 # From the ground, leaps aim at least 15° up
const CHARGING_SPEED_MULTIPLIER: float = 0.3 # Walk at crouch speed while charging

# Held instead of the inventory while transformed
@export var claws: Item
# Fills up on our HUD while we charge a leap
@export var leap_charge_bar: ProgressBar

@onready var player: Player = get_parent()

var is_transformed: bool = false
var is_charging_leap: bool = false
var leap_charge: float = 0.0 # 0 when we start charging, 1 at full power
var leap_cooldown_left: float = 0.0

var _human_speed: float
var _human_max_health: int
var _material: StandardMaterial3D = StandardMaterial3D.new()

func _ready() -> void:
	Log.debug("WerewolfComponent._ready()")
	_human_speed = player.speed
	_human_max_health = player.health_component.max_health
	_material.albedo_color = COLOR
	set_physics_process(false) # The leap only runs while transformed

	if RoundManager.instance:
		RoundManager.instance.phase_changed.connect(_on_phase_changed)

# Every physics frame while transformed, on our own machine only: charges the
# leap while Shift is held and leaps when it's let go
func _physics_process(delta: float) -> void:
	leap_cooldown_left = maxf(leap_cooldown_left - delta, 0.0)
	if Chat.is_typing:
		if is_charging_leap:
			_set_charging_leap(false) # Opening the chat cancels the leap
		return

	var holding: bool = Input.is_action_pressed("leap")
	if is_charging_leap:
		if holding:
			leap_charge = minf(leap_charge + delta / LEAP_CHARGE_TIME, 1.0)
			leap_charge_bar.value = leap_charge
		else:
			_leap()
	elif holding and leap_cooldown_left <= 0.0:
		_set_charging_leap(true)

func _set_charging_leap(charging: bool) -> void:
	Log.debug("WerewolfComponent._set_charging_leap()")
	is_charging_leap = charging
	leap_charge = 0.0
	leap_charge_bar.value = 0.0
	leap_charge_bar.visible = charging
	player.speed_multiplier = CHARGING_SPEED_MULTIPLIER if charging else 1.0

# Throws us the way we're looking, faster the longer we charged
func _leap() -> void:
	Log.debug("WerewolfComponent._leap()")
	var direction: Vector3 = -player.camera.global_basis.z
	# From the ground, aim at least LEAP_MIN_ANGLE up, otherwise a level (or
	# downward) look would just skid us along the floor
	if player.is_on_floor() and direction.y < sin(LEAP_MIN_ANGLE):
		var forward: Vector3 = -player.global_basis.z # Flat, the way our body faces
		direction = forward * cos(LEAP_MIN_ANGLE) + Vector3.UP * sin(LEAP_MIN_ANGLE)

	var leap_speed: float = lerpf(LEAP_MIN_SPEED, LEAP_MAX_SPEED, leap_charge)
	Log.info("%s leaps at %.1f m/s (%d%% charge)" % [player.name, leap_speed, roundi(leap_charge * 100)])
	player.launch(direction * leap_speed)
	leap_cooldown_left = LEAP_COOLDOWN
	_set_charging_leap(false)

func _on_phase_changed(_phase: RoundManager.Phase) -> void:
	Log.debug("WerewolfComponent._on_phase_changed()")
	if not is_inside_tree(): return # Our player was removed this frame (died or left), about to be deleted
	var round_manager: RoundManager = RoundManager.instance
	var should_transform: bool = round_manager.is_werewolf(player.peer_id) and round_manager.is_night()
	if should_transform != is_transformed:
		_set_transformed(should_transform)

func _set_transformed(transformed: bool) -> void:
	Log.debug("WerewolfComponent._set_transformed()")
	is_transformed = transformed
	Log.info("%s %s" % [player.name, "turned into the werewolf" if transformed else "turned back into a human"])

	player.speed = _human_speed * SPEED_MULTIPLIER if transformed else _human_speed
	player.model.scale = Vector3.ONE * (MODEL_SCALE if transformed else 1.0)
	player.body.material_override = _material if transformed else null
	player.head.material_override = _material if transformed else null
	player.inventory_component.override_item = claws if transformed else null
	player.interaction_controller.can_throw = transformed # Only at night, a daytime throw would give them away
	player.health_component.set_max_health(MAX_HEALTH if transformed else _human_max_health)
	player.takes_fall_damage = not transformed # Leaps land hard; the werewolf shrugs it off

	# The leap: only at night (a daytime leap would give them away), and only
	# our own machine reads the key
	if is_charging_leap:
		_set_charging_leap(false)
	leap_cooldown_left = 0.0
	set_physics_process(transformed and is_multiplayer_authority())
