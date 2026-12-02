extends Control

signal spin_requested

const MonthlyPrizes := preload("res://characters/monthly_prizes.gd")
const PrizeWheel := preload("res://scenes/prize_wheel.gd")

@onready var _disk: PrizeWheel = %WheelDisk
var _last_month := 0
var _spinning := false
var _animation: Tween


func _ready() -> void:
	for button: Button in [%Spin, %Close]:
		button.add_theme_font_override("font", ThemeDB.fallback_font)
	%Spin.pressed.connect(func() -> void: spin_requested.emit())
	%Close.pressed.connect(dismiss)
	%CalendarCheck.timeout.connect(_update_availability)
	for prize: Dictionary in MonthlyPrizes.PRIZES:
		_add_prize_row(prize)


func open_for(claim: Dictionary, character_id: String, diamonds: int) -> void:
	_last_month = int(claim.get("month", 0))
	var previous: int = int(claim.get("prize", -1))
	_disk.turn = PrizeWheel.prize_angle(previous) if previous >= 0 and previous < MonthlyPrizes.PRIZES.size() else 0.0
	var message := str(claim.get("message", "")) if claim.get("character") == character_id else ""
	%Result.text = "Repeat rare prizes award %d diamonds." % MonthlyPrizes.DUPLICATE_DIAMONDS if message.is_empty() else message
	%Diamonds.text = "%d diamonds" % diamonds
	show()
	_update_availability()
	%CalendarCheck.start()
	if %Spin.disabled:
		%Close.grab_focus()
	else:
		%Spin.grab_focus()


func dismiss() -> void:
	if _animation != null:
		_animation.kill()
		_animation = null
	_spinning = false
	%CalendarCheck.stop()
	hide()


func can_spin() -> bool:
	return visible and not _spinning and MonthlyPrizes.current_month() > _last_month


func reveal(index: int, message: String, month: int, diamonds: int) -> void:
	_last_month = month
	_spinning = true
	%Spin.disabled = true
	%Status.text = "Spinning…"
	%Result.text = ""
	var final_turn := _disk.turn + 5.0 * TAU + fposmod(PrizeWheel.prize_angle(index) - _disk.turn, TAU)
	_animation = create_tween()
	_animation.tween_property(_disk, "turn", final_turn, 2.3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_animation.finished.connect(_finish.bind(message, diamonds))


func show_error(message: String) -> void:
	%Result.text = message


func _finish(message: String, diamonds: int) -> void:
	_animation = null
	_spinning = false
	%Result.text = message
	%Diamonds.text = "%d diamonds" % diamonds
	_update_availability()
	%Close.grab_focus()


func _update_availability() -> void:
	if _spinning:
		return
	%Spin.disabled = not can_spin()
	if %Spin.disabled:
		%Status.text = "Next free spin on %s" % MonthlyPrizes.first_day_of_month(_last_month + 1)
	else:
		%Status.text = "One free spin per month, shared across characters."


func _add_prize_row(prize: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	%Prizes.add_child(row)

	var swatch := ColorRect.new()
	swatch.color = prize["color"]
	swatch.custom_minimum_size = Vector2(16, 16)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 0)
	row.add_child(details)

	var title := Label.new()
	title.text = prize["name"]
	title.add_theme_font_size_override("font_size", 23)
	details.add_child(title)

	var contents := Label.new()
	contents.text = prize["contents"]
	contents.add_theme_font_size_override("font_size", 18)
	contents.add_theme_color_override("font_color", Color("#c9b8ca"))
	details.add_child(contents)

	var odds := Label.new()
	odds.text = "%d%%" % prize["weight"]
	odds.add_theme_color_override("font_color", Color("#f1cd9c"))
	odds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(odds)
