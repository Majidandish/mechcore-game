class_name WeaponLaser
extends WeaponBase

func _ready() -> void:
	weapon_id = "laser_mk1"
	super._ready()

func _do_fire() -> void:
	var proj := _get_pooled_projectile()
	if proj == null:
		return
	var db: PartsDatabase = get_node("/root/PartsDatabase")
	var d := _data
	proj.speed     = d.get("projectile_speed", 60.0)
	proj.damage    = d.get("damage", 25.0)
	proj.knockback = d.get("knockback", 2.0)
	proj.max_range = d.get("range", 40.0)
	var muzzle := $Muzzle if has_node("Muzzle") else self
	proj.launch(muzzle.global_position, -muzzle.global_transform.basis.z, _owner_robot)
