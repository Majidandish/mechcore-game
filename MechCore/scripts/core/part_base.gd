class_name PartBase
extends Node3D

## Base class for all robot parts.
## Handles visual feedback on damage and destruction state.

@export var part_id: String = ""
@export var slot_type: String = ""   ## "core", "legs", "arm_left", etc.

var is_broken: bool = false

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D if has_node("MeshInstance3D") else null

func _ready() -> void:
	GameEvents.part_damaged.connect(_on_part_damaged)
	GameEvents.part_destroyed.connect(_on_part_destroyed)

func _on_part_damaged(robot: Node, slot: String, damage: float) -> void:
	## React only to damage on this specific part
	if robot != get_parent().get_parent():
		return
	if slot != slot_type:
		return
	_flash_damage()

func _on_part_destroyed(robot: Node, slot: String) -> void:
	if robot != get_parent().get_parent():
		return
	if slot != slot_type:
		return
	is_broken = true
	_show_destroyed()

func _flash_damage() -> void:
	if mesh_instance == null:
		return
	## Quick red flash tween
	var tween := create_tween()
	var mat := mesh_instance.get_surface_override_material(0)
	if mat == null:
		mat = StandardMaterial3D.new()
		mesh_instance.set_surface_override_material(0, mat)
	tween.tween_property(mat, "albedo_color", Color.RED, 0.05)
	tween.tween_property(mat, "albedo_color", Color.WHITE, 0.15)

func _show_destroyed() -> void:
	if mesh_instance:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.2, 0.2)
		mat.emission_enabled = true
		mat.emission = Color(1, 0.3, 0)
		mesh_instance.set_surface_override_material(0, mat)
