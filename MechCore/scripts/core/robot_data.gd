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
