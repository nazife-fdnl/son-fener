extends Node2D
## A ship drifting in the dark. When caught in the beam it turns toward the lighthouse.

enum Kind { FISHER, SPEED, CARGO, TANKER }
enum St { SAILING, SAVED, SINKING }

const DATA := {
	Kind.FISHER: {"name": "Balıkçı", "speed": 46.0, "turn": 1.7, "r": 13.0, "pts": 100,
		"len": 34.0, "wid": 14.0, "hull": Color(0.62, 0.40, 0.22), "deck": Color(0.80, 0.66, 0.45)},
	Kind.SPEED: {"name": "Sürat", "speed": 76.0, "turn": 2.6, "r": 11.0, "pts": 150,
		"len": 30.0, "wid": 11.0, "hull": Color(0.85, 0.85, 0.88), "deck": Color(0.25, 0.55, 0.85)},
	Kind.CARGO: {"name": "Yük", "speed": 30.0, "turn": 0.65, "r": 20.0, "pts": 250,
		"len": 62.0, "wid": 22.0, "hull": Color(0.55, 0.16, 0.14), "deck": Color(0.35, 0.37, 0.40)},
	Kind.TANKER: {"name": "Tanker", "speed": 30.0, "turn": 0.75, "r": 19.0, "pts": 300,
		"len": 66.0, "wid": 20.0, "hull": Color(0.13, 0.14, 0.16), "deck": Color(0.62, 0.20, 0.16)},
}

var kind: int = Kind.FISHER
var state: int = St.SAILING
var heading := 0.0
var speed := 40.0
var turn_rate := 1.0
var radius := 10.0
var pts := 100
var lit := false
var slow := 1.0
var lit_glow := 0.0        # smoothed 0..1 for visuals
var danger := false
var entered := false
var drift := Vector2.ZERO
var fade := 1.0
var t := 0.0
var sink_target := Vector2.ZERO
var d: Dictionary


func setup(k: int, pos: Vector2, head: float, speed_mult: float) -> void:
	kind = k
	d = DATA[k]
	position = pos
	heading = head
	rotation = head
	speed = d.speed * speed_mult
	turn_rate = d.turn
	radius = d.r
	pts = d.pts
	t = randf() * 10.0


func velocity() -> Vector2:
	# in the dark captains go carefully; in the light they dare to speed up
	return Vector2.from_angle(heading) * speed * (0.72 + 0.28 * lit_glow) * slow + drift


func update_ship(delta: float, target: Vector2, rocks: Array = []) -> void:
	t += delta
	lit_glow = move_toward(lit_glow, 1.0 if lit else 0.0, delta * 4.0)
	match state:
		St.SAILING:
			if lit:
				# The light lets the captain see: head for the harbour, steer around known rocks.
				var want := (target - position).normalized()
				var fwd := Vector2.from_angle(heading)
				for r in rocks:
					if r.memory <= 0.0:
						continue
					var to_r: Vector2 = r.position - position
					var dist := to_r.length()
					var reach: float = r.radius + radius + 70.0
					if dist > reach or to_r.dot(fwd) < -10.0:
						continue
					var side := signf(fwd.cross(to_r))
					if side == 0.0:
						side = 1.0
					var push := fwd.rotated(-side * PI / 2)  # steer to the free side
					want += push * (1.0 - dist / reach) * 2.6
				heading = rotate_toward(heading, want.angle(), turn_rate * delta)
			else:
				# a little helpless wandering in the dark
				heading += sin(t * 0.7 + position.x * 0.01) * 0.06 * delta
			position += velocity() * delta
			rotation = heading
		St.SAVED:
			fade -= delta * 1.2
			position = position.move_toward(sink_target, speed * 1.2 * delta)
			scale = Vector2.ONE * max(fade, 0.0)
		St.SINKING:
			fade -= delta * 0.55
			rotation += delta * 0.9
			scale = Vector2.ONE * (0.4 + 0.6 * max(fade, 0.0))
	modulate.a = clamp(fade, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var L: float = d.len
	var Wd: float = d.wid
	var bob := sin(t * 3.0) * 0.6
	# wake
	if state == St.SAILING:
		for i in 3:
			var off := -L * 0.5 - 6.0 - i * 9.0 - fmod(t * 14.0, 9.0)
			var a := 0.35 - i * 0.1
			draw_line(Vector2(-L * 0.5, -Wd * 0.3), Vector2(off, -Wd * 0.7 - i * 3.0), Color(0.8, 0.9, 1.0, a), 1.5)
			draw_line(Vector2(-L * 0.5, Wd * 0.3), Vector2(off, Wd * 0.7 + i * 3.0), Color(0.8, 0.9, 1.0, a), 1.5)
	# hull
	var hull := PackedVector2Array([
		Vector2(L * 0.5, 0), Vector2(L * 0.22, -Wd * 0.5), Vector2(-L * 0.5, -Wd * 0.42),
		Vector2(-L * 0.5, Wd * 0.42), Vector2(L * 0.22, Wd * 0.5)])
	for i in hull.size():
		hull[i].y += bob
	draw_colored_polygon(hull, d.hull)
	var deck := PackedVector2Array()
	for p in hull:
		deck.append(p * 0.72 + Vector2(-L * 0.04, 0))
	draw_colored_polygon(deck, d.deck)
	match kind:
		Kind.FISHER:
			draw_rect(Rect2(-L * 0.28, -Wd * 0.25 + bob, L * 0.3, Wd * 0.5), Color(0.9, 0.88, 0.8))
			draw_line(Vector2(L * 0.1, bob), Vector2(L * 0.45, bob - 2), Color(0.3, 0.2, 0.1), 1.5)
		Kind.SPEED:
			draw_rect(Rect2(-L * 0.12, -Wd * 0.3 + bob, L * 0.22, Wd * 0.6), Color(0.15, 0.2, 0.3))
		Kind.CARGO:
			var cols := [Color(0.85, 0.55, 0.15), Color(0.2, 0.45, 0.65), Color(0.75, 0.25, 0.2), Color(0.3, 0.6, 0.35)]
			for i in 4:
				draw_rect(Rect2(-L * 0.18 + i * L * 0.13, -Wd * 0.3 + bob, L * 0.11, Wd * 0.6), cols[i])
			draw_rect(Rect2(-L * 0.42, -Wd * 0.32 + bob, L * 0.16, Wd * 0.64), Color(0.92, 0.92, 0.9))
		Kind.TANKER:
			draw_line(Vector2(-L * 0.3, bob), Vector2(L * 0.32, bob), Color(0.85, 0.8, 0.7), 2.0)
			for i in 4:
				draw_circle(Vector2(-L * 0.22 + i * L * 0.15, bob), Wd * 0.2, Color(0.82, 0.30, 0.22))
				draw_circle(Vector2(-L * 0.22 + i * L * 0.15, bob), Wd * 0.1, Color(0.95, 0.5, 0.35))
			draw_rect(Rect2(-L * 0.46, -Wd * 0.3 + bob, L * 0.14, Wd * 0.6), Color(0.92, 0.92, 0.9))
	# lantern
	var lc := Color(1.0, 0.85, 0.45).lerp(Color(1, 1, 0.85), lit_glow)
	draw_circle(Vector2(L * 0.05, bob), 2.6 + lit_glow * 1.2, lc)
	if state == St.SINKING:
		for i in 5:
			var bp := Vector2(sin(t * 3.0 + i) * L * 0.4, cos(t * 2.0 + i * 1.7) * Wd * 0.8)
			draw_arc(bp, 2.0 + fmod(t * 4.0 + i, 4.0), 0, TAU, 10, Color(0.8, 0.9, 1.0, 0.5), 1.0)
