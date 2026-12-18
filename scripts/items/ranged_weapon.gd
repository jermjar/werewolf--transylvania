class_name RangedWeapon extends Item

# A gun that fires hitscan rays from where the player looks. Every gun
# (shotgun, pistol, rifle, sniper) uses this script with its own numbers set
# in the inspector, so a new gun needs no new code: copy
# scenes/items/shotgun.tscn, change its numbers and model, and give it an
# ItemData .tres (see the weapons guide, scenes/items/WEAPONS.md).
#
# Like MeleeWeapon, the shooter's machine decides what each ray hits, since
# only it knows exactly where the player was aiming. HealthComponent.damage()
# then sends the damage to whoever owns the victim's health.
#
# Ammo:
# - Rounds loaded in the gun (loaded_ammo) belong to the gun. Every machine
#   keeps the count, so the host knows it when the gun is dropped and the
#   pickup keeps those rounds.
# - Spare rounds belong to the player (InventoryComponent.ammo). Only the
#   player's own machine knows them.

signal ammo_changed # The loaded rounds changed. Used by the AmmoCounter.

const RECOIL_DISTANCE: float = 0.08 # How far the model kicks back when firing
const RECOIL_OUT_TIME: float = 0.04
const RECOIL_BACK_TIME: float = 0.12
const FLASH_TIME: float = 0.05 # How long the muzzle flash light stays on
const IMPACT_SIZE: float = 0.06 # Radius of the puff shown where a ray hits
const IMPACT_TIME: float = 0.4

@export_group("Shooting")
@export var damage: int = 20 # Per ray
@export var pellets: int = 1 # Rays per shot. A shotgun fires several.
@export var spread_degrees: float = 0.0 # Rays scatter up to this many degrees from where you aim
@export var max_range: float = 100.0 # In meters
@export var fire_cooldown: float = 0.3 # Seconds between shots
@export var automatic: bool = false # Hold the button to keep firing

@export_group("Ammo")
@export var ammo_type: Ammo.Type = Ammo.Type.PISTOL
@export var magazine_size: int = 12
# Seconds to reload the whole magazine, or one round if reload_one_at_a_time
@export var reload_time: float = 1.5
# Load one round at a time (like a shotgun). Firing stops the reload.
@export var reload_one_at_a_time: bool = false

@export_group("Effects")
@export var shot_sound: AudioStream # Optional. Plays for everyone nearby.

@onready var mesh: Node3D = $Mesh # A single mesh or a whole imported model
@onready var muzzle_flash: OmniLight3D = $Muzzle/Flash
@onready var cooldown_timer: Timer = $CooldownTimer
@onready var reload_timer: Timer = $ReloadTimer
@onready var sound_player: AudioStreamPlayer3D = $ShotSound

# Rounds loaded right now. -1 until set: a new gun starts full.
var loaded_ammo: int = -1
var mesh_rest_position: Vector3

func _ready() -> void:
	Log.debug("RangedWeapon._ready()")
	if loaded_ammo < 0:
		loaded_ammo = magazine_size
	mesh_rest_position = mesh.position
	sound_player.stream = shot_sound
	reload_timer.timeout.connect(_on_reload_timer_timeout)
	visibility_changed.connect(_on_visibility_changed)
	# Automatic fire is polled every frame, but only by the player holding it.
	# (A copy shown on a pickup in the world has no inventory and never fires.)
	set_process(automatic and inventory != null and is_multiplayer_authority())

# Automatic guns keep firing while the button is held
func _process(_delta: float) -> void:
	if visible and Input.is_action_pressed("use_item") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and inventory.can_use_items():
		_try_fire()

func use() -> void:
	Log.debug("RangedWeapon.use()")
	_try_fire()

func reload() -> void:
	Log.debug("RangedWeapon.reload()")
	if is_reloading(): return
	if loaded_ammo >= magazine_size: return
	if inventory.get_ammo(ammo_type) <= 0: return
	reload_timer.start(reload_time)

func is_reloading() -> bool:
	Log.debug("RangedWeapon.is_reloading()")
	return not reload_timer.is_stopped()

func get_state() -> Dictionary:
	Log.debug("RangedWeapon.get_state()")
	return { "loaded_ammo": loaded_ammo }

func set_state(state: Dictionary) -> void:
	Log.debug("RangedWeapon.set_state()")
	loaded_ammo = state.get("loaded_ammo", -1)

# Owner only. Fires one shot if the gun is ready.
func _try_fire() -> void:
	Log.debug("RangedWeapon._try_fire()")
	if not cooldown_timer.is_stopped(): return
	if is_reloading():
		if not reload_one_at_a_time: return # Can't fire halfway through changing magazines
		reload_timer.stop() # Firing stops a round-by-round reload
	if loaded_ammo <= 0:
		reload() # Clicking with an empty gun starts reloading, like most shooters
		return

	cooldown_timer.start(fire_cooldown)
	_set_loaded_ammo(loaded_ammo - 1)
	var hit_points: PackedVector3Array = _fire_rays()
	_play_shot_effects.rpc(hit_points)

# Owner only. Casts every ray of one shot, damages whatever they hit, and
# returns where they hit (for the effects).
func _fire_rays() -> PackedVector3Array:
	Log.debug("RangedWeapon._fire_rays()")
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	# The gun sits under the camera, so its position and facing are the player's aim
	var origin: Vector3 = global_position
	var aim: Vector3 = -global_basis.z
	var player: CollisionObject3D = inventory.get_parent()

	var hit_points: PackedVector3Array = []
	# Adds up every pellet per target, so each one gets a single damage message
	var damage_by_target: Dictionary[HealthComponent, int] = {}
	for pellet in pellets:
		var query := PhysicsRayQueryParameters3D.create(origin, origin + _spread(aim) * max_range)
		query.exclude = [player.get_rid()] # Never hit ourselves
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty(): continue
		hit_points.append(hit.position)
		# Anything with a HealthComponent can be hurt, not just players
		var target_health: HealthComponent = HealthComponent.find_on(hit.collider)
		if target_health:
			damage_by_target[target_health] = damage_by_target.get(target_health, 0) + damage

	for target_health in damage_by_target:
		Log.debug("%s._fire_rays() -> hit %s for %s" % [name, target_health.get_parent().name, damage_by_target[target_health]])
		target_health.damage(damage_by_target[target_health])
	return hit_points

# A direction up to spread_degrees away from aim, spread evenly over the cone
func _spread(aim: Vector3) -> Vector3:
	Log.debug("RangedWeapon._spread()")
	if spread_degrees <= 0.0: return aim
	var angle: float = randf() * TAU
	# sqrt() spreads the rays evenly, instead of bunching them in the middle
	var distance: float = sqrt(randf()) * tan(deg_to_rad(spread_degrees))
	var offset: Vector3 = (global_basis.x * cos(angle) + global_basis.y * sin(angle)) * distance
	return (aim + offset).normalized()

# Owner only. Every machine keeps the loaded count, so it's sent to everyone.
func _set_loaded_ammo(value: int) -> void:
	Log.debug("RangedWeapon._set_loaded_ammo()")
	_sync_loaded_ammo.rpc(value)

# Owner -> Everyone
@rpc("call_local", "reliable")
func _sync_loaded_ammo(value: int) -> void:
	Log.debug("RangedWeapon._sync_loaded_ammo()")
	loaded_ammo = value
	ammo_changed.emit()

# Owner only. Moves rounds from the player's spare ammo into the gun.
func _on_reload_timer_timeout() -> void:
	Log.debug("RangedWeapon._on_reload_timer_timeout()")
	var wanted: int = 1 if reload_one_at_a_time else magazine_size - loaded_ammo
	_set_loaded_ammo(loaded_ammo + inventory.take_ammo(ammo_type, wanted))
	# One at a time: keep going until full or out of spare rounds
	if reload_one_at_a_time and loaded_ammo < magazine_size and inventory.get_ammo(ammo_type) > 0:
		reload_timer.start(reload_time)

# Putting the gun away stops a reload
func _on_visibility_changed() -> void:
	Log.debug("RangedWeapon._on_visibility_changed()")
	if not visible:
		reload_timer.stop()

# Owner -> Everyone
# Purely visual, so "unreliable" is fine: if a packet is lost, someone just
# misses seeing one shot.
@rpc("call_local", "unreliable")
func _play_shot_effects(hit_points: PackedVector3Array) -> void:
	Log.debug("RangedWeapon._play_shot_effects()")
	muzzle_flash.show()
	get_tree().create_timer(FLASH_TIME).timeout.connect(muzzle_flash.hide)

	var recoil: Tween = create_tween()
	recoil.tween_property(mesh, "position", mesh_rest_position + Vector3(0, 0, RECOIL_DISTANCE), RECOIL_OUT_TIME)
	recoil.tween_property(mesh, "position", mesh_rest_position, RECOIL_BACK_TIME)

	if shot_sound:
		sound_player.play()
	for point in hit_points:
		_show_impact(point)

# A small dark puff where a ray hit, which shrinks away
func _show_impact(point: Vector3) -> void:
	Log.debug("RangedWeapon._show_impact()")
	var puff := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = IMPACT_SIZE
	sphere.height = IMPACT_SIZE * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.15, 0.13, 0.12)
	sphere.material = material
	puff.mesh = sphere
	get_tree().root.add_child(puff)
	puff.global_position = point
	var shrink: Tween = puff.create_tween()
	shrink.tween_property(puff, "scale", Vector3.ZERO, IMPACT_TIME)
	shrink.tween_callback(puff.queue_free)
