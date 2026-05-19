#!/bin/bash
# ============================================================
# MECH//CORE - Phase 2: Core Scripts
# ============================================================

echo "🔥 MECH//CORE Builder — Phase 2: Core Scripts"
echo "================================================"

cd MechCore

# ── scripts/core/robot_data.gd ───────────────────────────────
cat > scripts/core/robot_data.gd << 'EOF'
class_name RobotData
extends Resource

## Holds the complete build definition of a robot.
## Serializable to/from JSON for save & share system.

@export var build_name: String = "Unnamed Build"
@export var core_id: String = "core_light_v1"
@export var head_id: String = ""
@export var arm_left_id: String = "arm_light_v1"
@export var arm_right_id: String = "arm_light_v1"
@export var legs_id: String = "legs_biped_v1"
@export var weapon_id: String = "laser_mk1"
@export var utility_id: String = ""

## Computed stats — recalculated whenever parts change.
var total_weight: float = 0.0
var max_energy: float = 0.0
var energy_regen: float = 0.0
var max_heat: float = 0.0
var heat_dissipation: float = 0.0
var total_armor: float = 0.0
var move_speed: float = 0.0
var stability: float = 0.0
var can_jump: bool = false
var jump_force: float = 0.0

## Runtime state
var current_energy: float = 0.0
var current_heat: float = 0.0
var is_overheated: bool = false
var is_energy_empty: bool = false

static func from_json(json_string: String) -> RobotData:
	var data := RobotData.new()
	var parsed = JSON.parse_string(json_string)
	if parsed == null:
		push_error("RobotData: Invalid JSON string")
		return data
	data.build_name  = parsed.get("build_name", "Unnamed")
	data.core_id     = parsed.get("core", "core_light_v1")
	data.head_id     = parsed.get("head", "")
	data.arm_left_id = parsed.get("arm_left", "arm_light_v1")
	data.arm_right_id= parsed.get("arm_right", "arm_light_v1")
	data.legs_id     = parsed.get("legs", "legs_biped_v1")
	data.weapon_id   = parsed.get("weapon", "laser_mk1")
	data.utility_id  = parsed.get("utility", "")
	return data

func to_json() -> String:
	var dict := {
		"build_name": build_name,
		"core":       core_id,
		"head":       head_id,
		"arm_left":   arm_left_id,
		"arm_right":  arm_right_id,
		"legs":       legs_id,
		"weapon":     weapon_id,
		"utility":    utility_id
	}
	return JSON.stringify(dict)

func to_share_code() -> String:
	## Generates a compact base64 share code.
	var json := to_json()
	var bytes := json.to_utf8_buffer()
	return Marshalls.raw_to_base64(bytes)

static func from_share_code(code: String) -> RobotData:
	var bytes := Marshalls.base64_to_raw(code)
	var json := bytes.get_string_from_utf8()
	return from_json(json)
EOF

echo "✅ robot_data.gd"

# ── scripts/core/parts_database.gd ──────────────────────────
cat > scripts/core/parts_database.gd << 'EOF'
class_name PartsDatabase
extends Node

## Singleton. Loads robot_parts.json once and provides lookups.

const PARTS_FILE := "res://data/robot_parts.json"

var _data: Dictionary = {}

func _ready() -> void:
	_load()

func _load() -> void:
	var file := FileAccess.open(PARTS_FILE, FileAccess.READ)
	if file == null:
		push_error("PartsDatabase: Cannot open " + PARTS_FILE)
		return
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if parsed == null:
		push_error("PartsDatabase: JSON parse error")
		return
	_data = parsed
	print("PartsDatabase: Loaded %d categories" % _data.size())

func get_part(category: String, id: String) -> Dictionary:
	if _data.has(category) and _data[category].has(id):
		return _data[category][id]
	push_warning("PartsDatabase: Part not found [%s/%s]" % [category, id])
	return {}

func get_core(id: String)   -> Dictionary: return get_part("cores",   id)
func get_legs(id: String)   -> Dictionary: return get_part("legs",    id)
func get_arm(id: String)    -> Dictionary: return get_part("arms",    id)
func get_weapon(id: String) -> Dictionary: return get_part("weapons", id)
func get_head(id: String)   -> Dictionary: return get_part("heads",   id)

func all_ids(category: String) -> Array:
	if _data.has(category):
		return _data[category].keys()
	return []
EOF

echo "✅ parts_database.gd"

# ── scripts/core/game_events.gd ─────────────────────────────
cat > scripts/core/game_events.gd << 'EOF'
class_name GameEvents
extends Node

## Central event bus — decouples all systems.
## Usage: GameEvents.part_destroyed.emit(node, "arm_left")

signal part_destroyed(robot: Node, part_slot: String)
signal part_damaged(robot: Node, part_slot: String, damage: float)
signal robot_destroyed(robot: Node)
signal robot_overheated(robot: Node)
signal robot_energy_empty(robot: Node)
signal match_started()
signal match_ended(winner: Node)
signal match_timer_tick(seconds_left: float)
signal build_saved(build_name: String)
signal build_loaded(robot_data: RobotData)
EOF

echo "✅ game_events.gd"

# ── scripts/physics/robot_physics.gd ───────────────────────
cat > scripts/physics/robot_physics.gd << 'EOF'
class_name RobotPhysics
extends Node

## Computes and applies physics-based stats for a robot.
## Attached to the robot's root node.

const BALANCE_CFG := "res://data/balance_config.json"

var _cfg: Dictionary = {}
var _robot_data: RobotData
var _body: RigidBody3D

## Per-frame computed
var speed_multiplier: float = 1.0
var is_overloaded: bool = false
var is_critical_overload: bool = false

func _ready() -> void:
	_load_config()

func _load_config() -> void:
	var file := FileAccess.open(BALANCE_CFG, FileAccess.READ)
	if file:
		_cfg = JSON.parse_string(file.get_as_text()).get("physics", {})
		file.close()

func initialize(robot_data: RobotData, body: RigidBody3D) -> void:
	_robot_data = robot_data
	_body = body
	_compute_stats()

func _compute_stats() -> void:
	if _robot_data == null:
		return

	var db: PartsDatabase = get_node("/root/PartsDatabase")
	var core   := db.get_core(_robot_data.core_id)
	var legs   := db.get_legs(_robot_data.legs_id)
	var arm_l  := db.get_arm(_robot_data.arm_left_id)
	var arm_r  := db.get_arm(_robot_data.arm_right_id)
	var weapon := db.get_weapon(_robot_data.weapon_id)

	_robot_data.total_weight = (
		core.get("weight", 20.0) +
		legs.get("weight", 15.0) +
		arm_l.get("weight", 8.0) +
		arm_r.get("weight", 8.0) +
		weapon.get("weight", 5.0)
	)

	_robot_data.max_energy       = core.get("max_energy", 100.0)
	_robot_data.energy_regen     = core.get("energy_regen", 5.0)
	_robot_data.max_heat         = core.get("max_heat", 80.0)
	_robot_data.heat_dissipation = core.get("heat_dissipation", 3.0)
	_robot_data.total_armor      = core.get("armor", 30.0) + arm_l.get("armor", 15.0) + arm_r.get("armor", 15.0)
	_robot_data.move_speed       = legs.get("speed", 8.0)
	_robot_data.stability        = legs.get("stability", 0.8)
	_robot_data.can_jump         = legs.get("can_jump", false)
	_robot_data.jump_force       = legs.get("jump_force", 0.0)
	_robot_data.current_energy   = _robot_data.max_energy
	_robot_data.current_heat     = 0.0

	## Apply mass to RigidBody
	if _body:
		_body.mass = _robot_data.total_weight

	_evaluate_load()

func _evaluate_load() -> void:
	var overload_t: float = _cfg.get("overload_threshold", 1.2)
	var critical_t: float = _cfg.get("critical_overload", 1.5)
	var legs_capacity := _robot_data.move_speed * 5.0  # proxy for load capacity

	var load_ratio := _robot_data.total_weight / max(legs_capacity, 1.0)
	is_overloaded = load_ratio > overload_t
	is_critical_overload = load_ratio > critical_t

	if is_critical_overload:
		speed_multiplier = _cfg.get("overload_speed_penalty", 0.4)
	elif is_overloaded:
		speed_multiplier = 0.7
	else:
		speed_multiplier = 1.0

func process_energy(delta: float, consuming: bool, weapon_cost: float = 0.0) -> void:
	if _robot_data == null:
		return
	var legs_cost: float = _cfg.get("energy_empty_penalty", 0.6) * 0.5
	if consuming:
		_robot_data.current_energy -= (legs_cost + weapon_cost) * delta
	_robot_data.current_energy += _robot_data.energy_regen * delta
	_robot_data.current_energy = clamp(_robot_data.current_energy, 0.0, _robot_data.max_energy)
	_robot_data.is_energy_empty = _robot_data.current_energy <= 0.0

func process_heat(delta: float, heat_input: float = 0.0) -> void:
	if _robot_data == null:
		return
	_robot_data.current_heat += heat_input * delta
	_robot_data.current_heat -= _robot_data.heat_dissipation * delta
	_robot_data.current_heat = clamp(_robot_data.current_heat, 0.0, _robot_data.max_heat)
	_robot_data.is_overheated = _robot_data.current_heat >= _robot_data.max_heat

func apply_knockback(impulse: Vector3) -> void:
	if _body:
		_body.apply_central_impulse(impulse)
EOF

echo "✅ robot_physics.gd"

# ── scripts/systems/robot_assembler.gd ──────────────────────
cat > scripts/systems/robot_assembler.gd << 'EOF'
class_name RobotAssembler
extends Node

## Instantiates a full robot scene from a RobotData resource.
## Returns a ready-to-use Node3D robot.

const PART_SCENE_MAP := {
	"core_light_v1":  "res://scenes/parts/core_light.tscn",
	"core_heavy_v1":  "res://scenes/parts/core_heavy.tscn",
	"legs_biped_v1":  "res://scenes/parts/legs_biped.tscn",
	"legs_spider_v1": "res://scenes/parts/legs_spider.tscn",
	"legs_tank_v1":   "res://scenes/parts/legs_tank.tscn",
	"arm_light_v1":   "res://scenes/parts/arm_light.tscn",
	"arm_heavy_v1":   "res://scenes/parts/arm_heavy.tscn",
	"laser_mk1":      "res://scenes/weapons/laser_mk1.tscn",
	"cannon_mk1":     "res://scenes/weapons/cannon_mk1.tscn",
	"minigun_mk1":    "res://scenes/weapons/minigun_mk1.tscn",
	"head_sensor_v1": "res://scenes/parts/head_sensor.tscn"
}

func assemble(robot_data: RobotData, is_player: bool = true) -> Node3D:
	## Load the base robot scene
	var robot_scene: PackedScene = load("res://scenes/robot/robot_base.tscn")
	if robot_scene == null:
		push_error("RobotAssembler: robot_base.tscn not found")
		return null

	var robot: Node3D = robot_scene.instantiate()
	robot.set_meta("robot_data", robot_data)
	robot.set_meta("is_player", is_player)

	## Attach core
	_attach_part(robot, robot_data.core_id, "SocketCore")

	## Attach legs
	_attach_part(robot, robot_data.legs_id, "SocketLegs")

	## Attach arms
	_attach_part(robot, robot_data.arm_left_id,  "SocketArmLeft")
	_attach_part(robot, robot_data.arm_right_id, "SocketArmRight")

	## Attach weapon
	_attach_part(robot, robot_data.weapon_id, "SocketWeapon")

	## Attach head if present
	if robot_data.head_id != "":
		_attach_part(robot, robot_data.head_id, "SocketHead")

	## Initialize physics component
	var physics_node := robot.get_node_or_null("RobotPhysics")
	if physics_node:
		var body := robot.get_node_or_null("Body") as RigidBody3D
		physics_node.initialize(robot_data, body)

	return robot

func _attach_part(robot: Node3D, part_id: String, socket_name: String) -> void:
	if part_id == "":
		return
	var socket: Node3D = robot.get_node_or_null(socket_name)
	if socket == null:
		push_warning("RobotAssembler: Socket '%s' not found on robot" % socket_name)
		return

	var path: String = PART_SCENE_MAP.get(part_id, "")
	if path == "":
		push_warning("RobotAssembler: No scene mapped for part '%s'" % part_id)
		return

	var scene: PackedScene = load(path)
	if scene == null:
		push_warning("RobotAssembler: Scene not found: %s" % path)
		return

	var part_node: Node3D = scene.instantiate()
	part_node.set_meta("part_id", part_id)
	part_node.set_meta("socket_slot", socket_name)
	socket.add_child(part_node)
EOF

echo "✅ robot_assembler.gd"

# ── scripts/systems/save_system.gd ──────────────────────────
cat > scripts/systems/save_system.gd << 'EOF'
class_name SaveSystem
extends Node

const SAVE_DIR := "user://builds/"
const MAX_SAVES := 10

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

func save_build(robot_data: RobotData) -> bool:
	var filename := SAVE_DIR + robot_data.build_name.replace(" ", "_") + ".json"
	var file := FileAccess.open(filename, FileAccess.WRITE)
	if file == null:
		push_error("SaveSystem: Cannot write to " + filename)
		return false
	file.store_string(robot_data.to_json())
	file.close()
	GameEvents.build_saved.emit(robot_data.build_name)
	print("SaveSystem: Saved '%s'" % robot_data.build_name)
	return true

func load_build(build_name: String) -> RobotData:
	var filename := SAVE_DIR + build_name.replace(" ", "_") + ".json"
	var file := FileAccess.open(filename, FileAccess.READ)
	if file == null:
		push_error("SaveSystem: Cannot read " + filename)
		return null
	var text := file.get_as_text()
	file.close()
	var data := RobotData.from_json(text)
	GameEvents.build_loaded.emit(data)
	return data

func list_builds() -> Array[String]:
	var builds: Array[String] = []
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return builds
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if fname.ends_with(".json"):
			builds.append(fname.replace(".json", "").replace("_", " "))
		fname = dir.get_next()
	dir.list_dir_end()
	return builds

func delete_build(build_name: String) -> void:
	var filename := SAVE_DIR + build_name.replace(" ", "_") + ".json"
	DirAccess.remove_absolute(filename)
EOF

echo "✅ save_system.gd"

echo ""
echo "🎉 Phase 2 Complete! Core scripts written."
echo "   Run mechcore_phase3.sh next."
