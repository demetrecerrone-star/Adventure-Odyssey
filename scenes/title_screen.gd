extends Control

signal continue_requested

const SETTINGS_PATH := "user://odyssey_rebuild_settings.cfg"

@export var opening_scene: PackedScene

var _settings := ConfigFile.new()
var _return_focus: Button


func _ready() -> void:
	_settings.load(SETTINGS_PATH)
	var enabled := not bool(_settings.get_value("audio", "muted", false))
	%Sound.set_pressed_no_signal(enabled)
	_apply_sound(enabled)
	%Start.grab_focus()


func set_continue_available(available: bool) -> void:
	%Continue.visible = available


func _on_start_pressed() -> void:
	if opening_scene == null:
		_open_dialog(%Start, %OpeningNotice)
		return

	if get_tree().change_scene_to_packed(opening_scene) != OK:
		_open_dialog(%Start, %OpeningNotice)


func _on_continue_pressed() -> void:
	continue_requested.emit()


func _on_characters_pressed() -> void:
	_open_dialog(%Characters, %CharacterList)


func _on_settings_pressed() -> void:
	_open_dialog(%Settings, %AudioCard)
	%Sound.grab_focus()


func _on_credits_pressed() -> void:
	_open_dialog(%Credits, %CreditList)


func _open_dialog(source: Button, content: Control) -> void:
	_return_focus = source
	%DialogTitle.text = source.text
	for section in [%OpeningNotice, %CharacterList, %AudioCard, %CreditList]:
		section.visible = section == content
	%Wordmark.hide()
	%Menu.hide()
	%Dialog.show()
	%Back.grab_focus()


func _close_dialog() -> void:
	%Dialog.hide()
	%Wordmark.show()
	%Menu.show()
	_return_focus.grab_focus()


func _apply_sound(enabled: bool) -> void:
	AudioServer.set_bus_mute(0, not enabled)
	%Sound.text = "ON" if enabled else "OFF"
	%Sound.tooltip_text = "Turn game sound off" if enabled else "Turn game sound on"


func _on_sound_toggled(enabled: bool) -> void:
	_apply_sound(enabled)
	_settings.set_value("audio", "muted", not enabled)
	if _settings.save(SETTINGS_PATH) != OK:
		push_warning("Adventure Odyssey could not save the audio setting.")


func _unhandled_input(event: InputEvent) -> void:
	if %Dialog.visible and event.is_action_pressed("ui_cancel"):
		_close_dialog()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not is_node_ready():
		return
	if %Dialog.visible:
		_close_dialog()
	else:
		get_tree().quit()
