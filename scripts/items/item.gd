class_name Item extends Node3D

# Base class for anything a player can hold and use: fists for now, weapons and
# equipment later. The inventory only ever calls the functions below on
# whatever item is equipped, so adding new items doesn't require changing the
# inventory. Each one does nothing here; items fill in the ones they need.

# Which kind of item this is. Set by the inventory when it creates the item.
# The fists aren't an inventory item, so theirs stays null.
var data: ItemData

# The inventory holding this item. Set by the inventory when it creates the
# item, before adding it. Null for the fists and claws, and for the copy of
# the item shown on a pickup lying in the world.
var inventory: InventoryComponent

# Called when the player presses "use_item" with this item equipped
func use() -> void:
	Log.debug("Item.use()")
	pass

# Called when the player presses "reload" with this item equipped
func reload() -> void:
	Log.debug("Item.reload()")
	pass

# Anything about this particular item that should stay with it when it's
# dropped and picked up again, like the rounds loaded in a gun. Sent over the
# network, so it must only hold plain values (numbers, strings, ...).
func get_state() -> Dictionary:
	Log.debug("Item.get_state()")
	return {}

# Restores what get_state() returned. Called by the inventory before the item
# is added, so before _ready(). An empty dictionary means a brand new item.
func set_state(_state: Dictionary) -> void:
	Log.debug("Item.set_state()")
	pass
