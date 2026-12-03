extends Node

## Stable-ID checkpoint persistence for The Last Light.
## The save file deliberately stores progression data, never scene node paths.

const SAVE_PATH := "user://the_last_light_save.cfg"

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_progress(data: Dictionary) -> void:
	var config := ConfigFile.new()
	for key in data.keys():
		config.set_value("progress", str(key), data[key])
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save The Last Light progress: %s" % error)

func load_progress() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return {}
	var result: Dictionary = {}
	for key in config.get_section_keys("progress"):
		result[key] = config.get_value("progress", key)
	return result

func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
