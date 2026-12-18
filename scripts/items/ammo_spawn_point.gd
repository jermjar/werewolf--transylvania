class_name AmmoSpawnPoint extends Marker3D

# Where an ammo box starts. The host's ItemSpawner creates a box of this kind
# here when the round starts. Place it on the floor anywhere in the level and
# pick the box in the Inspector (one of the .tres files in scenes/items/ammo/).

@export var ammo: AmmoData
