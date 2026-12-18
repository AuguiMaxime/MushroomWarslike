class_name SpaceArt
extends RefCounted
## Shared art resources: planet shader materials, glow sprite, bold font.

const PLANET_SHADER := preload("res://shaders/planet.gdshader")
const SPACE_SHADER := preload("res://shaders/space.gdshader")
## Planet quad spans EXT radii from the centre (matches planet.gdshader).
const PLANET_EXT := 1.5

static var _white: Texture2D
static var _glow: Texture2D
static var _font: Font
static var _nebula: Array[Texture2D] = []


## 4x4 white texture: gives a Sprite2D a 0..1 UV quad for shaders.
static func white() -> Texture2D:
	if _white == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	return _white


## Soft radial glow, white with alpha falloff. Tint it with modulate.
static func glow() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_glow = t
	return _glow


## Heavier version of the default font, for in-game numbers and titles.
static func bold_font() -> Font:
	if _font == null:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 0.9
		_font = f
	return _font


static func nebula(i: int) -> Texture2D:
	if _nebula.is_empty():
		for k in 2:
			var n := FastNoiseLite.new()
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.seed = 17 + k * 101
			n.frequency = 0.006 if k == 0 else 0.009
			n.fractal_octaves = 5
			n.fractal_gain = 0.55
			var t := NoiseTexture2D.new()
			t.width = 512
			t.height = 512
			t.seamless = true
			t.noise = n
			_nebula.append(t)
	return _nebula[i]


static func planet_material(kind: int, seed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PLANET_SHADER
	m.set_shader_parameter("kind_a", kind)
	m.set_shader_parameter("kind_b", kind)
	m.set_shader_parameter("morph", 1.0)
	m.set_shader_parameter("seed", seed)
	return m


static func additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


## Draws a soft additive-looking glow (use on an additive canvas item).
static func draw_glow(ci: CanvasItem, p: Vector2, radius: float, col: Color) -> void:
	ci.draw_texture_rect(glow(), Rect2(p - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)
