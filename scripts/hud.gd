class_name Hud
extends CanvasLayer
## In-game touch HUD, futuristic hologram style: pause and speed hex buttons, send
## ratio selector, power bar with timer and morale, the planet card (upgrade /
## transform, the game is paused while it is open), pause menu, intro and end screens.

const RATIOS := [0.25, 0.5, 0.75, 1.0]

const FOCUS_SHADER := """
shader_type canvas_item;
uniform vec2 center = vec2(-1000.0);
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform float radius = 0.0;
uniform float strength = 0.6;
void fragment() {
	float d = distance(UV * rect_size, center);
	float hole = radius > 0.0 ? smoothstep(radius, radius * 1.6 + 30.0, d) : 1.0;
	vec2 uv = SCREEN_UV - 0.5;
	float vig = 0.75 + 0.5 * dot(uv, uv);
	COLOR = vec4(0.0, 0.01, 0.03, strength * hole * vig);
}
"""

var game: Game
var popup_building: Building

var _root: Control
var _top: Control
var _ratio_index := 1
var _ratio: RatioSelector
var _pause_button: HexButton
var _speed_button: HexButton
var _bar: PowerBar
var _focus: FocusLayer
var _intro_panel: PanelContainer
var _intro_title: Label
var _intro_text: Label
var _card: PlanetCard
var _pause_panel: PanelContainer
var _end_panel: PanelContainer
var _end_label: Label
var _end_info: Label
var _end_stars: StarRow
var _next_button: Button


# --- Widgets -----------------------------------------------------------------

## Hexagonal icon button: "pause" or "speed" icon, glowing edge, press pulse.
class HexButton extends BaseButton:
	var icon_kind := "pause"
	var fast := false
	var _t := 0.0
	var _press := 0.0

	func _ready() -> void:
		button_down.connect(func() -> void: _press = 1.0)
		pressed.connect(func() -> void: Audio.play("click"))

	func _process(delta: float) -> void:
		_t += delta
		_press = maxf(0.0, _press - delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 4.0
		var acc := UiTheme.ACCENT
		var hex := UiTheme.hexagon(c, r * (1.0 - 0.08 * sin(_press * PI)))
		var closed := hex.duplicate()
		closed.append(hex[0])
		draw_polyline(closed, Color(acc, 0.12 + 0.25 * _press), 10.0, true)
		draw_colored_polygon(hex, Color(0.03, 0.08, 0.17, 0.85).lerp(Color(acc, 0.5), _press))
		draw_polyline(closed, Color(acc, 0.85), 2.0, true)
		# Rotating notch around the edge.
		var a := _t * 1.5
		draw_arc(c, r + 5.0, a, a + 0.7, 10, Color(acc, 0.7), 2.0, true)
		draw_arc(c, r + 5.0, a + PI, a + PI + 0.35, 6, Color(acc, 0.4), 2.0, true)
		var w := Color(0.92, 0.98, 1.0)
		if icon_kind == "pause":
			draw_rect(Rect2(c + Vector2(-9, -11), Vector2(6, 22)), w)
			draw_rect(Rect2(c + Vector2(3, -11), Vector2(6, 22)), w)
		else:
			var n := 3 if fast else 2
			for i in n:
				var x := (i - (n - 1) / 2.0) * 10.0
				var col := w if (i == 0 or fast) else Color(w, 0.5)
				draw_polyline(PackedVector2Array([c + Vector2(x - 5, -10), c + Vector2(x + 5, 0), c + Vector2(x - 5, 10)]), col, 3.5, true)


## Segmented send-ratio selector: tap a segment to choose 25 / 50 / 75 / 100 %.
class RatioSelector extends Control:
	signal changed(index: int)
	var index := 1
	var _t := 0.0
	var _glow := [0.0, 0.0, 0.0, 0.0]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var i := clampi(int(event.position.x / size.x * RATIOS.size()), 0, RATIOS.size() - 1)
			if i != index:
				index = i
				_glow[i] = 1.0
				Audio.play("click")
				changed.emit(i)
			accept_event()

	func _process(delta: float) -> void:
		_t += delta
		for i in _glow.size():
			_glow[i] = maxf(0.0, _glow[i] - delta * 3.0)
		queue_redraw()

	func _draw() -> void:
		var acc := UiTheme.ACCENT
		var font := SpaceArt.display_font()
		var n := RATIOS.size()
		var gap := 6.0
		var seg := (size.x - gap * (n - 1)) / n
		var h := size.y - 18.0
		draw_string(font, Vector2(2, 12), tr("ENVOI"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(acc, 0.8))
		for i in n:
			var x := i * (seg + gap)
			var sk := 8.0
			var poly := PackedVector2Array([
				Vector2(x + sk, 18), Vector2(x + seg, 18), Vector2(x + seg - sk, 18 + h), Vector2(x, 18 + h)])
			var on := i == index
			var below := i < index
			var fill := Color(acc, 0.55) if on else (Color(acc, 0.18) if below else Color(0.03, 0.08, 0.17, 0.8))
			fill = fill.lerp(Color(1, 1, 1, 0.7), _glow[i])
			if on:
				var g := poly.duplicate()
				g.append(poly[0])
				draw_polyline(g, Color(acc, 0.22 + 0.08 * sin(_t * 4.0)), 9.0, true)
			draw_colored_polygon(poly, fill)
			var edge := poly.duplicate()
			edge.append(poly[0])
			draw_polyline(edge, Color(acc, 0.95 if on else 0.4), 1.5, true)
			var txt := "%d" % int(RATIOS[i] * 100)
			draw_string(font, Vector2(x, 18 + h / 2.0 + 7), txt, HORIZONTAL_ALIGNMENT_CENTER, seg, 19, Color.WHITE if on else Color(1, 1, 1, 0.6))


## Top-centre bar: share of all orbs per team, a timer tab and the morale stars.
class PowerBar extends Control:
	var game: Game
	var _t := 0.0
	var _shares := {}

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if game == null:
			return
		var font := SpaceArt.display_font()
		var acc := UiTheme.ACCENT
		var teams: Array[int] = []
		var totals: Array[int] = []
		var sum := 0
		for t: int in game.morale.keys():
			if t == Game.NEUTRAL:
				continue
			var n := game.team_total_units(t)
			teams.append(t)
			totals.append(n)
			sum += n
		var w := size.x
		var bar_h := 14.0
		var y0 := 6.0
		var sk := 10.0
		# Frame.
		var frame := PackedVector2Array([Vector2(-sk - 6, y0 - 6), Vector2(w + sk + 6, y0 - 6), Vector2(w + 6, y0 + bar_h + 6), Vector2(-6, y0 + bar_h + 6)])
		draw_colored_polygon(frame, Color(0.02, 0.05, 0.12, 0.75))
		var fc := frame.duplicate()
		fc.append(frame[0])
		draw_polyline(fc, Color(acc, 0.45), 1.5, true)
		# Team segments, eased so the bar flows when the balance shifts.
		if sum > 0:
			var x := 0.0
			for i in teams.size():
				var target := float(totals[i]) / sum
				var cur: float = _shares.get(teams[i], target)
				cur = lerpf(cur, target, 0.08)
				_shares[teams[i]] = cur
			var tot := 0.0
			for i in teams.size():
				tot += _shares[teams[i]]
			for i in teams.size():
				var seg: float = w * _shares[teams[i]] / maxf(tot, 0.001)
				var c := Game.team_color(teams[i])
				draw_rect(Rect2(x, y0, seg, bar_h), Color(c, 0.85))
				draw_rect(Rect2(x, y0, seg, bar_h * 0.35), Color(c.lightened(0.6), 0.45))
				if i > 0:
					draw_line(Vector2(x, y0 - 3), Vector2(x, y0 + bar_h + 3), Color.WHITE, 2.0)
				x += seg
			# Light sweep.
			var k := fmod(_t * 0.4, 1.0)
			var sx := -40.0 + k * (w + 80.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(clampf(sx, 0, w), y0), Vector2(clampf(sx + 24, 0, w), y0),
				Vector2(clampf(sx + 14, 0, w), y0 + bar_h), Vector2(clampf(sx - 10, 0, w), y0 + bar_h)]), Color(1, 1, 1, 0.22))
		# Tick marks.
		for i in 9:
			var tx := w * (i + 1) / 10.0
			draw_line(Vector2(tx, y0 + bar_h + 6), Vector2(tx, y0 + bar_h + (10 if i == 4 else 8)), Color(acc, 0.5), 1.0)
		# Player share at the left end.
		var mine := 0
		for i in teams.size():
			if teams[i] == Game.PLAYER:
				mine = int(round(100.0 * totals[i] / maxf(1.0, sum)))
		draw_string(font, Vector2(-sk - 70, y0 + bar_h), "%d%%" % mine, HORIZONTAL_ALIGNMENT_RIGHT, 58, 18, Game.team_color(Game.PLAYER))
		# Timer tab.
		var secs := int(game.elapsed)
		var tab := PackedVector2Array([Vector2(w / 2 - 54, y0 + bar_h + 6), Vector2(w / 2 + 54, y0 + bar_h + 6), Vector2(w / 2 + 42, y0 + bar_h + 34), Vector2(w / 2 - 42, y0 + bar_h + 34)])
		draw_colored_polygon(tab, Color(0.02, 0.05, 0.12, 0.8))
		var tc := tab.duplicate()
		tc.append(tab[0])
		draw_polyline(tc, Color(acc, 0.45), 1.5, true)
		draw_string(font, Vector2(w / 2 - 50, y0 + bar_h + 28), "%d:%02d" % [secs / 60, secs % 60], HORIZONTAL_ALIGNMENT_CENTER, 100, 20, Color(1, 1, 1, 0.85))
		# Morale: five small stars beside the timer.
		var stars := game.stars(Game.PLAYER)
		var morale_txt := tr("MORAL")
		var stars_x := w / 2 + 80 + font.get_string_size(morale_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, Vector2(w / 2 + 64, y0 + bar_h + 26), morale_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(acc, 0.7))
		for i in int(Game.MORALE_MAX):
			var c := Vector2(stars_x + i * 20, y0 + bar_h + 21)
			var lit := i < stars
			var col := Game.team_color(Game.PLAYER) if lit else Color(1, 1, 1, 0.16)
			if lit:
				draw_circle(c, 11.0, Color(col, 0.15 + 0.1 * sin(_t * 3.0 + i)))
			draw_colored_polygon(UiTheme.star_polygon(c, 8.0), col)


## Screen frame behind the HUD widgets: a glass strip along the top with an angled
## notch under the power bar, corner brackets, a moving scan line and small readouts
## (sector name, planets owned, production).
class HudFrame extends Control:
	var game: Game
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var acc := UiTheme.ACCENT
		var cx := w / 2.0
		var top := 92.0
		# Top strip: darker glass, deeper in the middle where the power bar sits.
		var strip := PackedVector2Array([
			Vector2(0, 0), Vector2(w, 0), Vector2(w, top - 8), Vector2(cx + 262, top - 8),
			Vector2(cx + 246, top + 8), Vector2(cx - 246, top + 8), Vector2(cx - 262, top - 8), Vector2(0, top - 8)])
		var cols := PackedColorArray()
		for p in strip:
			cols.append(Color(0.01, 0.03, 0.08, 0.72 - 0.4 * clampf(p.y / (top + 8), 0.0, 1.0)))
		draw_polygon(strip, cols)
		var edge := PackedVector2Array([Vector2(0, top - 8), Vector2(cx - 262, top - 8), Vector2(cx - 246, top + 8),
			Vector2(cx + 246, top + 8), Vector2(cx + 262, top - 8), Vector2(w, top - 8)])
		draw_polyline(edge, Color(acc, 0.10), 6.0, true)
		draw_polyline(edge, Color(acc, 0.45), 1.2, true)
		# Light running along the edge.
		var k := fmod(_t * 0.18, 1.0)
		var run_x := k * w
		draw_line(Vector2(run_x - 60, top - 8), Vector2(run_x + 60, top - 8), Color(acc.lightened(0.5), 0.5), 2.0, true)
		# Tick marks on the strip edge.
		var x := 24.0
		while x < w:
			if absf(x - cx) > 270:
				draw_line(Vector2(x, top - 8), Vector2(x, top - 3), Color(acc, 0.35), 1.0)
			x += 24.0
		# Corner brackets.
		var L := 46.0
		var m := 10.0
		var bc := Color(acc, 0.55)
		for c: Vector2 in [Vector2(m, h - m), Vector2(w - m, h - m)]:
			var sx := 1.0 if c.x < cx else -1.0
			draw_polyline(PackedVector2Array([c + Vector2(0, -L), c, c + Vector2(L * sx, 0)]), bc, 2.0, true)
			draw_line(c + Vector2(L * sx + 6 * sx, 0), c + Vector2(L * sx + 14 * sx, 0), bc, 2.0)
		# Readouts.
		if game:
			var font := SpaceArt.display_font()
			var planets := 0
			var prod := 0.0
			for b in game.buildings:
				if b.team == Game.PLAYER:
					planets += 1
					prod += b.production()
			var name: String = game.config.get("name", "")
			draw_string(font, Vector2(m + 14, h - m - 10), name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w * 0.4, 13, Color(acc, 0.7))
			var info := tr("PLANÈTES %d   PROD %.1f/s") % [planets, prod]
			draw_string(font, Vector2(w * 0.55 - m - 14, h - m - 10), info, HORIZONTAL_ALIGNMENT_RIGHT, w * 0.45, 13, Color(acc, 0.7))
			# Blinking status light.
			var blink := 0.5 + 0.5 * sin(_t * 4.0)
			draw_circle(Vector2(w - m - 6, h - m - 15), 3.0, Color(acc, 0.4 + 0.6 * blink))


## Animated stars of the end screen.
class StarRow extends Control:
	var count := 0
	var radius := 26.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x / 2.0 + (i - 1) * radius * 2.6, size.y / 2.0)
			var start := 0.3 + i * 0.35
			var lit := i < count and _t > start
			var col := UiTheme.ACCENT if lit else Color(1, 1, 1, 0.15)
			var k := clampf((_t - start) / 0.35, 0.0, 1.0) if lit else 1.0
			var s := 1.0 + 0.6 * sin(k * PI) * (1.0 - k)
			if lit:
				draw_circle(c, radius * 1.4, Color(UiTheme.ACCENT, 0.15))
				if k < 1.0:
					draw_arc(c, radius * (1.0 + 1.5 * k), 0, TAU, 40, Color(UiTheme.ACCENT, 1.0 - k), 3.0, true)
			draw_colored_polygon(UiTheme.star_polygon(c, radius * s), col)

	func restart() -> void:
		_t = 0.0


## Full-screen dimmer. With a planet in focus it leaves a lit hole around it, draws
## targeting rings and a connector to the card; a tap on it closes the card.
class FocusLayer extends Control:
	signal tapped
	var hud: Hud
	var target: Building
	var card: Control
	var _mat: ShaderMaterial
	var _t := 0.0
	var _appear := 0.0
	var _burst := 0.0
	var _burst_col := UiTheme.ACCENT

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var sh := Shader.new()
		sh.code = FOCUS_SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		var dim := ColorRect.new()
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.material = _mat
		dim.show_behind_parent = true
		add_child(dim)
		visible = false

	func show_for(b: Building, p_card: Control) -> void:
		target = b
		card = p_card
		_appear = 0.0
		visible = true

	func burst(col: Color) -> void:
		_burst = 1.0
		_burst_col = col

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			accept_event()
			tapped.emit()

	func planet_screen() -> Vector2:
		if target == null or not is_instance_valid(target):
			return Vector2(-1000, -1000)
		return target.get_global_transform_with_canvas().origin

	func planet_radius() -> float:
		return (target.visual_radius() + 10.0) * target.get_global_transform_with_canvas().get_scale().x

	func _process(delta: float) -> void:
		if not visible:
			return
		_t += delta
		_appear = minf(1.0, _appear + delta * 4.0)
		_burst = maxf(0.0, _burst - delta * 1.6)
		var e := 1.0 - pow(1.0 - _appear, 3.0)
		var has_target := target != null and is_instance_valid(target)
		_mat.set_shader_parameter("rect_size", size)
		if has_target:
			_mat.set_shader_parameter("center", planet_screen() - get_global_rect().position)
			_mat.set_shader_parameter("radius", planet_radius())
		else:
			_mat.set_shader_parameter("radius", 0.0)
		_mat.set_shader_parameter("strength", 0.62 * e)
		queue_redraw()

	func _draw() -> void:
		if target == null or not is_instance_valid(target):
			return
		var e := 1.0 - pow(1.0 - _appear, 3.0)
		var c := planet_screen() - get_global_rect().position
		var r := planet_radius()
		var acc := Game.team_color(target.team)
		# Rings that close in when the card opens.
		var r1 := r + 14.0 + 40.0 * (1.0 - e)
		for i in 4:
			var a0 := _t * 0.8 + i * TAU / 4.0
			draw_arc(c, r1, a0, a0 + TAU / 4.0 * 0.55, 18, Color(acc, 0.9 * e), 2.5, true)
		var r2 := r1 + 12.0
		for i in 36:
			var a := i * TAU / 36.0 - _t * 0.3
			var l := 7.0 if i % 9 == 0 else 3.0
			draw_line(c + Vector2(cos(a), sin(a)) * r2, c + Vector2(cos(a), sin(a)) * (r2 + l), Color(acc, 0.45 * e), 1.5, true)
		draw_arc(c, r1 - 8.0, -_t * 1.4, -_t * 1.4 + PI * 0.6, 24, Color(1, 1, 1, 0.35 * e), 1.5, true)
		if _burst > 0.0:
			var k := 1.0 - _burst
			draw_arc(c, r + 10.0 + k * 120.0, 0, TAU, 64, Color(_burst_col, _burst), 4.0 * _burst + 1.0, true)
			draw_arc(c, r + k * 70.0, 0, TAU, 64, Color(Color.WHITE, _burst * 0.7), 2.0, true)
			for i in 12:
				var a := i * TAU / 12.0 + k
				var p0 := c + Vector2(cos(a), sin(a)) * (r + k * 50.0)
				draw_line(p0, p0 + Vector2(cos(a), sin(a)) * 24.0 * _burst, Color(_burst_col.lightened(0.4), _burst), 2.0, true)
		# Connector: planet edge -> elbow -> card edge.
		if card and card.visible:
			var rect := card.get_global_rect()
			rect.position -= get_global_rect().position
			var right := rect.position.x > c.x
			var edge_x := rect.position.x if right else rect.end.x
			var cy := clampf(c.y, rect.position.y + 30.0, rect.end.y - 30.0)
			var start := c + Vector2(r2 + 4.0 if right else -r2 - 4.0, 0)
			var elbow := Vector2(lerpf(start.x, edge_x, 0.5), cy)
			var pts := PackedVector2Array([start, Vector2(elbow.x - (10 if right else -10), start.y), elbow, Vector2(edge_x, cy)])
			draw_polyline(pts, Color(acc, 0.8 * e), 2.0, true)
			draw_circle(start, 4.0, Color(acc, e))
			draw_circle(Vector2(edge_x, cy), 4.0, Color(acc, e))
			# Data pulse travelling along the connector.
			var k := fmod(_t * 1.2, 1.0)
			var total := 0.0
			for i in 3:
				total += pts[i].distance_to(pts[i + 1])
			var d := k * total
			for i in 3:
				var l := pts[i].distance_to(pts[i + 1])
				if d <= l:
					draw_circle(pts[i].lerp(pts[i + 1], d / maxf(l, 0.001)), 3.0, Color(1, 1, 1, 0.9 * e))
					break
				d -= l


## Little live planet for the transform list (same shader as the game).
class PlanetIcon extends Control:
	var kind := 0
	var _mat: ShaderMaterial
	var _t := 0.0

	func _ready() -> void:
		var tr := TextureRect.new()
		tr.texture = SpaceArt.white()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = SpaceArt.planet_material(kind, 2.0 + kind * 3.3)
		_mat.set_shader_parameter("team_color", Game.team_color(Game.PLAYER))
		tr.material = _mat
		add_child(tr)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		_mat.set_shader_parameter("spin", _t * 0.25)


## The planet card. Views: "main" (stats + Améliorer / Transformer), "transform"
## (other planet types with their descriptions) and "confirm" (warning before losing
## upgrades).
class PlanetCard extends VBoxContainer:
	signal closed
	signal upgraded(col: Color)
	signal transformed
	var hud: Hud
	var building: Building
	var view := "main"
	var _pending_type := -1
	var _title: Label
	var _subtitle: Label
	var _level_badge: Label
	var _stats: GridContainer
	var _units: Label
	var _main_box: VBoxContainer
	var _upgrade: Button
	var _transform: Button
	var _tf_box: VBoxContainer
	var _tf_warning: Label
	var _tf_rows: VBoxContainer
	var _confirm_box: VBoxContainer
	var _confirm_text: Label
	var _confirm_go: Button
	var _flash := 0.0

	func _ready() -> void:
		add_theme_constant_override("separation", 10)
		custom_minimum_size = Vector2(430, 0)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 12)
		add_child(head)
		var titles := VBoxContainer.new()
		titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		titles.add_theme_constant_override("separation", 0)
		head.add_child(titles)
		_title = UiTheme.title("", 30, Color.WHITE)
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		titles.add_child(_title)
		_subtitle = UiTheme.label("", 17, UiTheme.TEXT_DIM)
		_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		titles.add_child(_subtitle)
		_level_badge = UiTheme.title("", 20)
		_level_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(_level_badge)
		var close := UiTheme.button("X", Vector2(52, 52))
		close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		close.pressed.connect(func() -> void: closed.emit())
		head.add_child(close)
		add_child(_separator())

		_main_box = VBoxContainer.new()
		_main_box.add_theme_constant_override("separation", 12)
		add_child(_main_box)
		_units = UiTheme.label("", 20, UiTheme.TEXT)
		_units.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_main_box.add_child(_units)
		_stats = GridContainer.new()
		_stats.columns = 3
		_stats.add_theme_constant_override("h_separation", 18)
		_stats.add_theme_constant_override("v_separation", 4)
		_main_box.add_child(_stats)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		_main_box.add_child(row)
		_upgrade = UiTheme.button("", Vector2(200, 84))
		_upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_upgrade.pressed.connect(_on_upgrade)
		row.add_child(_upgrade)
		_transform = UiTheme.accent_button("Transformer", UiTheme.ACCENT_2, Vector2(200, 84))
		_transform.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_transform.pressed.connect(func() -> void: set_view("transform"))
		row.add_child(_transform)

		_tf_box = VBoxContainer.new()
		_tf_box.add_theme_constant_override("separation", 10)
		add_child(_tf_box)
		_tf_warning = UiTheme.label("", 17, UiTheme.WARN)
		_tf_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_tf_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tf_warning.custom_minimum_size = Vector2(430, 0)
		_tf_box.add_child(_tf_warning)
		_tf_rows = VBoxContainer.new()
		_tf_rows.add_theme_constant_override("separation", 12)
		_tf_box.add_child(_tf_rows)
		var back := UiTheme.button("Retour", Vector2(200, 54))
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		back.pressed.connect(func() -> void: set_view("main"))
		_tf_box.add_child(back)

		_confirm_box = VBoxContainer.new()
		_confirm_box.add_theme_constant_override("separation", 14)
		add_child(_confirm_box)
		var warn := UiTheme.title("ATTENTION", 24, UiTheme.WARN)
		_confirm_box.add_child(warn)
		_confirm_text = UiTheme.label("", 19, UiTheme.TEXT)
		_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_confirm_text.custom_minimum_size = Vector2(430, 0)
		_confirm_box.add_child(_confirm_text)
		var crow := HBoxContainer.new()
		crow.add_theme_constant_override("separation", 14)
		_confirm_box.add_child(crow)
		var cancel := UiTheme.button("Annuler", Vector2(200, 64))
		cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cancel.pressed.connect(func() -> void: set_view("transform"))
		crow.add_child(cancel)
		_confirm_go = UiTheme.accent_button("Transformer", UiTheme.WARN, Vector2(200, 64))
		_confirm_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_confirm_go.pressed.connect(func() -> void: _do_transform(_pending_type))
		crow.add_child(_confirm_go)

	func _separator() -> Control:
		var line := ColorRect.new()
		line.color = Color(UiTheme.ACCENT, 0.3)
		line.custom_minimum_size = Vector2(0, 2)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return line

	func open(b: Building) -> void:
		building = b
		set_view("main")

	func set_view(v: String) -> void:
		view = v
		_main_box.visible = v == "main"
		_tf_box.visible = v == "transform"
		_confirm_box.visible = v == "confirm"
		if v == "transform":
			_build_transform_rows()
		refresh()
		var panel := get_parent() as Control
		if panel:
			panel.hide()
			panel.show()

	func _process(delta: float) -> void:
		_flash = maxf(0.0, _flash - delta * 2.5)
		if _flash > 0.0:
			_level_badge.modulate = Color(1, 1, 1).lerp(Color(3, 3, 3), _flash)
			_level_badge.scale = Vector2.ONE * (1.0 + 0.35 * _flash)
		else:
			_level_badge.modulate = Color.WHITE
			_level_badge.scale = Vector2.ONE

	func refresh() -> void:
		var b := building
		if b == null or not is_instance_valid(b):
			return
		var col := Game.team_color(b.team)
		_title.text = tr(Building.TYPE_NAMES[b.type]).to_upper()
		_title.add_theme_color_override("font_color", col.lightened(0.35))
		_subtitle.text = tr(Building.TYPE_ROLES[b.type])
		_level_badge.text = tr("NIV. %d") % b.level
		_level_badge.pivot_offset = _level_badge.size / 2.0
		_units.text = tr("Orbes stationnés : %d / %d") % [int(b.units), b.capacity()]
		for c in _stats.get_children():
			_stats.remove_child(c)
			c.queue_free()
		var nxt := b.level + 1
		var rows: Array = []
		match b.type:
			Building.Type.NEST:
				rows = [
					["Production", "%.1f/s" % b.production_at(b.level), "%.1f/s" % b.production_at(nxt)],
					["Capacité", str(b.capacity_at(b.level)), str(b.capacity_at(nxt))],
					["Défense", "x%.2f" % b.defense_at(b.level), "x%.2f" % b.defense_at(nxt)],
				]
			Building.Type.BEACON:
				rows = [
					["Portée", str(int(b.range_at(b.level))), str(int(b.range_at(nxt)))],
					["Puissance", tr("%d orbes/s") % int(round(b.firepower_at(b.level))), tr("%d orbes/s") % int(round(b.firepower_at(nxt)))],
					["Défense", "x%.2f" % b.defense_at(b.level), "x%.2f" % b.defense_at(nxt)],
					["Capacité", str(b.capacity_at(b.level)), str(b.capacity_at(nxt))],
				]
			_:
				rows = [
					["Attaque orbes", tr("+%d %%") % int(round(b.prism_attack_at(b.level) * 100)), tr("+%d %%") % int(round(b.prism_attack_at(nxt) * 100))],
					["Défense orbes", tr("+%d %%") % int(round(b.prism_defense_at(b.level) * 100)), tr("+%d %%") % int(round(b.prism_defense_at(nxt) * 100))],
					["Blindage tirs", tr("+%d %%") % int(round(b.prism_attack_at(b.level) * 100)), tr("+%d %%") % int(round(b.prism_attack_at(nxt) * 100))],
					["Capacité", str(b.capacity_at(b.level)), str(b.capacity_at(nxt))],
				]
		for r: Array in rows:
			var k := UiTheme.label(r[0], 18, UiTheme.TEXT_DIM)
			k.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_stats.add_child(k)
			var v := UiTheme.label(r[1], 20, Color.WHITE)
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_stats.add_child(v)
			var n := UiTheme.label(("→  " + r[2]) if r[2] != "" else "", 20, Color(0.45, 1.0, 0.6))
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_stats.add_child(n)
		var busy := not b._morph_done
		if b.can_upgrade():
			var cost := b.upgrade_cost()
			_upgrade.text = tr("Améliorer\n%d orbes") % cost
			_upgrade.disabled = busy or b.units < cost
			if not busy and b.units < cost:
				_upgrade.text = tr("Améliorer\n%d / %d orbes") % [int(b.units), cost]
		else:
			_upgrade.text = "Niveau\nunique"
			_upgrade.disabled = true
		_transform.disabled = busy
		if busy:
			_upgrade.text = "Transformation\nen cours"

	func _on_upgrade() -> void:
		var b := building
		if b and b.try_upgrade():
			_flash = 1.0
			upgraded.emit(Game.team_color(b.team))
			refresh()

	func _build_transform_rows() -> void:
		var b := building
		for c in _tf_rows.get_children():
			_tf_rows.remove_child(c)
			c.queue_free()
		var ups := b.level - 1
		if ups >= 1:
			_tf_warning.text = tr("Cette planète a été améliorée %d fois (niveau %d). La transformer la remet au niveau 1.") % [ups, b.level]
			_tf_warning.visible = true
		else:
			_tf_warning.visible = false
		for t: int in Building.PLAYABLE_TYPES:
			if t == b.type:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			var icon := PlanetIcon.new()
			icon.kind = t
			icon.custom_minimum_size = Vector2(84, 84)
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(icon)
			var txt := VBoxContainer.new()
			txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			txt.add_theme_constant_override("separation", 2)
			var name := UiTheme.label(tr(Building.TYPE_NAMES[t]).to_upper(), 22, Color.WHITE)
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			txt.add_child(name)
			var desc := UiTheme.label(Building.TYPE_DESCRIPTIONS[t], 16, UiTheme.TEXT_DIM)
			desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.custom_minimum_size = Vector2(430, 0)
			txt.add_child(desc)
			row.add_child(txt)
			var go := UiTheme.accent_button(tr("%d\norbes") % Building.CONVERT_COST, UiTheme.ACCENT_2, Vector2(96, 84))
			go.add_theme_font_size_override("font_size", 19)
			go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			go.disabled = b.units < Building.CONVERT_COST
			go.pressed.connect(_on_choose.bind(t))
			row.add_child(go)
			_tf_rows.add_child(row)

	func _on_choose(t: int) -> void:
		var b := building
		if b.level >= 2:
			_pending_type = t
			_confirm_text.text = tr("Ta %s a déjà été améliorée %d fois (niveau %d).\nLa transformer en %s la ramène au niveau 1 : ces améliorations seront perdues.") % [
				tr(Building.TYPE_NAMES[b.type]), b.level - 1, b.level, tr(Building.TYPE_NAMES[t])]
			_confirm_go.text = tr("Transformer (%d)") % Building.CONVERT_COST
			set_view("confirm")
		else:
			_do_transform(t)

	func _do_transform(t: int) -> void:
		if building and building.try_convert(t):
			transformed.emit()


# --- Setup -------------------------------------------------------------------

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = _layer_root()
	_root.theme = UiTheme.make()

	var frame := HudFrame.new()
	frame.game = game
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(frame)

	_pause_button = HexButton.new()
	_pause_button.icon_kind = "pause"
	_pause_button.size = Vector2(68, 68)
	_pause_button.position = Vector2(14, 12)
	_pause_button.pressed.connect(_pause)
	_root.add_child(_pause_button)

	_ratio = RatioSelector.new()
	_ratio.index = _ratio_index
	_ratio.position = Vector2(96, 10)
	_ratio.size = Vector2(250, 66)
	_ratio.changed.connect(func(i: int) -> void:
		_ratio_index = i
		_update_ratio())
	_root.add_child(_ratio)

	_speed_button = HexButton.new()
	_speed_button.icon_kind = "speed"
	_speed_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_speed_button.offset_left = -82
	_speed_button.offset_right = -14
	_speed_button.offset_top = 12
	_speed_button.offset_bottom = 80
	_speed_button.pressed.connect(_toggle_speed)
	_root.add_child(_speed_button)

	_bar = PowerBar.new()
	_bar.game = game
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar.offset_left = -210
	_bar.offset_right = 210
	_bar.offset_top = 14
	_bar.offset_bottom = 70
	_root.add_child(_bar)

	_focus = FocusLayer.new()
	_focus.hud = self
	_focus.tapped.connect(_on_focus_tapped)
	add_child(_focus)

	_top = _layer_root()
	_top.theme = _root.theme

	_build_card()
	_build_intro()
	_build_pause()
	_build_end()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_update_ratio()


func _layer_root() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _build_card() -> void:
	var panel := UiTheme.panel()
	panel.visible = false
	_top.add_child(panel)
	_card = PlanetCard.new()
	_card.hud = self
	panel.add_child(_card)
	_card.closed.connect(close_popup)
	_card.upgraded.connect(func(col: Color) -> void: _focus.burst(col))
	_card.transformed.connect(close_popup)


func _build_intro() -> void:
	_intro_panel = _center_panel()
	var vb := _intro_panel.get_child(0)
	vb.add_child(UiTheme.label("MISSION", 16, UiTheme.TEXT_DIM))
	_intro_title = UiTheme.title("", 36)
	vb.add_child(_intro_title)
	_intro_text = UiTheme.label("", 22)
	_intro_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_text.custom_minimum_size = Vector2(620, 0)
	vb.add_child(_intro_text)
	var go := UiTheme.button("C'est parti !", Vector2(300, 72))
	go.pressed.connect(func() -> void:
		_intro_panel.visible = false
		_update_dim()
		get_tree().paused = false)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(go)
	vb.add_child(row)


func _build_pause() -> void:
	_pause_panel = _center_panel()
	var vb := _pause_panel.get_child(0)
	vb.add_child(UiTheme.title("PAUSE", 40))
	var resume := UiTheme.button("Reprendre", Vector2(320, 68))
	resume.pressed.connect(_resume)
	vb.add_child(resume)
	var restart := UiTheme.button("Recommencer", Vector2(320, 68))
	restart.pressed.connect(func() -> void: App.restart())
	vb.add_child(restart)
	var ranges := CheckButton.new()
	ranges.text = "Portée des tourelles"
	ranges.button_pressed = game.show_ranges
	ranges.toggled.connect(func(on: bool) -> void: game.show_ranges = on)
	vb.add_child(ranges)
	var quit := UiTheme.button("Quitter", Vector2(320, 68))
	quit.pressed.connect(_quit)
	vb.add_child(quit)


func _build_end() -> void:
	_end_panel = _center_panel()
	var vb := _end_panel.get_child(0)
	_end_label = UiTheme.title("", 48)
	vb.add_child(_end_label)
	_end_stars = StarRow.new()
	_end_stars.custom_minimum_size = Vector2(300, 80)
	vb.add_child(_end_stars)
	_end_info = UiTheme.label("", 20, Color(1, 1, 1, 0.75))
	vb.add_child(_end_info)
	_next_button = UiTheme.button("Niveau suivant", Vector2(320, 68))
	_next_button.pressed.connect(func() -> void: App.start_next_level())
	vb.add_child(_next_button)
	var replay := UiTheme.button("Rejouer", Vector2(320, 68))
	replay.pressed.connect(func() -> void: App.restart())
	vb.add_child(replay)
	var menu := UiTheme.button("Menu", Vector2(320, 68))
	menu.pressed.connect(_quit)
	vb.add_child(menu)


func _center_panel() -> PanelContainer:
	var p := UiTheme.panel()
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_top.add_child(p)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	return p


# --- Flow --------------------------------------------------------------------

func on_match_started() -> void:
	close_popup()
	if _end_panel == null:
		return
	_end_panel.visible = false
	_pause_panel.visible = false
	_speed_button.fast = false
	_intro_title.text = game.config.get("name", "")
	var hint: String = game.config.get("hint", "")
	var goal := tr("Objectif : détruis tes adversaires ou prends toutes les planètes.")
	_intro_text.text = goal if hint == "" else hint + "\n\n" + goal
	_intro_panel.visible = true
	_intro_panel.reset_size()
	_update_dim()
	get_tree().paused = true


func _update_ratio() -> void:
	game.send_ratio = RATIOS[_ratio_index]


func _toggle_speed() -> void:
	Engine.time_scale = 2.0 if Engine.time_scale < 1.5 else 1.0
	_speed_button.fast = Engine.time_scale > 1.5


func _pause() -> void:
	if game.over or _intro_panel.visible:
		return
	close_popup()
	get_tree().paused = true
	_pause_panel.visible = true
	_pause_panel.reset_size()
	_update_dim()


func _resume() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	_update_dim()


func _quit() -> void:
	Engine.time_scale = 1.0
	if game.config.get("campaign_index", -1) >= 0:
		App.goto_campaign()
	else:
		App.goto_menu()


func _notification(what: int) -> void:
	# Android back button / app sent to background.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if popup_building:
			if _card.view != "main":
				_card.set_view("main" if _card.view == "transform" else "transform")
			else:
				close_popup()
		elif _pause_panel and _pause_panel.visible:
			_resume()
		else:
			_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_pause()


## Opens the planet card and pauses the game while it is open.
func open_popup(b: Building) -> void:
	if game.over:
		return
	popup_building = b
	var panel := _card.get_parent() as Control
	panel.visible = true
	_card.open(b)
	_focus.show_for(b, panel)
	get_tree().paused = true
	_place_card()


func close_popup() -> void:
	var was_open := popup_building != null
	popup_building = null
	if _card:
		(_card.get_parent() as Control).visible = false
	if _focus:
		_focus.target = null
	if was_open:
		_update_dim()
		if not _pause_panel.visible and not _intro_panel.visible and not _end_panel.visible:
			get_tree().paused = false


func _on_focus_tapped() -> void:
	if popup_building:
		close_popup()


## Dims the game behind the centre panels.
func _update_dim() -> void:
	if _focus == null:
		return
	var modal := _pause_panel.visible or _intro_panel.visible or _end_panel.visible
	if popup_building:
		return
	_focus.target = null
	_focus.visible = modal
	if modal:
		_focus._appear = 0.0


func _process(_delta: float) -> void:
	if game == null:
		return
	if popup_building:
		if not is_instance_valid(popup_building) or popup_building.team != Game.PLAYER or game.over:
			close_popup()
		else:
			_card.refresh()
			_place_card()


## Puts the card beside the planet, on the side with the most room.
func _place_card() -> void:
	var panel := _card.get_parent() as Control
	panel.reset_size()
	var view := _top.get_global_rect()
	var anchor := _focus.planet_screen() - view.position
	var r := _focus.planet_radius() + 70.0
	var sz := panel.size
	var pos := Vector2.ZERO
	if anchor.x + r + sz.x <= view.size.x - 16 or anchor.x < view.size.x / 2.0:
		pos.x = anchor.x + r
	else:
		pos.x = anchor.x - r - sz.x
	pos.x = clampf(pos.x, 16, maxf(16, view.size.x - sz.x - 16))
	pos.y = clampf(anchor.y - sz.y / 2.0, 90, maxf(90, view.size.y - sz.y - 16))
	panel.position = pos


func show_end(victory: bool, stars: int, time: float, new_best: bool) -> void:
	close_popup()
	_intro_panel.visible = false
	_pause_panel.visible = false
	_end_label.text = "VICTOIRE" if victory else "DÉFAITE"
	_end_label.add_theme_color_override("font_color", UiTheme.ACCENT if victory else UiTheme.DANGER)
	_end_stars.visible = victory
	_end_stars.count = stars
	_end_stars.restart()
	var secs := int(time)
	var info := tr("Temps : %d:%02d") % [secs / 60, secs % 60]
	if victory:
		var par: Array = game.config.get("par", [0, 0])
		info += "\n" + tr("3 étoiles en moins de %d:%02d") % [int(par[0]) / 60, int(par[0]) % 60]
		if new_best:
			info += "\n" + tr("Nouveau record !")
	_end_info.text = info
	_next_button.visible = victory and App.has_next_level()
	_end_panel.visible = true
	_end_panel.reset_size()
	_update_dim()


## True if a screen point lies on an interactive HUD element. Touch events reach the
## game even when a button handles the emulated mouse event, so the game asks first.
func is_over_ui(screen_pos: Vector2) -> bool:
	for c: Control in [_pause_button, _ratio, _speed_button, _focus, _card.get_parent(), _end_panel, _pause_panel, _intro_panel]:
		if c.visible and c.get_global_rect().has_point(screen_pos):
			return true
	return false


## Keeps HUD buttons clear of notches and rounded corners on phones.
func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0 or win.y <= 0:
		return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var vp := get_viewport().get_visible_rect().size
	var k := vp / win
	for c: Control in [_root, _top]:
		c.offset_left = safe.position.x * k.x
		c.offset_top = safe.position.y * k.y
		c.offset_right = -maxf(0.0, win.x - safe.end.x) * k.x
		c.offset_bottom = -maxf(0.0, win.y - safe.end.y) * k.y
