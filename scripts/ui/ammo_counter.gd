class_name AmmoCounter extends Label

# Shows "loaded / spare" ammo for the gun in our hand, and hides itself when
# we're holding anything else. Only shown on our own screen.

@export var inventory: InventoryComponent

var weapon: RangedWeapon # The gun we're showing, or null

func _ready() -> void:
	Log.debug("AmmoCounter._ready()")
	inventory.changed.connect(_on_inventory_changed)
	_on_inventory_changed()

# The equipped item or our spare ammo changed: follow the new gun, if any
func _on_inventory_changed() -> void:
	Log.debug("AmmoCounter._on_inventory_changed()")
	if is_instance_valid(weapon) and weapon.ammo_changed.is_connected(_refresh):
		weapon.ammo_changed.disconnect(_refresh)
	weapon = inventory.equipped_item as RangedWeapon
	if weapon:
		weapon.ammo_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	Log.debug("AmmoCounter._refresh()")
	visible = weapon != null and inventory.is_multiplayer_authority()
	if weapon:
		text = "%d / %d" % [weapon.loaded_ammo, inventory.get_ammo(weapon.ammo_type)]
