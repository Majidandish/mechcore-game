class_name WeaponBase
extends Node3D

## Abstract base for all weapons.

@export var weapon_id: String = ""
var _data: Dictionary = {}
var _owner_robot: RobotController

## Object pool for projectiles
var _pool: Array[Node3D] = []
const POOL_SIZE := 10

func _ready() -> void:
	var db: PartsDatabase = get_node("/root/PartsDatabase")
	_data = db.get_weapon(weapon_id)
	_init_pool()

func _init_pool() -> void:
	var proj_scene_path := _get_projectile_scene_path()
	if proj_scene_path == "":
		return
	var scene: PackedScene = load(proj_scene_path)
	if scene == null:
		return
	for i in POOL_SIZE:
		var p: Node3D = scene.instantiate()
		p.visible = false
		add_child(p)
		_pool.append(p)

func _get_projectile_scene_path() -> String:
	return "res://scenes/weapons/projectile.tscn"

func fire(owner_robot: RobotController) -> void:
	_owner_robot = owner_robot
	_do_fire()

func _do_fire() -> void:
	## Override in subclasses
	pass

func _get_pooled_projectile() -> Node3D:
	for p in _pool:
		if not p.visible:
			return p
	return null
