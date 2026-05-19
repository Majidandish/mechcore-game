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
