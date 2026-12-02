extends HBoxContainer

signal selection_changed(index: int)

@export var field_name := ""

var _choices: Array = []
var _selected := 0

@onready var _previous: Button = $Previous
@onready var _next: Button = $Next
@onready var _value: Label = $Value


func _ready() -> void:
	for arrow in [_previous, _next]:
		arrow.add_theme_font_override("font", ThemeDB.fallback_font)
	_previous.tooltip_text = "Previous %s" % field_name
	_next.tooltip_text = "Next %s" % field_name
	_previous.pressed.connect(_step.bind(-1))
	_next.pressed.connect(_step.bind(1))


func set_choices(choices: Array, selected: int) -> void:
	_choices = choices
	_selected = clampi(selected, 0, maxi(_choices.size() - 1, 0))
	_previous.disabled = _choices.size() < 2
	_next.disabled = _previous.disabled
	_value.text = "" if _choices.is_empty() else _choices[_selected]


func focus_next() -> void:
	_next.grab_focus()


func _step(direction: int) -> void:
	if _choices.size() < 2:
		return
	_selected = posmod(_selected + direction, _choices.size())
	_value.text = _choices[_selected]
	selection_changed.emit(_selected)
