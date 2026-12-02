extends Control

const Roster := preload("res://characters/roster.gd")
const SETTINGS_PATH := "user://odyssey_rebuild_settings.cfg"

var _settings := ConfigFile.new()
var _roster := Roster.new()
var _return_focus: Button


func _ready() -> void:
	_settings.load(SETTINGS_PATH)
	var enabled := not bool(_settings.get_value("audio", "muted", false))
	%Sound.set_pressed_no_signal(enabled)
	_apply_sound(enabled)
	%TitleMusic.play()
	%Continue.visible = not _roster.last_used().is_empty()
	if %Continue.visible:
		%Continue.grab_focus()
	else:
		%Start.grab_focus()


func _on_start_pressed() -> void:
	%Wordmark.hide()
	%Menu.hide()
	%Creator.show()
	%Creator.begin()


func _on_creator_cancelled() -> void:
	%Creator.hide()
	%Wordmark.show()
	%Menu.show()
	%Start.grab_focus()


func _on_character_created(profile: Dictionary) -> void:
	if _roster.create_character(profile) != OK:
		%Creator.show_error("Could not save the character.")
		return

	_on_creator_cancelled()
	%Continue.show()
	_open_roster(%Continue)


func _on_continue_pressed() -> void:
	_open_roster(%Continue)


func _on_characters_pressed() -> void:
	_open_roster(%Characters)


func _open_roster(source: Button) -> void:
	var profiles := _roster.profiles()
	var selected := _roster.last_used()
	%EmptyRoster.visible = profiles.is_empty()
	%RosterLayout.visible = not profiles.is_empty()
	%RosterScroll.visible = source == %Characters
	%RosterError.hide()
	for child in %RosterChoices.get_children():
		%RosterChoices.remove_child(child)
		child.queue_free()

	if not profiles.is_empty():
		_display_profile(profiles[selected])
		if source == %Characters:
			for key: String in profiles:
				_add_profile_button(key, profiles[key], key == selected)
	_open_dialog(source, %CharacterList)


func _add_profile_button(key: String, profile: Dictionary, selected: bool) -> void:
	var button := Button.new()
	button.text = profile["name"]
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.custom_minimum_size = Vector2(0, 56)
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	button.add_theme_font_size_override("font_size", 22)
	button.set_meta("profile_id", key)
	if selected:
		button.theme_type_variation = &"PrimaryButton"
	button.pressed.connect(_select_profile.bind(key))
	%RosterChoices.add_child(button)


func _select_profile(key: String) -> void:
	if _roster.select_character(key) != OK:
		%RosterError.show()
		return

	%RosterError.hide()
	for button in %RosterChoices.get_children():
		button.theme_type_variation = &"PrimaryButton" if button.get_meta("profile_id") == key else &""
	_display_profile(_roster.profiles()[key])


func _display_profile(profile: Dictionary) -> void:
	%SavedName.text = profile["name"]
	%SavedPreview.display(profile)


func _on_settings_pressed() -> void:
	_open_dialog(%Settings, %AudioCard)
	%Sound.grab_focus()


func _on_credits_pressed() -> void:
	_open_dialog(%Credits, %CreditList)


func _open_dialog(source: Button, content: Control) -> void:
	_return_focus = source
	%DialogTitle.text = source.text
	for section in [%CharacterList, %AudioCard, %CreditList]:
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
	if not event.is_action_pressed("ui_cancel"):
		return
	if %Creator.visible:
		%Creator.back_requested()
	elif %Dialog.visible:
		_close_dialog()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or not is_node_ready():
		return
	if %Creator.visible:
		%Creator.back_requested()
	elif %Dialog.visible:
		_close_dialog()
	else:
		get_tree().quit()
