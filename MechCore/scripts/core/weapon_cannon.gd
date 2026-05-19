class_name WeaponCannon
extends WeaponBase

func _ready() -> void:
	weapon_id = "cannon_mk1"
	super._ready()

func _do_fire() -> void:
	var proj := _get_pooled_projectile()
	if proj == null:
		return
	var d := _data
	proj.speed     = d.get("projectile_speed", 40.0)
	proj.damage    = d.get("damage", 80.0)
	proj.knockback = d.get("knockback", 15.0)
	proj.max_range = d.get("range", 30.0)
	var muzzle := $Muzzle if has_node("Muzzle") else self
	proj.launch(muzzle.global_position, -muzzle.global_transform.basis.z, _owner_robot)
