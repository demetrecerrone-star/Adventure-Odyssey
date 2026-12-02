extends Node2D

const Roster := preload("res://characters/roster.gd")
const TITLE_SCREEN := "res://scenes/title_screen.tscn"
const WALK_SPEED := 315.0
const EDGE_MARGIN := 48.0
const CAMERA_RISE := 194.0

@onready var _hero: Node2D = %Hero
@onready var _camera: Camera2D = %TownCamera
@onready var _avatar_rig: Node2D = %AvatarRig
@onready var _rest_height: float = _avatar_rig.position.y

var _town_size := Vector2.ZERO
var _left_held := false
var _right_held := false
var _moving_left := false
var _stride := 0.0


func _ready() -> void:
	var roster := Roster.new()
	var selected := roster.last_used()
	if selected.is_empty():
		set_physics_process(false)
		get_tree().call_deferred("change_scene_to_file", TITLE_SCREEN)
		return

	%Appearance.display(roster.profiles()[selected])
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
	%Menu.pressed.connect(_return_to_title)


func _physics_process(delta: float) -> void:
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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_to_title()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_left_held = false
			_right_held = false
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if is_node_ready():
				_return_to_title()


func _return_to_title() -> void:
	get_tree().change_scene_to_file(TITLE_SCREEN)
