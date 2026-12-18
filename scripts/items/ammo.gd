class_name Ammo extends RefCounted

# The kinds of ammo guns use, and how much of each a player can carry.
#
# Spare ammo is a count per type, kept by the player's own machine in their
# InventoryComponent. The rounds loaded in a gun belong to the gun itself
# (RangedWeapon.loaded_ammo), so a dropped gun keeps them.

enum Type { PISTOL, RIFLE, SNIPER, SHOTGUN }

# The most spare ammo of each type one player can carry
const MAX_CARRY: Dictionary = {
	Type.PISTOL: 60,
	Type.RIFLE: 120,
	Type.SNIPER: 20,
	Type.SHOTGUN: 24,
}
