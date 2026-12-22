class_name SpaceBackground
extends CanvasLayer
## Full-screen animated space backdrop (nebulae + parallax stars) behind everything.

var cam := Vector2.ZERO
var zoom := 1.0
var drift := Vector2.ZERO
## Nebula strength (see space.gdshader).
var intensity := 1.0

var _rect: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	layer = -10
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SpaceArt.SPACE_SHADER
	_mat.set_shader_parameter("neb_a", SpaceArt.nebula(0))
	_mat.set_shader_parameter("neb_b", SpaceArt.nebula(1))
	_mat.set_shader_parameter("neb_c", SpaceArt.nebula(2))
	_rect.material = _mat
	add_child(_rect)


func _process(delta: float) -> void:
	cam += drift * delta
	_mat.set_shader_parameter("cam", cam)
	_mat.set_shader_parameter("zoom", zoom)
	_mat.set_shader_parameter("view_size", _rect.size)
	_mat.set_shader_parameter("intensity", intensity)
