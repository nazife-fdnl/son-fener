extends Control
## HUD, title screen and game-over screen, all drawn by hand.

const Fonts := preload("res://scripts/fonts.gd")

var game
var f_title: Font
var f_body: Font
var f_bold: Font


func _ready() -> void:
	f_title = Fonts.title()
	f_body = Fonts.body(false)
	f_bold = Fonts.body(true)


func text(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT,
		font: Font = null, width := -1.0, outline := 6) -> void:
	if font == null:
		font = f_bold
	if outline > 0:
		draw_string_outline(font, pos, s, align, width, size, outline, Color(0, 0, 0, col.a * 0.75))
	draw_string(font, pos, s, align, width, size, col)


func center(y: float, s: String, size: int, col: Color, font: Font = null, outline := 6) -> void:
	text(Vector2(0, y), s, size, col, HORIZONTAL_ALIGNMENT_CENTER, font, 1280.0, outline)


func _draw() -> void:
	if game == null:
		return
	match game.state:
		game.State.TITLE:
			_draw_title()
		game.State.OVER:
			_draw_hud()
			_draw_over()
		_:
			_draw_hud()
			_draw_banner()


func _draw_title() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.35))
	var gold := Color(1.0, 0.86, 0.5)
	center(170, "SON FENER", 96, gold, f_title, 10)
	center(216, "Karanlıkta tek bir ışık, onlarca hayat.", 26, Color(0.85, 0.9, 0.95), f_body)
	center(250, "2026'dan 2050'ye: iklim değişirken fırtınalar büyüyor.", 18, Color(0.65, 0.85, 0.95), f_body)
	var lines := [
		["FARE", "Işığı çevir — ışığa yakalanan gemi limana döner"],
		["SPACE / SAĞ TIK", "Flaş — rüzgâr türbini şarj eder, her yer aydınlanır"],
		["DİKKAT", "Kayalar sadece ışıkta görünür, sonra hafızanda solar"],
		["DENİZ", "Çarpan tanker petrol sızdırır — deniz ölürse oyun biter"],
	]
	var y := 310.0
	for l in lines:
		text(Vector2(250, y), l[0], 20, gold, HORIZONTAL_ALIGNMENT_RIGHT, f_bold, 190)
		text(Vector2(462, y), l[1], 20, Color(0.92, 0.94, 0.97), HORIZONTAL_ALIGNMENT_LEFT, f_body)
		y += 36.0
	var a := 0.55 + 0.45 * sin(game.time * 3.0)
	center(510, "Başlamak için TIKLA", 30, Color(1, 1, 1, a), f_bold)
	if game.best > 0:
		center(546, "En iyi skor: %d" % game.best, 20, Color(0.7, 0.8, 0.9), f_body)
	center(705, "F: tam ekran   ·   M: ses aç/kapat   ·   A/D veya ok tuşları ile de çevirebilirsin", 15, Color(0.6, 0.68, 0.75), f_body, 4)


func _draw_hud() -> void:
	var gold := Color(1.0, 0.86, 0.5)
	# score
	text(Vector2(28, 40), "PUAN", 15, Color(0.7, 0.8, 0.9), HORIZONTAL_ALIGNMENT_LEFT, f_bold)
	text(Vector2(28, 80), str(game.score), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, f_title, -1, 8)
	if game.combo > 1:
		text(Vector2(28, 110), "x%d KOMBO" % game.combo, 20, gold)
	# wave
	center(38, "YIL %d" % game.year(), 26, gold, f_title)
	var sailing: int = game._active_ships()
	var done: int = game.wave_total - game.to_spawn - sailing
	var info := "Gemi %d / %d" % [done, game.wave_total]
	if game.fog:
		info += "   ·   SİS"
	if game.storm:
		info += "   ·   FIRTINA"
	center(64, info, 17, Color(0.8, 0.88, 0.95), f_body)
	# lives (little boats)
	for i in game.MAX_LIVES:
		var p := Vector2(1240 - i * 38, 42)
		var full: bool = i < game.lives
		var hull := PackedVector2Array([p + Vector2(-14, -2), p + Vector2(14, -2), p + Vector2(9, 8), p + Vector2(-9, 8)])
		if full:
			draw_colored_polygon(hull, Color(1.0, 0.86, 0.5))
			draw_line(p + Vector2(0, -2), p + Vector2(0, -18), Color(1.0, 0.86, 0.5), 2.0)
			draw_colored_polygon(PackedVector2Array([p + Vector2(1, -17), p + Vector2(11, -5), p + Vector2(1, -5)]), Color(0.95, 0.95, 0.9))
		else:
			var h2 := hull.duplicate()
			h2.append(hull[0])
			draw_polyline(h2, Color(1, 1, 1, 0.25), 1.5)
	text(Vector2(1060, 80), "CAN", 15, Color(0.7, 0.8, 0.9), HORIZONTAL_ALIGNMENT_RIGHT, f_bold, 194)
	# sea health
	var sh: float = clampf(game.sea_health / game.MAX_SEA, 0.0, 1.0)
	var sr := Rect2(1074, 100, 180, 10)
	draw_rect(sr, Color(0, 0, 0, 0.5))
	var scol := Color(1.0, 0.3, 0.25).lerp(Color(1.0, 0.8, 0.3), clampf(sh * 2.0, 0.0, 1.0)) if sh < 0.5 \
		else Color(1.0, 0.8, 0.3).lerp(Color(0.3, 0.85, 0.95), (sh - 0.5) * 2.0)
	draw_rect(Rect2(sr.position, Vector2(sr.size.x * sh, sr.size.y)), scol)
	draw_rect(sr, Color(1, 1, 1, 0.35), false, 1.0)
	text(Vector2(1060, 128), "DENİZ SAĞLIĞI  %d%%" % int(round(sh * 100.0)), 15, scol.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_RIGHT, f_bold, 194)
	# flash meter
	var ready: bool = game.flash_cd <= 0.0
	var k: float = 1.0 - game.flash_cd / game.FLASH_COOLDOWN
	var r := Rect2(28, 668, 180, 12)
	draw_rect(r, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), gold if ready else Color(0.55, 0.6, 0.7))
	draw_rect(r, Color(1, 1, 1, 0.35), false, 1.0)
	text(Vector2(28, 658), "FLAŞ HAZIR  [SPACE]" if ready else "Rüzgâr türbini şarj ediyor", 15,
		gold if ready else Color(0.7, 0.75, 0.85), HORIZONTAL_ALIGNMENT_LEFT, f_bold)
	# wind
	var wc := Vector2(1200, 670)
	var wv: Vector2 = game.wind
	var wlen := clampf(wv.length() * 2.0, 10.0, 46.0)
	var wd := wv.normalized() if wv.length() > 0.1 else Vector2.RIGHT
	draw_line(wc - wd * wlen * 0.5, wc + wd * wlen * 0.5, Color(0.8, 0.9, 1.0, 0.8), 2.5)
	draw_colored_polygon(PackedVector2Array([wc + wd * (wlen * 0.5 + 8), wc + wd * wlen * 0.5 + wd.orthogonal() * 6,
		wc + wd * wlen * 0.5 - wd.orthogonal() * 6]), Color(0.8, 0.9, 1.0, 0.8))
	text(Vector2(1100, 660), "RÜZGÂR", 14, Color(0.7, 0.8, 0.9), HORIZONTAL_ALIGNMENT_RIGHT, f_bold, 60)


func _draw_banner() -> void:
	if game.state == game.State.BREAK and game.fact.size() > 0 and game.banner_t <= 1.2:
		_draw_fact()
	if game.banner_t <= 0.0:
		return
	var a: float = clamp(game.banner_t, 0.0, 1.0) * clamp((3.0 - game.banner_t) * 4.0, 0.0, 1.0)
	draw_rect(Rect2(0, 250, 1280, 120), Color(0, 0, 0, 0.35 * a))
	center(320, game.banner, 54, Color(1.0, 0.86, 0.5, a), f_title, 8)
	center(354, game.banner_sub, 22, Color(0.9, 0.94, 1.0, a), f_body)


func _draw_fact() -> void:
	var k: float = clampf((1.2 - game.banner_t) * 2.0, 0.0, 1.0) * clampf(game.break_timer * 2.0, 0.0, 1.0)
	var box := Rect2(190, 230, 900, 190)
	draw_rect(box, Color(0.01, 0.04, 0.08, 0.86 * k))
	draw_rect(box, Color(1.0, 0.86, 0.5, 0.5 * k), false, 1.5)
	text(Vector2(box.position.x + 30, box.position.y + 40), "BİLİYOR MUYDUN?", 16, Color(1.0, 0.86, 0.5, k), HORIZONTAL_ALIGNMENT_LEFT, f_bold, -1, 0)
	text(Vector2(0, 318), game.fact[0], 26, Color(0.95, 0.97, 1.0, k), HORIZONTAL_ALIGNMENT_CENTER, f_bold, 1280.0, 0)
	text(Vector2(0, 354), game.fact[1], 20, Color(0.75, 0.85, 0.92, k), HORIZONTAL_ALIGNMENT_CENTER, f_body, 1280.0, 0)
	text(Vector2(box.position.x, 400), game.fact[2] + "     ·     devam etmek için tıkla", 14, Color(0.55, 0.65, 0.75, k), HORIZONTAL_ALIGNMENT_CENTER, f_body, box.size.x, 0)


func _draw_over() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0.01, 0.03, 0.72))
	var gold := Color(1.0, 0.86, 0.5)
	center(200, "DENİZ ÖLDÜ" if game.sea_died else "FENER SÖNDÜ", 78, gold, f_title, 10)
	center(245, "Petrol sızıntıları denizi boğdu." if game.sea_died else "%d fırtınası çok sertti." % game.year(), 22, Color(0.8, 0.86, 0.92), f_body)
	center(330, str(game.score), 64, Color.WHITE, f_title, 8)
	var newrec: bool = game.score >= game.best and game.score > 0
	center(370, "YENİ REKOR!" if newrec else "En iyi: %d" % game.best, 22, gold if newrec else Color(0.75, 0.82, 0.9), f_bold)
	center(425, "Kurtarılan gemi: %d     ·     Ulaşılan yıl: %d" % [game.saved_total, game.year()], 22, Color(0.9, 0.93, 0.97), f_body)
	center(458, "Önlenen petrol sızıntısı: %d     ·     Deniz sağlığı: %%%d" % [game.spills_prevented, int(game.sea_health)], 20, Color(0.6, 0.9, 0.95), f_body)
	center(500, "Gerçek denizlerde ikinci şans yok.", 18, Color(0.6, 0.7, 0.8), f_body)
	if game.over_timer <= 0.0:
		var a := 0.55 + 0.45 * sin(game.time * 3.0)
		center(560, "Tekrar oynamak için TIKLA", 28, Color(1, 1, 1, a), f_bold)
