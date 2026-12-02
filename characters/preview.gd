extends Control

const PARTS := preload("res://assets/characters/parts.png")
const TINT := preload("res://assets/characters/tint.gdshader")
const FRAME := Vector2(64, 88)
const CELLS_PER_ROW := 10
const EYE_ROWS := 7
const BROW_ROWS := 9
const MARK_ROWS := 11

var _body: TextureRect
var _outfit: TextureRect
var _eyes: TextureRect
var _brows: TextureRect
var _mark: TextureRect
var _hair: TextureRect
var _layers: Array[TextureRect] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	_body = _add_layer(TINT)
	_outfit = _add_layer()
	_eyes = _add_layer(TINT)
	_brows = _add_layer(TINT)
	_mark = _add_layer()
	_hair = _add_layer(TINT)
	resized.connect(_layout)
	_layout()


func display(profile: Dictionary) -> void:
	var body: int = profile["body"]
	var hair: int = profile["hair"]
	_show_cell(_body, body, 0)
	_show_cell(_outfit, profile["outfit"], body + 1)
	_show_cell(_eyes, profile.get("eye_style", 0), EYE_ROWS + body)
	_show_cell(_brows, profile.get("brow_style", 0), BROW_ROWS + body)
	_show_cell(_mark, profile.get("face_mark", 0), MARK_ROWS + body)
	@warning_ignore("integer_division")
	var hair_row := hair / CELLS_PER_ROW
	_show_cell(_hair, hair % CELLS_PER_ROW, 3 + body * 2 + hair_row)
	_body.material.set_shader_parameter("material_tint", profile["skin_color"])
	_eyes.material.set_shader_parameter("material_tint", profile["eye_color"])
	_eyes.material.set_shader_parameter("secondary_tint", profile.get("right_eye_color", profile["eye_color"]))
	_brows.material.set_shader_parameter("material_tint", profile["hair_color"])
	_hair.material.set_shader_parameter("material_tint", profile["hair_color"])


func set_mirrored(mirrored: bool) -> void:
	for layer in _layers:
		layer.flip_h = mirrored


func _add_layer(shader: Shader = null) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = PARTS
	atlas.filter_clip = true

	var layer := TextureRect.new()
	layer.texture = atlas
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	if shader != null:
		var material := ShaderMaterial.new()
		material.shader = shader
		layer.material = material

	add_child(layer)
	_layers.append(layer)
	return layer


func _show_cell(layer: TextureRect, column: int, row: int) -> void:
	layer.texture.region = Rect2(Vector2(column, row) * FRAME, FRAME)


func _layout() -> void:
	var fit := minf(size.x / FRAME.x, size.y / FRAME.y)
	var scale_factor := floorf(fit) if fit >= 1.0 else fit
	var dimensions := FRAME * scale_factor
	for layer in _layers:
		layer.size = dimensions
		layer.position = ((size - dimensions) * 0.5).floor()
