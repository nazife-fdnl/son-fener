extends Node2D
## Everything that is drawn above the darkness: coast silhouette, harbour, the
## lighthouse itself, remembered rocks, ship markers, rain and floating texts.

const Fonts := preload("res://scripts/fonts.gd")

var game
var coast := PackedVector2Array()
var drops: Array = []
var font: Font


func _ready() -> void:
	font = Fonts.body(true)
	var x := -20.0
	coast.append(Vector2(-20, 760))
	while x <= 1300.0:
		var y := 702.0 + sin(x * 0.02) * 5.0 + sin(x * 0.051) * 4.0
		if absf(x - 640.0) < 120.0:
			y = 712.0  # harbour basin
		coast.append(Vector2(x, y))
		x += 20.0
	coast.append(Vector2(1300, 760))
	for i in 170:
		drops.append(Vector2(randf_range(0, 1280), randf_range(0, 720)))


func _process(delta: float) -> void:
	if game == null:
		return
	var fall := Vector2(game.wind.x * 9.0 + 40.0, 620.0)
	for i in drops.size():
		var p: Vector2 = drops[i] + fall * delta * (0.8 + 0.4 * float(i % 5) / 5.0)
		if p.y > 730.0:
			p = Vector2(randf_range(-100, 1300), -10)
		if p.x > 1300.0:
			p.x -= 1400.0
		elif p.x < -120.0:
			p.x += 1400.0
		drops[i] = p


func _draw() -> void:
	if game == null:
		return
	_draw_spills()
	_draw_remembered_rocks()
	_draw_harbour()
	_draw_coast()
	_draw_turbine()
	_draw_lighthouse()
	_draw_ship_markers()
	_draw_rain()
	if game.flash_ring > 0.0:
		var k: float = game.flash_ring
		draw_arc(game.LAMP_POS, 40.0 + k * 1300.0, 0, TAU, 96, Color(1, 0.95, 0.8, 0.5 * (1.0 - k)), 6.0 * (1.0 - k) + 1.0)
	for f in game.floaters:
		var a: float = clamp(1.6 - f.t, 0.0, 1.0)
		var c: Color = f.color
		c.a = a
		draw_string_outline(font, f.pos - Vector2(80, 0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 160, 22, 6, Color(0, 0, 0, a * 0.8))
		draw_string(font, f.pos - Vector2(80, 0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 160, 22, c)


func _draw_spills() -> void:
	for sp in game.spills:
		var r: float = sp.r
		var c: Vector2 = sp.pos
		var t: float = sp.t
		# irregular dark blob with an oily rainbow sheen
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			var wob := 1.0 + 0.16 * sin(a * 3.0 + t * 0.4) + 0.1 * sin(a * 5.0 - t * 0.3)
			pts.append(c + Vector2.from_angle(a) * r * wob)
		draw_colored_polygon(pts, Color(0.03, 0.025, 0.02, 0.72))
		# inner darker core
		var core := PackedVector2Array()
		for p in pts:
			core.append(c + (p - c) * 0.6)
		draw_colored_polygon(core, Color(0.0, 0.0, 0.0, 0.35))
		# drifting oily sheen patches
		for k in 7:
			var ang := k * 2.3 + t * 0.08
			var off := Vector2.from_angle(ang) * r * (0.25 + 0.5 * fmod(k * 0.37, 1.0))
			var hue := fmod(0.55 + k * 0.11 + t * 0.03, 1.0)
			draw_circle(c + off, r * (0.16 + 0.06 * (k % 3)), Color.from_hsv(hue, 0.5, 0.75, 0.07))
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(0.35, 0.3, 0.45, 0.4), 1.5)


func _draw_turbine() -> void:
	var base := Vector2(470, 704)
	var hub := Vector2(470, 618)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 0), hub + Vector2(-2, 0),
		hub + Vector2(2, 0), base + Vector2(5, 0)]), Color(0.78, 0.80, 0.82))
	draw_rect(Rect2(hub + Vector2(-6, -4), Vector2(12, 8)), Color(0.85, 0.87, 0.9))
	for i in 3:
		var a: float = game.turbine_angle + TAU * i / 3.0
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([hub + n * 3.0, hub + d * 46.0 + n * 1.0,
			hub + d * 46.0 - n * 1.0, hub - n * 2.0]), Color(0.92, 0.93, 0.95))
	draw_circle(hub, 4.0, Color(0.7, 0.72, 0.75))
	# status light: green when the flash is charged
	var ready: bool = game.flash_cd <= 0.0
	draw_circle(hub + Vector2(0, -7), 2.5, Color(0.4, 1.0, 0.5) if ready else Color(1.0, 0.7, 0.2))
	# energy cable to the lighthouse
	var k: float = 1.0 - game.flash_cd / game.FLASH_COOLDOWN
	draw_line(base + Vector2(0, -2), Vector2(605, 702), Color(1.0, 0.85, 0.4, 0.15 + 0.35 * k), 2.0)


func _draw_remembered_rocks() -> void:
	for r in game.rocks_node.get_children():
		if r.memory <= 0.0:
			continue
		var a: float = clamp(r.memory / 4.0, 0.0, 1.0) * 0.45
		var pts := PackedVector2Array()
		for p in r.points:
			pts.append(r.position + p)
		pts.append(pts[0])
		draw_polyline(pts, Color(0.55, 0.85, 1.0, a), 1.5, true)


func _draw_coast() -> void:
	draw_colored_polygon(coast, Color(0.035, 0.05, 0.06))
	var edge := coast.slice(1, coast.size() - 1)
	draw_polyline(edge, Color(0.25, 0.33, 0.36, 0.7), 2.0, true)
	# rocky islet under the lighthouse
	var islet := PackedVector2Array()
	for i in 20:
		var a := PI + PI * i / 19.0
		islet.append(Vector2(640, 694) + Vector2(cos(a) * 46.0, sin(a) * 18.0))
	islet.append(Vector2(686, 712))
	islet.append(Vector2(594, 712))
	draw_colored_polygon(islet, Color(0.10, 0.11, 0.12))


func _draw_harbour() -> void:
	var hp: Vector2 = game.HARBOR_POS
	var r: float = game.HARBOR_R
	var pulse := 0.5 + 0.5 * sin(game.time * 2.0)
	# dashed ring showing the safe zone
	var dashes := 28
	for i in dashes:
		if i % 2 == 0:
			var a0 := PI + PI * i / dashes
			draw_arc(hp, r, a0, a0 + PI / dashes, 4, Color(0.55, 1.0, 0.75, 0.18 + 0.12 * pulse), 2.0)
	# piers
	for px in [568.0, 712.0]:
		draw_rect(Rect2(px - 5, 628, 10, 80), Color(0.30, 0.22, 0.14))
		for k in 5:
			draw_line(Vector2(px - 5, 636 + k * 15), Vector2(px + 5, 636 + k * 15), Color(0.18, 0.13, 0.08), 1.5)
		draw_circle(Vector2(px, 626), 3.0, Color(0.5, 1.0, 0.6) if px < 640 else Color(1.0, 0.4, 0.35))
		draw_circle(Vector2(px, 626), 9.0 + pulse * 3.0, Color(1, 1, 0.8, 0.07))


func _draw_lighthouse() -> void:
	var c: Vector2 = game.LAMP_POS
	var base_y := c.y + 92.0
	var top_y := c.y + 16.0
	var bw := 22.0
	var tw := 13.0
	var white := Color(0.90, 0.88, 0.82)
	var red := Color(0.78, 0.22, 0.20)
	var tower := PackedVector2Array([Vector2(c.x - bw, base_y), Vector2(c.x - tw, top_y),
		Vector2(c.x + tw, top_y), Vector2(c.x + bw, base_y)])
	draw_colored_polygon(tower, white)
	# red bands
	for band in [[0.18, 0.36], [0.56, 0.74]]:
		var y0: float = lerp(base_y, top_y, band[0])
		var y1: float = lerp(base_y, top_y, band[1])
		var w0: float = lerp(bw, tw, band[0])
		var w1: float = lerp(bw, tw, band[1])
		draw_colored_polygon(PackedVector2Array([Vector2(c.x - w0, y0), Vector2(c.x - w1, y1),
			Vector2(c.x + w1, y1), Vector2(c.x + w0, y0)]), red)
	# shading on the right side
	draw_colored_polygon(PackedVector2Array([Vector2(c.x + 4, base_y), Vector2(c.x + 2, top_y),
		Vector2(c.x + tw, top_y), Vector2(c.x + bw, base_y)]), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(c.x - 4, base_y - 18, 8, 14), Color(0.2, 0.15, 0.1))
	# gallery
	draw_rect(Rect2(c.x - 19, top_y - 4, 38, 5), Color(0.15, 0.16, 0.18))
	for i in 7:
		draw_line(Vector2(c.x - 18 + i * 6, top_y - 4), Vector2(c.x - 18 + i * 6, top_y - 10), Color(0.15, 0.16, 0.18), 1.0)
	draw_line(Vector2(c.x - 19, top_y - 10), Vector2(c.x + 19, top_y - 10), Color(0.15, 0.16, 0.18), 1.5)
	# lantern room
	var pulse := 0.85 + 0.15 * sin(game.time * 6.0)
	draw_rect(Rect2(c.x - 10, c.y - 12, 20, 24), Color(1.0, 0.86, 0.5) * pulse)
	draw_line(Vector2(c.x - 3, c.y - 12), Vector2(c.x - 3, c.y + 12), Color(0.3, 0.25, 0.2, 0.6), 1.0)
	draw_line(Vector2(c.x + 4, c.y - 12), Vector2(c.x + 4, c.y + 12), Color(0.3, 0.25, 0.2, 0.6), 1.0)
	draw_circle(c, 6.0, Color(1, 1, 0.92))
	# roof
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - 14, c.y - 12), Vector2(c.x, c.y - 30),
		Vector2(c.x + 14, c.y - 12)]), Color(0.16, 0.18, 0.2))
	draw_circle(Vector2(c.x, c.y - 31), 3.0, Color(0.16, 0.18, 0.2))


func _draw_ship_markers() -> void:
	var blink := fmod(game.time * 4.0, 1.0) < 0.6
	for s in game.ships_node.get_children():
		if s.state != 0:
			continue
		var p: Vector2 = s.position
		if s.lit:
			draw_arc(p, s.radius + 10.0, 0, TAU, 32, Color(1.0, 0.85, 0.45, 0.55), 2.0, true)
		if s.danger and blink:
			var m := p + Vector2(0, -s.radius - 22.0)
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -11), m + Vector2(10, 7), m + Vector2(-10, 7)]), Color(1.0, 0.3, 0.25))
			draw_string(font, m + Vector2(-10, 6), "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color.WHITE)
		# off-screen arrows for ships about to enter
		if not s.entered:
			var q := Vector2(clamp(p.x, 18, 1262), clamp(p.y, 18, 702))
			var dir := (p - q).normalized() if p != q else Vector2.UP
			var side := dir.orthogonal()
			draw_colored_polygon(PackedVector2Array([q + dir * 10, q - dir * 6 + side * 8, q - dir * 6 - side * 8]),
				Color(1.0, 0.85, 0.45, 0.85 if blink else 0.5))


func _draw_rain() -> void:
	var n := 170 if game.storm else 70
	var slant := Vector2(game.wind.x * 9.0 + 40.0, 620.0).normalized() * 13.0
	for i in n:
		var p: Vector2 = drops[i]
		draw_line(p, p + slant, Color(0.7, 0.8, 0.95, 0.22), 1.0)
