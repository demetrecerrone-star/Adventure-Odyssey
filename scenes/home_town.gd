extends Node2D

const Roster := preload("res://characters/roster.gd")
const TownItems := preload("res://characters/town_items.gd")
const MonthlyPrizes := preload("res://characters/monthly_prizes.gd")
const Resident := preload("res://scenes/town_resident.gd")
const TownDialog := preload("res://scenes/town_dialog.gd")
const WheelDialog := preload("res://scenes/wheel_dialog.gd")
const TITLE_SCREEN := "res://scenes/title_screen.tscn"
const WALK_SPEED := 315.0
const RUN_SPEED := 480.0
const EDGE_MARGIN := 48.0
const CAMERA_RISE := 194.0
const TALK_DISTANCE := 146.0
const FOLLOW_DISTANCE := 83.0
const FRAME_SEQUENCE := [0, 1, 2, 1]
const FRAME_RATES := [3.0, 8.0, 12.0]
const SWORD_ANGLES := [0.68, 0.72, 0.83]
const SWORD_GRIPS := [
	Vector2(29, 57), Vector2(29, 56), Vector2(29, 57),
	Vector2(43, 55), Vector2(29, 56), Vector2(39, 54),
	Vector2(49, 49), Vector2(47, 46), Vector2(47, 51),
]

enum Gait { IDLE, WALK, RUN }

@onready var _hero: Node2D = %Hero
@onready var _camera: Camera2D = %TownCamera
@onready var _avatar_rig: Node2D = %AvatarRig
@onready var _rest_height: float = _avatar_rig.position.y
@onready var _dialog: TownDialog = %TownDialog
@onready var _wheel: WheelDialog = %WheelDialog
@onready var _sword: Sprite2D = %PrismaticSword
@onready var _fox: Sprite2D = %WispFox

var _roster := Roster.new()
var _character_id := ""
var _level := Roster.STARTING_LEVEL
var _body_type := 0
var _gold := TownItems.STARTING_GOLD
var _items: Dictionary = {}
var _equipment: Dictionary = {}
var _nearby_resident: Resident
var _town_size := Vector2.ZERO
var _left_held := false
var _right_held := false
var _moving_left := false
var _stride := 0.0
var _hero_gait := Gait.IDLE
var _hero_animation_time := 0.0
var _fox_gait := Gait.IDLE
var _fox_animation_time := 0.0


func _ready() -> void:
	_character_id = _roster.last_used()
	if _character_id.is_empty():
		set_physics_process(false)
		get_tree().call_deferred("change_scene_to_file", TITLE_SCREEN)
		return

	var profile: Dictionary = _roster.profiles()[_character_id]
	_body_type = profile["body"]
	var saved_level: Variant = profile.get("level")
	if saved_level is int and saved_level > 0:
		_level = saved_level
	%Appearance.display(profile)
	_refresh_inventory()
	var equipped: Variant = profile.get("town_equipment")
	if equipped is Dictionary:
		for item: String in TownItems.EQUIPMENT:
			if equipped.has(item) and _items.has(item):
				_equipment[item] = true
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
	%Wheel.add_theme_font_override("font", ThemeDB.fallback_font)
	%Talk.pressed.connect(_talk)
	%Bag.pressed.connect(_open_bag)
	%Wheel.pressed.connect(_open_wheel)
	%Menu.pressed.connect(_return_to_title)
	_dialog.purchase_requested.connect(_buy_item)
	_dialog.equipment_requested.connect(_toggle_equipment)
	_dialog.visibility_changed.connect(_dialog_visibility_changed)
	_wheel.spin_requested.connect(_spin_wheel)
	_wheel.visibility_changed.connect(_dialog_visibility_changed)
	_find_nearby_resident()
	_refresh_equipment()


func _physics_process(delta: float) -> void:
	if _overlay_open():
		return

	var keyboard := Input.get_axis("ui_left", "ui_right")
	var direction := clampf(keyboard + float(_right_held) - float(_left_held), -1.0, 1.0)
	var running: bool = %Run.button_pressed or Input.is_physical_key_pressed(KEY_SHIFT)
	var speed := RUN_SPEED if running else WALK_SPEED
	var before := _hero.position.x
	_hero.position.x = clampf(before + direction * speed * delta, EDGE_MARGIN, _town_size.x - EDGE_MARGIN)
	_camera.position.x = _hero.position.x

	var distance := absf(_hero.position.x - before)
	var gait := Gait.IDLE
	if distance > 0.0:
		gait = Gait.RUN if running else Gait.WALK
		_stride += distance * 0.09
		if not _equipment.has("prismatic_armor"):
			_avatar_rig.position.y = _rest_height - roundf(absf(sin(_stride)) * 3.0)
	else:
		_avatar_rig.position.y = _rest_height

	if not is_zero_approx(direction) and _moving_left != (direction < 0.0):
		_moving_left = direction < 0.0
		%Appearance.set_mirrored(_moving_left)
	if distance > 0.0:
		_find_nearby_resident()
	_animate_hero(gait, delta)
	if _fox.visible:
		_follow_hero(gait, delta)


func _animate_hero(gait: Gait, delta: float) -> void:
	if gait != _hero_gait:
		_hero_gait = gait
		_hero_animation_time = 0.0
	_hero_animation_time += delta
	var frame := _gait_frame(gait, _hero_animation_time)
	var armored := _equipment.has("prismatic_armor")
	%Appearance.wear_prismatic_armor(frame if armored else -1)
	if _sword.visible:
		var grip: Vector2 = SWORD_GRIPS[frame] if armored else Vector2(49 - 4 * _body_type, 55)
		if armored:
			grip.y += 3 * _body_type
		_sword.position = Vector2(64 - grip.x, grip.y) if _moving_left else grip
		_sword.flip_h = _moving_left
		_sword.rotation = SWORD_ANGLES[gait] * (-1.0 if _moving_left else 1.0)


func _follow_hero(hero_gait: Gait, delta: float) -> void:
	var target := _fox_target()
	var gap := target - _fox.position.x
	var gait := Gait.IDLE
	if absf(gap) > 2.0:
		gait = Gait.RUN if hero_gait == Gait.RUN or absf(gap) > 115.0 else Gait.WALK
		var speed := RUN_SPEED + 120.0 if gait == Gait.RUN else WALK_SPEED + 55.0
		_fox.position.x = move_toward(_fox.position.x, target, speed * delta)
		_fox.flip_h = gap < 0.0
	if gait != _fox_gait:
		_fox_gait = gait
		_fox_animation_time = 0.0
	_fox_animation_time += delta
	_fox.frame = _gait_frame(gait, _fox_animation_time)


func _fox_target() -> float:
	var follow_offset := FOLLOW_DISTANCE if _moving_left else -FOLLOW_DISTANCE
	return clampf(_hero.position.x + follow_offset, EDGE_MARGIN, _town_size.x - EDGE_MARGIN)


func _gait_frame(gait: Gait, seconds: float) -> int:
	return 3 * gait + FRAME_SEQUENCE[int(seconds * FRAME_RATES[gait]) % FRAME_SEQUENCE.size()]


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
	if _nearby_resident != null and not _overlay_open():
		_dialog.open_conversation(_nearby_resident, _level, _gold)


func _open_bag() -> void:
	if not _overlay_open():
		_dialog.open_bag(_level, _gold, _items, _equipment)


func _open_wheel() -> void:
	if not _overlay_open():
		_wheel.open_for(_roster.monthly_spin(), _character_id, _roster.diamonds())


func _overlay_open() -> bool:
	return _dialog.visible or _wheel.visible


func _dialog_visibility_changed() -> void:
	_left_held = false
	_right_held = false
	_avatar_rig.position.y = _rest_height
	var overlay := _overlay_open()
	%WalkLeft.disabled = overlay
	%WalkRight.disabled = overlay
	%Run.disabled = overlay
	%Menu.disabled = overlay
	%Bag.disabled = overlay
	%Wheel.disabled = overlay
	%Talk.visible = _nearby_resident != null and not overlay
	if overlay:
		_animate_hero(Gait.IDLE, 0.0)
		_fox.frame = 0


func _refresh_inventory() -> void:
	var inventory := _roster.town_inventory(_character_id)
	_gold = inventory["gold"]
	_items = inventory["items"]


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


func _spin_wheel() -> void:
	if not _wheel.can_spin():
		return
	var month := MonthlyPrizes.current_month()
	var index := MonthlyPrizes.prize_index(randi_range(1, MonthlyPrizes.TOTAL_WEIGHT))
	var result := _roster.claim_monthly_prize(_character_id, month, index)
	if result == ERR_ALREADY_EXISTS:
		_wheel.open_for(_roster.monthly_spin(), _character_id, _roster.diamonds())
	elif result != OK:
		_wheel.show_error("The prize could not be saved. Try spinning again.")
	else:
		_refresh_inventory()
		var claim := _roster.monthly_spin()
		_wheel.reveal(index, claim["message"], month, _roster.diamonds())


func _toggle_equipment(item: String) -> void:
	if not _dialog.is_bag_open() or not _items.has(item) or item not in TownItems.EQUIPMENT:
		return
	var next := _equipment.duplicate()
	if next.has(item):
		next.erase(item)
	else:
		next[item] = true
	if _roster.save_town_equipment(_character_id, next) != OK:
		_dialog.show_status("Could not save that equipment change.")
		return
	_equipment = next
	_refresh_equipment()
	_dialog.update_equipment(item, _equipment.has(item))


func _refresh_equipment() -> void:
	_sword.visible = _equipment.has("prismatic_sword")
	var summons_fox := _equipment.has("wisp_fox")
	if summons_fox and not _fox.visible:
		_fox.position.x = _fox_target()
		_fox.flip_h = _moving_left
		_fox.frame = 0
	_fox.visible = summons_fox
	_animate_hero(Gait.IDLE, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()
	elif event.is_action_pressed("ui_accept") and not _overlay_open() and _nearby_resident != null:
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
	if _wheel.visible:
		_wheel.dismiss()
	elif _dialog.visible:
		_dialog.hide()
	else:
		_return_to_title()


func _return_to_title() -> void:
	get_tree().change_scene_to_file(TITLE_SCREEN)
