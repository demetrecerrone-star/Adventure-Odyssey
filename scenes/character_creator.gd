extends Control

signal cancelled
signal character_created(profile: Dictionary)

const Appearance := preload("res://characters/appearance.gd")
const ChoiceStepper := preload("res://scenes/choice_stepper.gd")
const COLOR_KEYS := ["skin_color", "eye_color", "right_eye_color", "hair_color"]
const SKIN_PRESETS := {"Pale": "f7d0b5", "Fair": "eab38f", "Olive": "b99365", "Tan": "cb8a5e", "Brown": "995e40", "Deep": "623e34"}
const EYE_PRESETS := {"Brown": "796049", "Hazel": "9e804a", "Green": "76bd65", "Blue": "62a0d5", "Gray": "a1a9b7", "Amber": "d39b49"}
const HAIR_PRESETS := {"Black": "302a35", "Brown": "815039", "Blond": "dcad64", "Auburn": "aa5639", "Gray": "8c8996", "White": "e6ddd0"}
const COLOR_PRESETS := [SKIN_PRESETS, EYE_PRESETS, EYE_PRESETS, HAIR_PRESETS]

@onready var _body: ChoiceStepper = %Body
@onready var _hair: ChoiceStepper = %HairStyle
@onready var _outfit: ChoiceStepper = %Outfit
@onready var _name_field: LineEdit = %CharacterName
@onready var _wheels: Array[ColorPickerButton] = [%SkinColor, %EyeColor, %RightEyeColor, %HairColor]

var _draft: Dictionary


func _ready() -> void:
	%Mirror.add_theme_font_override("font", ThemeDB.fallback_font)
	%Mirror.add_theme_font_size_override("font_size", 22)
	_body.selection_changed.connect(_change_body)
	_hair.selection_changed.connect(_update_look.bind("hair"))
	_outfit.selection_changed.connect(_update_look.bind("outfit"))
	%EyeShape.selection_changed.connect(_update_look.bind("eye_style"))
	%BrowStyle.selection_changed.connect(_update_look.bind("brow_style"))
	%FaceMark.selection_changed.connect(_update_look.bind("face_mark"))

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
		_add_color_presets(wheel, COLOR_KEYS[index], COLOR_PRESETS[index])

	_name_field.max_length = Appearance.NAME_LIMIT
	_name_field.text_changed.connect(_name_changed)
	%Mirror.toggled.connect(%Preview.set_mirrored)
	%Cancel.pressed.connect(func() -> void: cancelled.emit())
	%CreateCharacter.pressed.connect(_create)


func _add_color_presets(wheel: ColorPickerButton, key: String, colors: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	wheel.get_picker().add_child(grid)

	for label: String in colors:
		var color := Color.html(colors[label])
		var swatch := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
		swatch.fill(color)
		var button := Button.new()
		button.text = label
		button.icon = ImageTexture.create_from_image(swatch)
		button.add_theme_font_override("font", ThemeDB.fallback_font)
		button.add_theme_font_size_override("font_size", 22)
		button.custom_minimum_size.y = 44
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_color_preset.bind(wheel, key, color))
		grid.add_child(button)


func _select_color_preset(wheel: ColorPickerButton, key: String, color: Color) -> void:
	wheel.color = color
	_update_look(color, key)


func begin() -> void:
	_draft = Appearance.defaults()
	_name_field.clear()
	_name_changed("")
	%SaveError.text = ""
	_body.set_choices(Appearance.BODIES, _draft["body"])
	%EyeShape.set_choices(Appearance.EYE_STYLES, _draft["eye_style"])
	%BrowStyle.set_choices(Appearance.BROW_STYLES, _draft["brow_style"])
	%FaceMark.set_choices(Appearance.FACE_MARKS, _draft["face_mark"])
	_fill_styles()
	for index in _wheels.size():
		_wheels[index].color = _draft[COLOR_KEYS[index]]
	%Mirror.set_pressed_no_signal(false)
	%Preview.set_mirrored(false)
	%Preview.display(_draft)
	_body.focus_next()


func back_requested() -> void:
	for wheel in _wheels:
		if wheel.get_popup().visible:
			wheel.get_popup().hide()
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
	var body: int = _draft["body"]
	_hair.set_choices(Appearance.HAIR[body], _draft["hair"])
	_outfit.set_choices(Appearance.OUTFITS[body], _draft["outfit"])


func _update_look(value: Variant, key: String) -> void:
	_draft[key] = value
	%Preview.display(_draft)


func _name_changed(value: String) -> void:
	%CreateCharacter.disabled = value.strip_edges().is_empty()


func _create() -> void:
	var player_name := _name_field.text.strip_edges()
	if player_name.is_empty():
		return
	_draft["name"] = player_name
	character_created.emit(_draft.duplicate(true))
