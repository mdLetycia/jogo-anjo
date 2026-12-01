class_name SaveManager
extends RefCounted
## Gerenciamento dos slots de save (3 slots em user://). Tudo estático, sem autoload.

const SLOT_COUNT := 3

static var current_slot := -1
static var data := {}


static func _path(slot: int) -> String:
	return "user://save_slot_%d.cfg" % slot


static func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(_path(slot))


static func any_save() -> bool:
	for i in SLOT_COUNT:
		if slot_exists(i):
			return true
	return false


## Resumo do slot para mostrar na tela de slots. Vazio = slot sem save.
static func get_info(slot: int) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(_path(slot)) != OK:
		return {}
	return {
		"stage": int(cfg.get_value("progress", "stage", 0)),
		"objective": str(cfg.get_value("progress", "objective", "Início")),
		"play_time": float(cfg.get_value("progress", "play_time", 0.0)),
		"saved_at": str(cfg.get_value("progress", "saved_at", "")),
	}


static func new_game(slot: int) -> void:
	current_slot = slot
	data = {
		"stage": 0,
		"objective": "Entrar em casa",
		"play_time": 0.0,
	}
	write()


static func load_game(slot: int) -> bool:
	var info := get_info(slot)
	if info.is_empty():
		return false
	current_slot = slot
	data = {
		"stage": info["stage"],
		"objective": info["objective"],
		"play_time": info["play_time"],
	}
	return true


static func write() -> void:
	if current_slot < 0:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "stage", int(data.get("stage", 0)))
	cfg.set_value("progress", "objective", str(data.get("objective", "")))
	cfg.set_value("progress", "play_time", float(data.get("play_time", 0.0)))
	var stamp := Time.get_datetime_string_from_system(false, true)
	cfg.set_value("progress", "saved_at", stamp.substr(0, 16))
	cfg.save(_path(current_slot))


static func delete_slot(slot: int) -> void:
	if slot_exists(slot):
		DirAccess.remove_absolute(_path(slot))
	if current_slot == slot:
		current_slot = -1
		data = {}
