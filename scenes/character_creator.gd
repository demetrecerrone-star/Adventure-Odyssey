extends Control

signal cancelled
signal character_created(profile: Dictionary)

const Appearance := preload("res://characters/appearance.gd")
const COLOR_KEYS := ["skin_color", "eye_color", "hair_color"]

@onready var _body: OptionButton = %Body
@onready var _hair: OptionButton = %HairStyle
@onready var _outfit: OptionButton = %Outfit
@onready var _name_field: LineEdit = %CharacterName
@onready var _wheels: Array[ColorPickerButton] = [%SkinColor, %EyeColor, %HairColor]

var _draft: Dictionary
var _left := false


func _ready() -> void:
	for button in [_body, _hair, _outfit, %Facing]:
		button.add_theme_font_override("font", ThemeDB.fallback_font)
		button.add_theme_font_size_override("font_size", 22)
	for option in [_body, _hair, _outfit]:
		var popup: PopupMenu = option.get_popup()
		popup.add_theme_font_override("font", ThemeDB.fallback_font)
		popup.add_theme_constant_override("v_separation", 12)
		popup.max_size = Vector2i(0, 480)

	for label in Appearance.BODIES:
		_body.add_item(label)
	_body.item_selected.connect(_change_body)
	_hair.item_selected.connect(_update_look.bind("hair"))
	_outfit.item_selected.connect(_update_look.bind("outfit"))

	var wheel_panel := get_theme_stylebox("panel", "DetailCard")
	for index in _wheels.size():
		var wheel := _wheels[index]
		wheel.edit_alpha = false
		wheel.edit_intensity = false
		var picker := wheel.get_picker()
		picker.picker_shape = ColorPicker.SHAPE_HSV_WHEEL
		picker.color_modes_visible = false
		picker.sampler_visible = false
		picker.presets_visible = false
		wheel.get_popup().add_theme_stylebox_override("panel", wheel_panel)
		wheel.color_changed.connect(_update_look.bind(COLOR_KEYS[index]))

	_name_field.max_length = Appearance.NAME_LIMIT
	_name_field.text_changed.connect(_name_changed)
	%Facing.pressed.connect(_flip_preview)
	%Cancel.pressed.connect(func() -> void: cancelled.emit())
	%CreateCharacter.pressed.connect(_create)


func begin() -> void:
	_draft = Appearance.defaults()
	_name_field.clear()
	_name_changed("")
	%SaveError.text = ""
	_body.select(_draft["body"])
	_fill_styles()
	for index in _wheels.size():
		_wheels[index].color = _draft[COLOR_KEYS[index]]
	_left = false
	%Preview.face_left(false)
	%Facing.text = "Face left"
	%Preview.display(_draft)
	_body.grab_focus()


func back_requested() -> void:
	for wheel in _wheels:
		if wheel.get_popup().visible:
			wheel.get_popup().hide()
			return
	for option in [_body, _hair, _outfit]:
		if option.get_popup().visible:
			option.get_popup().hide()
			return
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and DisplayServer.virtual_keyboard_get_height() > 0:
		DisplayServer.virtual_keyboard_hide()
		return
	cancelled.emit()


func show_error(message: String) -> void:
	%SaveError.text = message


func _change_body(body: int) -> void:
	_draft["body"] = body
	_draft["hair"] = Appearance.DEFAULT_HAIR[body]
	_draft["outfit"] = 0
	_fill_styles()
	%Preview.display(_draft)


func _fill_styles() -> void:
	_hair.clear()
	_outfit.clear()
	var body: int = _draft["body"]
	for label in Appearance.HAIR[body]:
		_hair.add_item(label)
	for label in Appearance.OUTFITS[body]:
		_outfit.add_item(label)
	_hair.select(_draft["hair"])
	_outfit.select(_draft["outfit"])


func _update_look(value: Variant, key: String) -> void:
	_draft[key] = value
	%Preview.display(_draft)


func _flip_preview() -> void:
	_left = not _left
	%Preview.face_left(_left)
	%Facing.text = "Face right" if _left else "Face left"


func _name_changed(value: String) -> void:
	%CreateCharacter.disabled = value.strip_edges().is_empty()


func _create() -> void:
	var player_name := _name_field.text.strip_edges()
	if player_name.is_empty():
		return
	_draft["name"] = player_name
	character_created.emit(_draft.duplicate(true))
