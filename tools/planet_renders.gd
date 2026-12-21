extends Node2D
## Renders single planets on a transparent background, for the icon and feature graphic.
## Usage: xvfb-run godot --rendering-driver opengl3 --resolution 1024x1024 res://tools/planet_renders.tscn -- <out_dir>
## Each render: [file name, kind (0 Terre, 1 Jupiter, 2 Mars), team, seed, spin]
const RENDERS := [
	["earth_player", 0, 1, 3.7, 0.9],
	["mars_enemy", 2, 2, 8.1, 0.4],
	["jupiter_enemy", 1, 3, 5.2, 1.3],
	["earth_enemy", 0, 2, 11.4, 2.1],
]
var out := "/tmp"
var sprite: Sprite2D
var idx := 0
var frames := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	get_viewport().transparent_bg = true
	sprite = Sprite2D.new()
	sprite.texture = SpaceArt.white()
	add_child(sprite)
	_setup()


func _setup() -> void:
	var r: Array = RENDERS[idx]
	var m := SpaceArt.planet_material(r[1], r[3])
	m.set_shader_parameter("team_color", Game.TEAM_COLORS[r[2]])
	m.set_shader_parameter("spin", r[4])
	sprite.material = m
	var view := get_viewport_rect().size
	sprite.position = view / 2.0
	# The quad spans PLANET_EXT radii: make the planet's radius a third of the frame.
	sprite.scale = Vector2.ONE * (view.y / 3.0 * SpaceArt.PLANET_EXT * 2.0 / 4.0)
	frames = 0


func _process(_delta: float) -> void:
	frames += 1
	if frames < 4:
		return
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, RENDERS[idx][0]])
	idx += 1
	if idx >= RENDERS.size():
		get_tree().quit()
		return
	_setup()
