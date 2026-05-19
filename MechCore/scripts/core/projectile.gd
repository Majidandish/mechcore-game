class_name Projectile
extends Area3D

## Poolable projectile. Activated by weapons, auto-returns to pool.

var speed:      float = 50.0
var damage:     float = 20.0
var knockback:  float = 5.0
var max_range:  float = 40.0
var owner_robot: RobotController

var _travel:    float = 0.0
var _direction: Vector3 = Vector3.FORWARD

func launch(from: Vector3, direction: Vector3, owner: RobotController) -> void:
	global_position = from
	_direction      = direction.normalized()
	_travel         = 0.0
	owner_robot     = owner
	visible         = true
	set_process(true)

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	set_process(false)

func _process(delta: float) -> void:
	var move := _direction * speed * delta
	global_position += move
	_travel += move.length()
	if _travel >= max_range:
		_return_to_pool()

func _on_area_entered(area: Area3D) -> void:
	pass  ## Optionally handle shield collisions

func _on_body_entered(body: Node3D) -> void:
	if body == owner_robot:
		return
	if body is RobotController:
		var target := body as RobotController
		var combat: CombatSystem = get_node_or_null("/root/CombatSystem")
		if combat:
			combat.resolve_hit(target, damage, global_position, _direction, owner_robot)
	_return_to_pool()

func _return_to_pool() -> void:
	visible = false
	set_process(false)
	global_position = Vector3(0, -100, 0)  ## Park below arena
