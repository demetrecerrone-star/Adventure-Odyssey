extends Control

const PARTS := preload("res://assets/characters/parts.png")
const ARMOR := preload("res://assets/characters/prismatic-armor.png")
const ARMOR_HEADS := preload("res://assets/characters/prismatic-heads.png")
const TINT := preload("res://assets/characters/tint.gdshader")
const FRAME := Vector2(64, 88)
const CELLS_PER_ROW := 10
const EYE_ROWS := 7
const BROW_ROWS := 9
const MARK_ROWS := 11
const ARMOR_HEAD_OFFSETS := [
	Vector2(0, 0), Vector2(0, -1), Vector2(0, 0),
	Vector2(0, 1), Vector2(0, 0), Vector2(0, 1),
	Vector2(4, 3), Vector2(4, 1), Vector2(4, 3),
]

var _body: TextureRect
var _outfit: TextureRect
var _eyes: TextureRect
var _brows: TextureRect
var _mark: TextureRect
var _hair: TextureRect
var _layers: Array[TextureRect] = []
var _body_type := 0
var _outfit_index := 0
var _armor_frame := -1
var _mirrored := false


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
	_body_type = body
	_outfit_index = profile["outfit"]
	_armor_frame = -1
	_body.texture.atlas = PARTS
	_outfit.texture.atlas = PARTS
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
	_layout()


func wear_prismatic_armor(frame: int) -> void:
	if frame == _armor_frame:
		return
	_armor_frame = frame
	_body.texture.atlas = ARMOR_HEADS if frame >= 0 else PARTS
	_outfit.texture.atlas = ARMOR if frame >= 0 else PARTS
	if frame >= 0:
		_show_cell(_outfit, frame, _body_type)
	else:
		_show_cell(_outfit, _outfit_index, _body_type + 1)
	_layout()


func set_mirrored(mirrored: bool) -> void:
	_mirrored = mirrored
	for layer in _layers:
		layer.flip_h = mirrored
	_layout()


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
	if _armor_frame >= 0:
		var head_shift: Vector2 = ARMOR_HEAD_OFFSETS[_armor_frame]
		if _mirrored:
			head_shift.x = -head_shift.x
		for layer in [_body, _eyes, _brows, _mark, _hair]:
			layer.position += head_shift * scale_factor
