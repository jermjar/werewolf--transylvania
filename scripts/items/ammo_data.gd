class_name AmmoData extends Resource

# Describes one kind of ammo box. Each box has a .tres file using this script,
# in scenes/items/ammo/. Like ItemData, it's sent over the network as that
# file's path, since every machine has the same files.

@export var ammo_type: Ammo.Type
# Rounds of spare ammo the box gives
@export var amount: int = 10
# What the box looks like lying in the world
@export var model: PackedScene
