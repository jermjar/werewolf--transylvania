class_name ItemPickup extends RigidBody3D

# An item lying in the world. It's a physics prop like any other: it blocks
# players, and holding interact grabs it (see InteractionComponent). Tapping
# interact instead asks the host to put it in your inventory
# (see InventoryComponent.request_pickup()).
#
# Pickups are created and removed by the host's ItemSpawner, which copies that
# to everyone.

var item_data: ItemData # Set by the ItemSpawner before this is added
# What Item.get_state() returned when the item was dropped (like a gun's
# loaded rounds), handed back to it when it's picked up. Empty for a new item.
var item_state: Dictionary = {}

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var impact_damage_component: ImpactDamageComponent = $ImpactDamageComponent

func _ready() -> void:
	Log.debug("ItemPickup._ready()")
	# Shows the item's own held model, moved so it sits at the pickup's centre.
	# The item's "Mesh" node can be a single mesh or a whole imported model.
	var model: Node3D = item_data.held_scene.instantiate()
	add_child(model)
	var bounds: AABB = _get_bounds(model.get_node("Mesh"), model)
	model.position = -bounds.get_center()

	# A collision box around the whole model
	var box: BoxShape3D = BoxShape3D.new()
	box.size = bounds.size
	collision_shape.shape = box

	# Every pickup uses this same scene, so each item's throw damage comes from its ItemData
	impact_damage_component.max_damage = item_data.max_throw_damage

# The box around every mesh in node (including node itself), measured in
# relative_to's space
func _get_bounds(node: Node3D, relative_to: Node3D) -> AABB:
	Log.debug("ItemPickup._get_bounds()")
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	var bounds: AABB = AABB()
	for i in meshes.size():
		var mesh_instance: MeshInstance3D = meshes[i]
		# Walk up to relative_to, since the model isn't placed in the world yet
		var transform_to_model: Transform3D = Transform3D.IDENTITY
		var current: Node3D = mesh_instance
		while current != relative_to:
			transform_to_model = current.transform * transform_to_model
			current = current.get_parent()
		var mesh_bounds: AABB = transform_to_model * mesh_instance.get_aabb()
		bounds = mesh_bounds if i == 0 else bounds.merge(mesh_bounds)
	return bounds
