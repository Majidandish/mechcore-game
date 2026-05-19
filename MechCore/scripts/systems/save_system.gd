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
