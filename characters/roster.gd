extends RefCounted

const Appearance := preload("res://characters/appearance.gd")
const MonthlyPrizes := preload("res://characters/monthly_prizes.gd")
const TownItems := preload("res://characters/town_items.gd")
const STARTING_LEVEL := 1
const SAVE_FILE := "user://odyssey_characters.cfg"
const PENDING_FILE := "user://odyssey_characters.cfg.tmp"

var _entries: Dictionary = {}
var _last_used := ""
var _monthly_spin: Dictionary = {}
var _diamonds := 0
var _load_error: Error


func _init() -> void:
	_load()


func _load() -> void:
	var config := ConfigFile.new()
	_load_error = config.load(SAVE_FILE)
	if _load_error == ERR_FILE_NOT_FOUND:
		_entries = {}
		_last_used = ""
		_monthly_spin = {}
		_diamonds = 0
		_load_error = OK
	if _load_error != OK:
		return

	var entries: Variant = config.get_value("roster", "characters", {})
	var last_used: Variant = config.get_value("roster", "last_used", "")
	var spin: Variant = config.get_value("roster", "monthly_spin", {})
	var diamonds: Variant = config.get_value("roster", "diamonds", 0)
	if entries is Dictionary and last_used is String:
		_entries = entries
		_last_used = last_used
		_monthly_spin = spin if spin is Dictionary else {}
		_diamonds = diamonds if diamonds is int and diamonds >= 0 else 0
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


func monthly_spin() -> Dictionary:
	return _monthly_spin.duplicate()


func diamonds() -> int:
	return _diamonds


func town_inventory(key: String) -> Dictionary:
	return TownItems.inventory_from_profile(_entries.get(key, {}))


func claim_monthly_prize(key: String, month: int, prize: int) -> Error:
	_load()
	if _load_error != OK:
		return _load_error
	if month <= int(_monthly_spin.get("month", 0)):
		return ERR_ALREADY_EXISTS
	if not Appearance.is_valid(_entries.get(key)):
		return ERR_DOES_NOT_EXIST
	if prize < 0 or prize >= MonthlyPrizes.PRIZES.size():
		return ERR_INVALID_PARAMETER

	var inventory := town_inventory(key)
	var unique_item: String = MonthlyPrizes.PRIZES[prize].get("unique", "")
	var already_owned := not unique_item.is_empty() and _owns_wheel_prize(unique_item)
	var reward := MonthlyPrizes.grant(prize, inventory["gold"], inventory["items"], already_owned)
	var claim := {"month": month, "prize": prize, "character": key, "message": reward["message"]}
	var next := _entries.duplicate(true)
	next[key]["town_inventory"] = {"gold": reward["gold"], "items": reward["items"]}
	return _save(next, _last_used, claim, reward["diamonds"])


func _owns_wheel_prize(item: String) -> bool:
	for profile: Variant in _entries.values():
		if Appearance.is_valid(profile) and TownItems.inventory_from_profile(profile)["items"].has(item):
			return true
	return false


func save_town_inventory(key: String, gold: int, items: Dictionary) -> Error:
	if not Appearance.is_valid(_entries.get(key)):
		return ERR_DOES_NOT_EXIST
	if gold < 0:
		return ERR_INVALID_DATA

	var next := _entries.duplicate(true)
	next[key]["town_inventory"] = {"gold": gold, "items": items.duplicate()}
	return _save(next, _last_used)


func save_town_equipment(key: String, equipment: Dictionary) -> Error:
	if not Appearance.is_valid(_entries.get(key)):
		return ERR_DOES_NOT_EXIST

	var next := _entries.duplicate(true)
	next[key]["town_equipment"] = equipment.duplicate()
	return _save(next, _last_used)


func _save(entries: Dictionary, last: String, claim: Dictionary = {}, diamonds_earned: int = 0) -> Error:
	if _load_error != OK:
		return _load_error

	var config := ConfigFile.new()
	config.set_value("roster", "characters", entries)
	config.set_value("roster", "last_used", last)
	var spin := _monthly_spin if claim.is_empty() else claim
	config.set_value("roster", "monthly_spin", spin)
	config.set_value("roster", "diamonds", _diamonds + diamonds_earned)
	var result := config.save(PENDING_FILE)
	if result == OK:
		result = DirAccess.rename_absolute(PENDING_FILE, SAVE_FILE)
	if result == OK:
		_entries = entries
		_last_used = last
		_monthly_spin = spin
		_diamonds += diamonds_earned
	return result
