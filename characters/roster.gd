extends RefCounted

const Appearance := preload("res://characters/appearance.gd")
const STARTING_LEVEL := 1
const SAVE_FILE := "user://odyssey_characters.cfg"
const PENDING_FILE := "user://odyssey_characters.cfg.tmp"

var _entries: Dictionary = {}
var _last_used := ""
var _load_error: Error


func _init() -> void:
	var config := ConfigFile.new()
	_load_error = config.load(SAVE_FILE)
	if _load_error == ERR_FILE_NOT_FOUND:
		_load_error = OK
	if _load_error != OK:
		return

	var entries: Variant = config.get_value("roster", "characters", {})
	var last_used: Variant = config.get_value("roster", "last_used", "")
	if entries is Dictionary and last_used is String:
		_entries = entries
		_last_used = last_used
	else:
		_load_error = ERR_FILE_CORRUPT


func profiles() -> Dictionary:
	var valid := {}
	for key in _entries:
		if key is String and Appearance.is_valid(_entries[key]):
			valid[key] = _entries[key].duplicate(true)
	return valid


func last_used() -> String:
	var valid := profiles()
	if valid.has(_last_used):
		return _last_used
	if valid.is_empty():
		return ""
	return valid.keys().back()


func create_character(profile: Dictionary) -> Error:
	if not Appearance.is_valid(profile):
		return ERR_INVALID_DATA

	var next := _entries.duplicate(true)
	var key := Crypto.new().generate_random_bytes(16).hex_encode()
	if key.is_empty() or next.has(key):
		return ERR_CANT_CREATE
	next[key] = profile.duplicate(true)
	next[key]["level"] = STARTING_LEVEL
	return _save(next, key)


func select_character(key: String) -> Error:
	if not Appearance.is_valid(_entries.get(key)):
		return ERR_DOES_NOT_EXIST
	if key == _last_used:
		return OK
	return _save(_entries, key)


func save_town_inventory(key: String, gold: int, items: Dictionary) -> Error:
	if not Appearance.is_valid(_entries.get(key)):
		return ERR_DOES_NOT_EXIST
	if gold < 0:
		return ERR_INVALID_DATA

	var next := _entries.duplicate(true)
	next[key]["town_inventory"] = {"gold": gold, "items": items.duplicate()}
	return _save(next, _last_used)


func _save(entries: Dictionary, last: String) -> Error:
	if _load_error != OK:
		return _load_error

	var config := ConfigFile.new()
	config.set_value("roster", "characters", entries)
	config.set_value("roster", "last_used", last)
	var result := config.save(PENDING_FILE)
	if result == OK:
		result = DirAccess.rename_absolute(PENDING_FILE, SAVE_FILE)
	if result == OK:
		_entries = entries
		_last_used = last
	return result
