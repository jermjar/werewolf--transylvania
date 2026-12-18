class_name ItemSpawner extends MultiplayerSpawner

# Creates item pickups and ammo boxes in the world. Like players, they're only
# ever added and removed by the host, and this spawner copies that to everyone.

const PICKUP_SCENE: PackedScene = preload("res://scenes/items/item_pickup.tscn")
const AMMO_PICKUP_SCENE: PackedScene = preload("res://scenes/items/ammo_pickup.tscn")

# The ItemSpawner of the current match, or null when no match is loaded
static var instance: ItemSpawner

func _enter_tree() -> void:
	Log.debug("ItemSpawner._enter_tree()")
	instance = self

func _exit_tree() -> void:
	Log.debug("ItemSpawner._exit_tree()")
	if instance == self:
		instance = null

func _ready() -> void:
	Log.debug("ItemSpawner._ready()")
	spawn_function = _spawn_pickup

# Host only - called once every peer has loaded the level. Every spawn point
# anywhere in the level gets its item or ammo box: ones placed in the Godot
# editor and ones built from a TrenchBroom map alike.
func spawn_level_items() -> void:
	Log.debug("ItemSpawner.spawn_level_items()")
	for node in get_parent().find_children("*", "", true, false):
		if node is ItemSpawnPoint:
			spawn_pickup(node.item, node.global_position)
		elif node is AmmoSpawnPoint:
			spawn_ammo(node.ammo, node.global_position)

# Host only. item_state is what the item's get_state() returned when it was
# dropped (like a gun's loaded rounds), or empty for a brand new item.
func spawn_pickup(item_data: ItemData, at_position: Vector3, item_state: Dictionary = {}) -> void:
	Log.debug("ItemSpawner.spawn_pickup()")
	spawn({ "item_path": item_data.resource_path, "position": at_position, "state": item_state })

# Host only
func spawn_ammo(ammo_data: AmmoData, at_position: Vector3) -> void:
	Log.debug("ItemSpawner.spawn_ammo()")
	spawn({ "ammo_path": ammo_data.resource_path, "position": at_position })

# Runs on every peer with the data passed to spawn(). The spawner adds the node.
func _spawn_pickup(data: Dictionary) -> Node:
	Log.debug("ItemSpawner._spawn_pickup()")
	if data.has("ammo_path"):
		var ammo_pickup: AmmoPickup = AMMO_PICKUP_SCENE.instantiate()
		ammo_pickup.ammo_data = load(data.ammo_path)
		ammo_pickup.position = data.position
		return ammo_pickup

	var pickup: ItemPickup = PICKUP_SCENE.instantiate()
	pickup.item_data = load(data.item_path)
	pickup.item_state = data.state
	pickup.position = data.position
	return pickup
