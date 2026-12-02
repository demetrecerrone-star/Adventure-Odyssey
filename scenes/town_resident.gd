extends Node2D

const Appearance := preload("res://characters/appearance.gd")

@export var display_name := ""
@export var role := ""
@export_multiline var greeting := ""
@export var look: Dictionary = {}
@export var teaches_controls := false
@export var shop_title := ""
@export var stock: Array[String] = []


func _ready() -> void:
	var profile := Appearance.defaults()
	profile.merge(look, true)
	%Appearance.display(profile)
	%Nameplate.text = display_name
