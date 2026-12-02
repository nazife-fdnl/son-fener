extends Node2D
## A jagged rock with surf around it. Only visible where light falls (darkness overlay).

var radius := 20.0
var points := PackedVector2Array()
var top := PackedVector2Array()
var memory := 0.0     # seconds the player "remembers" this rock after it was lit
var t := 0.0


func setup(pos: Vector2, r: float) -> void:
	position = pos
	radius = r
	t = randf() * 10.0
	var n := 9 + randi() % 4
	for i in n:
		var a := TAU * i / n + randf_range(-0.15, 0.15)
		var rr := r * randf_range(0.78, 1.12)
		points.append(Vector2.from_angle(a) * rr)
		top.append(Vector2.from_angle(a) * rr * 0.55 + Vector2(-r * 0.12, -r * 0.15))


func _process(delta: float) -> void:
	t += delta
	memory = max(memory - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	# surf rings
	for i in 2:
		var k := fmod(t * 0.5 + i * 0.5, 1.0)
		draw_arc(Vector2.ZERO, radius * (1.15 + k * 0.6), 0, TAU, 28, Color(0.85, 0.95, 1.0, 0.45 * (1.0 - k)), 2.0)
	draw_colored_polygon(points, Color(0.18, 0.18, 0.2))
	draw_colored_polygon(top, Color(0.32, 0.31, 0.33))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(0.08, 0.08, 0.1), 2.0)
