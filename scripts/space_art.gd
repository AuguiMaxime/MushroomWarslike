class_name SpaceArt
extends RefCounted
## Shared art resources: planet shader materials, glow sprite, bold font.

const PLANET_SHADER := preload("res://shaders/planet.gdshader")
const SPACE_SHADER := preload("res://shaders/space.gdshader")
## Planet quad spans EXT radii from the centre (matches planet.gdshader).
const PLANET_EXT := 1.5
const ORBITRON := preload("res://assets/fonts/Orbitron.ttf")
const EXO2 := preload("res://assets/fonts/Exo2.ttf")

static var _white: Texture2D
static var _glow: Texture2D
static var _font: Font
static var _display: Font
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


## UI text font: Exo 2, semi-bold (SIL Open Font License, assets/fonts).
static func bold_font() -> Font:
	if _font == null:
		_font = _variable_font(EXO2, 640)
	return _font


## Futuristic display font for titles and numbers: Orbitron (SIL OFL, assets/fonts).
static func display_font() -> Font:
	if _display == null:
		_display = _variable_font(ORBITRON, 760)
	return _display


static func _variable_font(base: Font, weight: int) -> Font:
	var f := FontVariation.new()
	f.base_font = base
	var ts := TextServerManager.get_primary_interface()
	f.variation_opentype = {ts.name_to_tag("wght"): weight}
	# Glyphs missing from the font (arrows, stars) come from Godot's default font.
	f.fallbacks = [ThemeDB.fallback_font]
	return f


## Seamless noise textures for the space backdrop: 0 and 1 are soft cloud layers,
## 2 is a ridged layer for thin filaments and dust lanes. Generated once (threaded).
static func nebula(i: int) -> Texture2D:
	if _nebula.is_empty():
		var defs := [
			[17, 0.0045, FastNoiseLite.FRACTAL_FBM, 6],
			[118, 0.0065, FastNoiseLite.FRACTAL_FBM, 6],
			[231, 0.0080, FastNoiseLite.FRACTAL_RIDGED, 5],
		]
		for d: Array in defs:
			var n := FastNoiseLite.new()
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.seed = d[0]
			n.frequency = d[1]
			n.fractal_type = d[2]
			n.fractal_octaves = d[3]
			n.fractal_gain = 0.55
			n.fractal_lacunarity = 2.1
			var t := NoiseTexture2D.new()
			t.width = 1024
			t.height = 1024
			t.seamless = true
			t.normalize = true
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
