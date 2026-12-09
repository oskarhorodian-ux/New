extends RefCounted
class_name SaveSystem

const SAVE_PATH := "user://blox_roulette_save.cfg"
const BACKUP_PATH := "user://blox_roulette_save_backup.cfg"

static func save_progress(data: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for key in data.keys():
		cfg.set_value("progress", str(key), data[key])
	var result := cfg.save(SAVE_PATH)
	if result == OK:
		# Keep a second copy so a damaged primary save can be recovered.
		cfg.save(BACKUP_PATH)

static func load_progress() -> Dictionary:
	var cfg := ConfigFile.new()
	var result := cfg.load(SAVE_PATH)
	if result != OK:
		result = cfg.load(BACKUP_PATH)
	if result != OK:
		return {"coins": 0, "wins": 0, "games": 0, "streak": 0, "best": 0, "sfx_enabled": true}
	return {
		"coins": int(cfg.get_value("progress", "coins", 0)),
		"wins": int(cfg.get_value("progress", "wins", 0)),
		"games": int(cfg.get_value("progress", "games", 0)),
		"streak": int(cfg.get_value("progress", "streak", 0)),
		"best": int(cfg.get_value("progress", "best", 0)),
		"owned_guns": cfg.get_value("progress", "owned_guns", ["classic"]),
		"owned_accessories": cfg.get_value("progress", "owned_accessories", []),
		"equipped_gun": str(cfg.get_value("progress", "equipped_gun", "classic")),
		"equipped_accessory": str(cfg.get_value("progress", "equipped_accessory", "")),
		"sfx_enabled": bool(cfg.get_value("progress", "sfx_enabled", true))
	}
