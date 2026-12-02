extends Node2D
## Additive "god ray" glow of the beam, drawn above the darkness.

var game


func _draw() -> void:
	if game == null:
		return
	var lamp: Vector2 = game.LAMP_POS
	var ang: float = game.beam_angle
	var half: float = game.BEAM_HALF
	var length: float = game.beam_len * 0.95
	var strength := 0.20 + (0.18 if game.fog else 0.0)
	var seg := 14
	var pts := PackedVector2Array([lamp])
	var cols := PackedColorArray([Color(1.0, 0.85, 0.5, strength)])
	for i in seg + 1:
		var a := ang - half + 2.0 * half * i / seg
		var edge := absf(float(i) / seg - 0.5) * 2.0
		pts.append(lamp + Vector2.from_angle(a) * length)
		cols.append(Color(1.0, 0.85, 0.5, strength * 0.15 * (1.0 - edge)))
	# fan as triangles so vertex colours interpolate nicely
	for i in seg:
		draw_polygon(PackedVector2Array([pts[0], pts[i + 1], pts[i + 2]]),
			PackedColorArray([cols[0], cols[i + 1], cols[i + 2]]))
	# lamp bloom
	var pulse := 0.85 + 0.15 * sin(game.time * 6.0)
	for r in [60.0, 34.0, 16.0]:
		draw_circle(lamp, r * pulse, Color(1.0, 0.8, 0.45, 0.10))
	if game.flash > 0.0:
		draw_rect(Rect2(0, 0, game.W, game.H), Color(0.9, 0.9, 1.0, game.flash * 0.12))
	if game.lightning > 0.0:
		draw_rect(Rect2(0, 0, game.W, game.H), Color(0.7, 0.8, 1.0, game.lightning * 0.18))
