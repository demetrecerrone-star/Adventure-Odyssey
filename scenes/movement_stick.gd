extends Control

const NO_FINGER := -1
const KNOB_RADIUS := 26.0
const DEAD_ZONE := 0.16
const RIM := Color("#a76d41")
const GOLD := Color("#f2c18b")

var direction := Vector2.ZERO
var enabled := true:
	set(value):
		enabled = value
		if not value:
			reset()
		queue_redraw()

var _finger := NO_FINGER
var _mouse_held := false
var _offset := Vector2.ZERO


func _gui_input(event: InputEvent) -> void:
	if not enabled or _finger != NO_FINGER or _mouse_held:
		return
	if event is InputEventScreenTouch and event.pressed and _inside(event.position):
		_finger = event.index
		_move_knob(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and _inside(event.position):
			_mouse_held = true
			_move_knob(event.position)
			accept_event()


func _input(event: InputEvent) -> void:
	if _finger != NO_FINGER:
		if event is InputEventScreenDrag and event.index == _finger:
			_move_knob(make_input_local(event).position)
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch and event.index == _finger and (not event.pressed or event.canceled):
			reset()
			get_viewport().set_input_as_handled()
	elif _mouse_held and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:
			_move_knob(make_input_local(event).position)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			reset()
			get_viewport().set_input_as_handled()


func reset() -> void:
	_finger = NO_FINGER
	_mouse_held = false
	_offset = Vector2.ZERO
	direction = Vector2.ZERO
	queue_redraw()


func _inside(local_position: Vector2) -> bool:
	return local_position.distance_to(size * 0.5) <= _radius()


func _radius() -> float:
	return minf(size.x, size.y) * 0.5 - 3.0


func _move_knob(local_position: Vector2) -> void:
	var travel := _radius() - KNOB_RADIUS - 7.0
	_offset = (local_position - size * 0.5).limit_length(travel)
	var magnitude := _offset.length() / travel
	var scaled := clampf((magnitude - DEAD_ZONE) / (1.0 - DEAD_ZONE), 0.0, 1.0)
	direction = _offset.normalized() * scaled
	queue_redraw()


func _draw() -> void:
	if not enabled:
		return
	var center := size * 0.5
	var radius := _radius()
	draw_circle(center + Vector2(0, 4), radius, Color("#211627"), true, -1.0, true)
	draw_circle(center, radius, RIM, true, -1.0, true)
	draw_circle(center, radius - 3.0, Color(0.075, 0.078, 0.15, 0.92), true, -1.0, true)
	draw_circle(center, radius - 25.0, Color("#473346"), false, 2.0, true)
	for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var tip: Vector2 = center + axis * (radius - 12.0)
		var tail: Vector2 = tip - axis * 8.0
		var side: Vector2 = axis.orthogonal() * 5.0
		draw_polyline(PackedVector2Array([tail - side, tip, tail + side]), GOLD, 2.5, true)
	var knob := center + _offset
	draw_circle(knob, KNOB_RADIUS, GOLD if _finger != NO_FINGER or _mouse_held else RIM, true, -1.0, true)
	draw_circle(knob, KNOB_RADIUS - 3.0, Color("#42304a"), true, -1.0, true)
	draw_circle(knob, KNOB_RADIUS - 9.0, Color("#654762"), false, 2.0, true)
