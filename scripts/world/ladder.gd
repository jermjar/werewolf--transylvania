class_name Ladder extends Area3D

# An invisible climbing zone. Place it over a ladder model (or anything that
# should be climbable) and resize its box to cover the ladder. Make the box
# stick out about 32 units (0.8 m) above the top floor, so players can climb
# over the edge. While a player is inside the box they climb instead of
# walking (see Player._climb_ladder()).
#
# NOTE - Resize the box with its handles (turn on Editable Children on the
#        placed ladder first), not by scaling the node: get_top() reads the box.
#
# The ladder finds the wall it's on by itself (see get_wall_direction()), so
# it doesn't matter which way the node is turned, as long as the box's thin
# side runs out from the wall.

@onready var collision_shape: CollisionShape3D = $CollisionShape3D

# Flat direction from the zone into the wall behind the ladder. Found the first
# time a climbing player asks for it, because the physics world can't be
# searched yet in _ready().
var wall_direction: Vector3 = Vector3.ZERO

func _ready() -> void:
	Log.debug("Ladder._ready()")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

# Height (global Y) of the top of the climbing zone. Called every physics frame
# by a climbing player, so no Log line here.
func get_top() -> float:
	var box: BoxShape3D = collision_shape.shape
	return collision_shape.global_position.y + box.size.y / 2.0

# Flat direction pointing from the zone into the wall the ladder is on. Called
# every physics frame by a climbing player, so no Log line here (it only
# searches for the wall the first time).
func get_wall_direction() -> Vector3:
	if wall_direction == Vector3.ZERO:
		wall_direction = _find_wall_direction()
	return wall_direction

# Looks 1 m out from the middle of the zone along its thin side, both ways,
# and picks the side with the closest solid surface (players and props don't
# count). With no wall on either side, uses the box's +Z side.
func _find_wall_direction() -> Vector3:
	Log.debug("Ladder._find_wall_direction()")
	var depth_axis: Vector3 = Vector3(global_basis.z.x, 0, global_basis.z.z).normalized()
	var centre: Vector3 = collision_shape.global_position
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var best_direction: Vector3 = depth_axis
	var best_distance: float = INF
	for direction: Vector3 in [depth_axis, -depth_axis]:
		var query := PhysicsRayQueryParameters3D.create(centre, centre + direction * 1.0)
		var hit: Dictionary = space.intersect_ray(query)
		# Skip anything that moves (players, props) until we reach something solid
		while not hit.is_empty() and (hit.collider is CharacterBody3D or hit.collider is RigidBody3D):
			query.exclude += [hit.rid]
			hit = space.intersect_ray(query)
		if not hit.is_empty() and centre.distance_to(hit.position) < best_distance:
			best_distance = centre.distance_to(hit.position)
			best_direction = direction
	if best_distance == INF:
		Log.warning("%s: no wall found behind the ladder, using its +Z side" % name)
	return best_direction

func _on_body_entered(body: Node3D) -> void:
	Log.debug("Ladder._on_body_entered()")
	if body is Player:
		body.ladder = self

func _on_body_exited(body: Node3D) -> void:
	Log.debug("Ladder._on_body_exited()")
	# Only let go if we're still its ladder (it may have moved onto another one already)
	if body is Player and body.ladder == self:
		body.ladder = null
