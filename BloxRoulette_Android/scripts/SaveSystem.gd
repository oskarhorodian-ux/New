extends RefCounted
class_name SaveSystem

const SAVE_PATH := "user://blox_roulette_save.cfg"

static func save_progress(data: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for key in data.keys():
		cfg.set_value("progress", str(key), data[key])
	cfg.save(SAVE_PATH)

static func load_progress() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return {"coins": 0, "wins": 0, "games": 0}
	return {
		"coins": int(cfg.get_value("progress", "coins", 0)),
		"wins": int(cfg.get_value("progress", "wins", 0)),
		"games": int(cfg.get_value("progress", "games", 0))
	}
