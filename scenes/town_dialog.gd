extends Control

signal purchase_requested(item: String)
signal equipment_requested(item: String)

const TownItems := preload("res://characters/town_items.gd")
const Resident := preload("res://scenes/town_resident.gd")
const MAX_LIST_HEIGHT := 338.0
const TUTORIAL := [
	["Move and jump", "Tilt the stick to walk. Push up to jump, or hold down on a platform you can drop through. Tap Run to change speed."],
	["Meet the townsfolk", "Walk close to someone and tap Talk when their name appears. Check the market for supplies and the smithy for gear."],
	["Check your bag", "Tap Bag to see your gold and what you're carrying. Anything you buy stays with this character when you leave."],
]

enum Page { CONVERSATION, TUTORIAL, SHOP, BAG }

var _page := Page.CONVERSATION
var _resident: Resident
var _level := 1
var _gold := 0
var _tutorial_page := 0
var _buy_buttons: Dictionary = {}
var _equipment_buttons: Dictionary = {}


func _ready() -> void:
	for button: Button in [%Action, %Close]:
		button.add_theme_font_override("font", ThemeDB.fallback_font)
	%Action.pressed.connect(_advance)
	%Close.pressed.connect(hide)


func open_conversation(resident: Resident, level: int, gold: int) -> void:
	_resident = resident
	_level = level
	_gold = gold
	var action := ""
	if resident.teaches_controls:
		action = "Show me around"
	elif not resident.stock.is_empty():
		action = "Browse goods"
	_present(Page.CONVERSATION, resident.display_name, resident.role, resident.greeting, action)


func open_bag(level: int, gold: int, items: Dictionary, equipped: Dictionary) -> void:
	_resident = null
	_level = level
	_gold = gold
	var description := "Your bag is empty. Supplies and gear you buy in town appear here." if items.is_empty() else ""
	_present(Page.BAG, "Bag", _balance(), description)
	for item: String in items:
		var offer: Dictionary = TownItems.CATALOG.get(item, {})
		var detail := TownItems.scaling_detail(item, _level) if offer.has("stat") else ""
		var row := _add_row(offer.get("name", item.capitalize()), detail)
		if item in TownItems.EQUIPMENT:
			var button := _item_button(_equipment_label(item, equipped.has(item)))
			button.name = item
			button.pressed.connect(func() -> void: equipment_requested.emit(item))
			row.add_child(button)
			_equipment_buttons[item] = button
		else:
			var quantity := Label.new()
			quantity.text = "×%d" % items[item]
			row.add_child(quantity)
	_fit_list()


func is_shopping() -> bool:
	return visible and _page == Page.SHOP


func is_bag_open() -> bool:
	return visible and _page == Page.BAG


func update_equipment(item: String, equipped: bool) -> void:
	_equipment_buttons[item].text = _equipment_label(item, equipped)
	%Status.hide()


func _equipment_label(item: String, equipped: bool) -> String:
	if item == "wisp_fox":
		return "Dismiss" if equipped else "Summon"
	return "Unequip" if equipped else "Equip"


func show_status(message: String) -> void:
	%Status.text = message
	%Status.show()


func update_shop(gold: int) -> void:
	_gold = gold
	%Subtitle.text = _balance()
	for item: String in _buy_buttons:
		var button: Button = _buy_buttons[item]
		var offer: Dictionary = TownItems.CATALOG[item]
		button.disabled = _gold < offer["price"] or _level < offer.get("level", 1)
	if get_viewport().gui_get_focus_owner() == null:
		%Close.grab_focus()


func _advance() -> void:
	match _page:
		Page.CONVERSATION:
			if _resident.teaches_controls:
				_show_tutorial(0)
			else:
				_show_shop()
		Page.TUTORIAL:
			if _tutorial_page + 1 < TUTORIAL.size():
				_show_tutorial(_tutorial_page + 1)
			else:
				hide()


func _show_tutorial(index: int) -> void:
	_tutorial_page = index
	var lesson: Array = TUTORIAL[index]
	var action := "Done" if index + 1 == TUTORIAL.size() else "Next"
	_present(Page.TUTORIAL, lesson[0], "Town guide   ·   %d of %d" % [index + 1, TUTORIAL.size()], lesson[1], action)


func _show_shop() -> void:
	_present(Page.SHOP, _resident.shop_title, _balance(), "")
	for item: String in _resident.stock:
		var offer: Dictionary = TownItems.CATALOG[item]
		var requirement := "Requires level %d" % offer["level"] if offer.has("level") else ""
		var row := _add_row(offer["name"], requirement)
		var buy := _item_button("Buy · %d gold" % offer["price"])
		buy.name = item
		buy.pressed.connect(func() -> void: purchase_requested.emit(item))
		row.add_child(buy)
		_buy_buttons[item] = buy
	_fit_list()
	update_shop(_gold)


func _item_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(176, 52)
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	button.add_theme_font_size_override("font_size", 22)
	return button


func _balance() -> String:
	return "Level %d   ·   %d gold" % [_level, _gold]


func _present(page: Page, title: String, subtitle: String, body: String, action: String = "") -> void:
	_page = page
	_buy_buttons.clear()
	_equipment_buttons.clear()
	for child in %Rows.get_children():
		%Rows.remove_child(child)
		child.queue_free()
	%Heading.text = title
	%Subtitle.text = subtitle
	%Body.text = body
	%Body.visible = not body.is_empty()
	%ItemList.visible = page == Page.SHOP or (page == Page.BAG and body.is_empty())
	%Status.text = ""
	%Status.visible = page == Page.SHOP
	%Action.text = action
	%Action.visible = not action.is_empty()
	show()
	if %Action.visible:
		%Action.grab_focus()
	else:
		%Close.grab_focus()


func _fit_list() -> void:
	%ItemList.custom_minimum_size.y = minf(%Rows.get_combined_minimum_size().y, MAX_LIST_HEIGHT)
	%ItemList.set_deferred("scroll_vertical", 0)


func _add_row(item_name: String, detail: String = "") -> HBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"DetailCard"
	%Rows.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var description := VBoxContainer.new()
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.add_theme_constant_override("separation", 2)
	row.add_child(description)
	var label := Label.new()
	label.text = item_name
	description.add_child(label)
	if not detail.is_empty():
		var requirement := Label.new()
		requirement.text = detail
		requirement.add_theme_font_size_override("font_size", 19)
		requirement.add_theme_color_override("font_color", Color(0.88, 0.75, 0.63))
		description.add_child(requirement)
	return row
