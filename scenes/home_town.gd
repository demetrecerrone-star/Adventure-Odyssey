extends Node2D

const Roster := preload("res://characters/roster.gd")
const TownItems := preload("res://characters/town_items.gd")
const Resident := preload("res://scenes/town_resident.gd")
const TownDialog := preload("res://scenes/town_dialog.gd")
const TITLE_SCREEN := "res://scenes/title_screen.tscn"
const WALK_SPEED := 315.0
const EDGE_MARGIN := 48.0
const CAMERA_RISE := 194.0
const TALK_DISTANCE := 146.0

@onready var _hero: Node2D = %Hero
@onready var _camera: Camera2D = %TownCamera
@onready var _avatar_rig: Node2D = %AvatarRig
@onready var _rest_height: float = _avatar_rig.position.y
@onready var _dialog: TownDialog = %TownDialog

var _roster := Roster.new()
var _character_id := ""
var _level := Roster.STARTING_LEVEL
var _gold := TownItems.STARTING_GOLD
var _items: Dictionary = {}
var _nearby_resident: Resident
var _town_size := Vector2.ZERO
var _left_held := false
var _right_held := false
var _moving_left := false
var _stride := 0.0


func _ready() -> void:
	_character_id = _roster.last_used()
	if _character_id.is_empty():
		set_physics_process(false)
		get_tree().call_deferred("change_scene_to_file", TITLE_SCREEN)
		return

	var profile: Dictionary = _roster.profiles()[_character_id]
	var saved_level: Variant = profile.get("level")
	if saved_level is int and saved_level > 0:
		_level = saved_level
	%Appearance.display(profile)
	_restore_inventory(profile)
	_town_size = %TownPanorama.texture.get_size() * %TownPanorama.scale
	_camera.limit_right = floori(_town_size.x)
	_camera.limit_bottom = floori(_town_size.y)
	_camera.position = _hero.position - Vector2(0.0, CAMERA_RISE)
	_camera.make_current()
	_camera.force_update_scroll()

	%WalkLeft.button_down.connect(func() -> void: _left_held = true)
	%WalkLeft.button_up.connect(func() -> void: _left_held = false)
	%WalkRight.button_down.connect(func() -> void: _right_held = true)
	%WalkRight.button_up.connect(func() -> void: _right_held = false)
	%Talk.add_theme_font_override("font", ThemeDB.fallback_font)
	%Talk.pressed.connect(_talk)
	%Bag.pressed.connect(_open_bag)
	%Menu.pressed.connect(_return_to_title)
	_dialog.purchase_requested.connect(_buy_item)
	_dialog.visibility_changed.connect(_dialog_visibility_changed)
	_find_nearby_resident()


func _physics_process(delta: float) -> void:
	if _dialog.visible:
		return

	var keyboard := Input.get_axis("ui_left", "ui_right")
	var direction := clampf(keyboard + float(_right_held) - float(_left_held), -1.0, 1.0)
	var before := _hero.position.x
	_hero.position.x = clampf(before + direction * WALK_SPEED * delta, EDGE_MARGIN, _town_size.x - EDGE_MARGIN)
	_camera.position.x = _hero.position.x

	var distance := absf(_hero.position.x - before)
	if distance > 0.0:
		_stride += distance * 0.09
		_avatar_rig.position.y = _rest_height - roundf(absf(sin(_stride)) * 3.0)
	else:
		_avatar_rig.position.y = _rest_height

	if not is_zero_approx(direction) and _moving_left != (direction < 0.0):
		_moving_left = direction < 0.0
		%Appearance.set_mirrored(_moving_left)
	if distance > 0.0:
		_find_nearby_resident()


func _find_nearby_resident() -> void:
	var best: Resident
	var closest := TALK_DISTANCE
	for resident: Resident in %Residents.get_children():
		var distance := absf(resident.position.x - _hero.position.x)
		if distance < closest:
			closest = distance
			best = resident
	_nearby_resident = best
	%Talk.visible = best != null
	if best != null:
		%Talk.text = "Talk to %s" % best.display_name


func _talk() -> void:
	if _nearby_resident != null and not _dialog.visible:
		_dialog.open_conversation(_nearby_resident, _level, _gold)


func _open_bag() -> void:
	if not _dialog.visible:
		_dialog.open_bag(_level, _gold, _items)


func _dialog_visibility_changed() -> void:
	_left_held = false
	_right_held = false
	_avatar_rig.position.y = _rest_height
	%WalkLeft.disabled = _dialog.visible
	%WalkRight.disabled = _dialog.visible
	%Menu.disabled = _dialog.visible
	%Bag.disabled = _dialog.visible
	%Talk.visible = _nearby_resident != null and not _dialog.visible


func _restore_inventory(profile: Dictionary) -> void:
	var inventory: Variant = profile.get("town_inventory")
	if not inventory is Dictionary:
		return
	var saved_gold: Variant = inventory.get("gold")
	if saved_gold is int and saved_gold >= 0:
		_gold = saved_gold
	var saved_items: Variant = inventory.get("items")
	if saved_items is Dictionary:
		for key: Variant in saved_items:
			var count: Variant = saved_items[key]
			if key is String and count is int and count > 0:
				_items[key] = count


func _buy_item(item: String) -> void:
	if not _dialog.is_shopping() or _nearby_resident == null or not _nearby_resident.stock.has(item):
		return
	var offer: Dictionary = TownItems.CATALOG[item]
	var required_level: int = offer.get("level", 1)
	if _level < required_level:
		_dialog.show_status("%s requires level %d." % [offer["name"], required_level])
		return
	var price: int = offer["price"]
	if price > _gold:
		_dialog.show_status("You need more gold for that.")
		return

	var next_items := _items.duplicate()
	next_items[item] = int(next_items.get(item, 0)) + 1
	if _roster.save_town_inventory(_character_id, _gold - price, next_items) != OK:
		_dialog.show_status("The purchase could not be saved. Try again.")
		return

	_gold -= price
	_items = next_items
	_dialog.update_shop(_gold)
	_dialog.show_status("%s added to your bag." % offer["name"])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()
	elif event.is_action_pressed("ui_accept") and not _dialog.visible and _nearby_resident != null:
		get_viewport().set_input_as_handled()
		_talk()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_left_held = false
			_right_held = false
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if is_node_ready():
				_go_back()


func _go_back() -> void:
	if _dialog.visible:
		_dialog.hide()
	else:
		_return_to_title()


func _return_to_title() -> void:
	get_tree().change_scene_to_file(TITLE_SCREEN)
