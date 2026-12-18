class_name AmmoPickup extends Area3D

# An ammo box lying in the world. Walking into it gives you its spare rounds,
# unless you're already carrying the most of that type you can (then it stays).
#
# Every machine sees the player walk in, but only that player's own machine
# asks for the box, and the host decides who gets it (see
# InventoryComponent.request_ammo_pickup()). Boxes are created and removed by
# the host's ItemSpawner, which copies that to everyone.
#
# NOTE - If you're full when you walk in, step out and back in after firing
#        to pick it up: the box only checks when someone enters it.

var ammo_data: AmmoData # Set by the ItemSpawner before this is added

func _ready() -> void:
	Log.debug("AmmoPickup._ready()")
	add_child(ammo_data.model.instantiate())
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	Log.debug("AmmoPickup._on_body_entered()")
	if body is Player and body.is_multiplayer_authority():
		body.inventory_component.request_ammo_pickup(self)
