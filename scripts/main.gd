extends Node2D
## SON FENER — game manager.
## You are the last lighthouse on a stormy coast. Ships drift blind in the dark;
## any ship caught in your beam turns toward the light (and the harbour below it).
## Rocks are only visible where your light falls.

const ShipScript := preload("res://scripts/ship.gd")
const RockScript := preload("res://scripts/rock.gd")
const GlowScript := preload("res://scripts/glow.gd")
const OverlayScript := preload("res://scripts/overlay.gd")
const HudScript := preload("res://scripts/hud.gd")

const W := 1280.0
const H := 720.0
const LAMP_POS := Vector2(640, 600)
const HARBOR_POS := Vector2(640, 668)
const HARBOR_R := 92.0
const COAST_Y := 694.0
const BEAM_HALF := 0.17
const BEAM_LEN := 980.0
const FOG_LEN := 540.0
const ROT_SPEED := 2.6
const FLASH_COOLDOWN := 7.0
const START_LIVES := 3
const MAX_LIVES := 5
const MAX_COMBO := 5

enum State { TITLE, PLAYING, BREAK, OVER }

var state: int = State.TITLE

# nodes
var cam: Camera2D
var sea: ColorRect
var sea_mat: ShaderMaterial
var rocks_node: Node2D
var ships_node: Node2D
var dark: ColorRect
var dark_mat: ShaderMaterial
var glow: Node2D
var overlay: Node2D
var hud: Control
var sfx := {}
var amb: AudioStreamPlayer

# beam & light
var beam_angle := -PI / 2
var beam_len := BEAM_LEN
var mouse_aim := true
var flash := 0.0
var flash_cd := 0.0
var flash_ring := 0.0
var lightning := 0.0
var lightning_timer := 9.0

# game
var wave := 0
var to_spawn := 0
var wave_total := 0
var spawn_timer := 0.0
var spawn_interval := 5.0
var lives := START_LIVES
var score := 0
var best := 0
var saved_total := 0
var lost_total := 0
var lost_this_wave := 0
var combo := 0
var wind := Vector2.ZERO
var storm := false
var fog := false
var break_timer := 0.0
var over_timer := 0.0
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var floaters: Array = []
var shake := 0.0
var time := 0.0
var muted := false

# climate layer
const START_YEAR := 2026
const YEARS := [2026, 2030, 2035, 2040, 2045, 2050]
const MAX_SEA := 100.0
const FACTS := [
	["1989'da Exxon Valdez tankeri yaklaşık 41 milyon litre petrol döktü.", "25 yıl sonra bile bölgede petrol kalıntısı vardı.", "Kaynak: NOAA"],
	["1880'den bu yana küresel deniz seviyesi 21–24 cm yükseldi.", "Bu artışın üçte biri son 25 yılda gerçekleşti.", "Kaynak: NOAA"],
	["Akdeniz bölgesi dünya ortalamasından %20 daha hızlı ısınıyor.", "Sanayi öncesine göre yaklaşık 1,5 °C ısındı.", "Kaynak: MedECC"],
	["Isınan dünyada en şiddetli fırtınaların oranı artıyor.", "4. ve 5. kategori fırtınaların payının yükselmesi bekleniyor.", "Kaynak: IPCC AR6"],
	["Küresel ısınmanın yarattığı fazla ısının ~%90'ını okyanuslar emdi.", "2024, okyanusun kayıtlardaki en sıcak yılıydı.", "Kaynak: NASA"],
	["Okyanus, salınan CO₂'nin yaklaşık %30'unu emiyor.", "Bu yüzden deniz suyu giderek asitleşiyor.", "Kaynak: NOAA"],
	["Türkiye 2025'te elektriğinin %22'sini rüzgâr ve güneşten üretti.", "Bu fenerin flaşı da rüzgâr türbininden geliyor.", "Kaynak: Ember"],
]
var sea_health := MAX_SEA
var spills: Array = []          # {pos, r, max_r, t}
var spills_prevented := 0
var spills_caused := 0
var spill_this_wave := false
var turbine_angle := 0.0
var fact: Array = []
var sea_died := false

# exposed for test/screenshot automation
var autoplay := false


func _ready() -> void:
	randomize()
	_load_best()
	_build_scene()
	_build_audio()
	_new_rocks(9)
	for a in OS.get_cmdline_user_args():
		if a == "--autoplay":
			autoplay = true
		elif a.begins_with("--shots="):
			shot_dir = a.trim_prefix("--shots=")
		elif a == "--dumb":
			dumb = true
		elif a.begins_with("--lives="):
			demo_lives = int(a.trim_prefix("--lives="))
		elif a.begins_with("--wave="):
			start_wave = int(a.trim_prefix("--wave="))
	if autoplay:
		start_game()
		if demo_lives > 0:
			lives = demo_lives
		if start_wave > 1:
			wave = start_wave - 1
			next_wave()


# --- test / screenshot support (only active with command-line user args) ---
var shot_dir := ""
var start_wave := 1
var demo_lives := 0
var dumb := false
var ap_target = null
var shot_next := 2.0


func _take_shots() -> void:
	if shot_dir == "" or time < shot_next:
		return
	shot_next += 3.0
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/shot_%03d.png" % [shot_dir, int(time)])


func _build_scene() -> void:
	cam = Camera2D.new()
	cam.position = Vector2(W, H) / 2
	add_child(cam)

	sea = ColorRect.new()
	sea.size = Vector2(W, H)
	sea_mat = ShaderMaterial.new()
	sea_mat.shader = load("res://shaders/sea.gdshader")
	sea.material = sea_mat
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sea)

	rocks_node = Node2D.new()
	add_child(rocks_node)
	ships_node = Node2D.new()
	add_child(ships_node)

	dark = ColorRect.new()
	dark.size = Vector2(W, H)
	dark_mat = ShaderMaterial.new()
	dark_mat.shader = load("res://shaders/darkness.gdshader")
	dark.material = dark_mat
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)

	glow = Node2D.new()
	glow.set_script(GlowScript)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add_mat
	add_child(glow)
	glow.game = self

	overlay = Node2D.new()
	overlay.set_script(OverlayScript)
	add_child(overlay)
	overlay.game = self

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_script(HudScript)
	hud.size = Vector2(W, H)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.game = self


func _build_audio() -> void:
	for n in ["saved", "crash", "flash", "thunder", "horn", "wave", "gameover", "click"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % n)
		p.max_polyphony = 4
		add_child(p)
		sfx[n] = p
	sfx["horn"].volume_db = -10.0
	sfx["thunder"].volume_db = -2.0
	amb = AudioStreamPlayer.new()
	var s: AudioStreamWAV = load("res://audio/ambient.wav")
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / 2
	amb.stream = s
	amb.volume_db = -6.0
	add_child(amb)
	amb.play()


func play(n: String, pitch_jitter := 0.06) -> void:
	if muted or not sfx.has(n):
		return
	var p: AudioStreamPlayer = sfx[n]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_aim = true
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_on_confirm()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			try_flash()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if state == State.PLAYING or state == State.BREAK:
					try_flash()
				else:
					_on_confirm()
			KEY_ENTER, KEY_KP_ENTER:
				_on_confirm()
			KEY_F, KEY_F11:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_M:
				muted = not muted
				amb.stream_paused = muted
			KEY_ESCAPE:
				if state == State.PLAYING or state == State.BREAK:
					_game_over()


func _on_confirm() -> void:
	if state == State.BREAK and break_timer > 0.6 and banner_t <= 1.6:
		break_timer = 0.6
		return
	if state == State.TITLE or (state == State.OVER and over_timer <= 0.0):
		play("click")
		start_game()


func try_flash() -> void:
	if flash_cd > 0.0 or not (state == State.PLAYING or state == State.BREAK):
		return
	flash = 1.0
	flash_ring = 0.01
	flash_cd = FLASH_COOLDOWN
	play("flash")


# ---------------------------------------------------------------- flow
func start_game() -> void:
	for s in ships_node.get_children():
		s.queue_free()
	floaters.clear()
	wave = 0
	lives = START_LIVES
	score = 0
	saved_total = 0
	lost_total = 0
	combo = 0
	flash_cd = 0.0
	sea_health = MAX_SEA
	spills.clear()
	spills_prevented = 0
	spills_caused = 0
	sea_died = false
	next_wave()


func next_wave() -> void:
	wave += 1
	lost_this_wave = 0
	spill_this_wave = false
	fact = []
	wave_total = 3 + 2 * wave
	to_spawn = wave_total
	spawn_interval = max(1.8, 5.5 - 0.45 * wave)
	spawn_timer = 1.2
	fog = wave == 3 or (wave >= 5 and wave % 2 == 1)
	storm = wave >= 4
	var dir := 0.0 if randf() < 0.5 else PI
	wind = Vector2.from_angle(dir + randf_range(-0.35, 0.35)) * min(4.0 + 2.5 * wave, 22.0)
	_new_rocks(min(3 + 2 * wave, 17))
	banner = str(year())
	var subs := {
		1: "Gemileri ışığınla limana çek",
		2: "Petrol tankerleri denizde — çarpan tanker denizi kirletir",
		3: "Isınan deniz sis getirdi — ışığın kısa",
		4: "Fırtınalar sertleşiyor — yük gemileri ağır döner",
	}
	banner_sub = subs.get(wave, "İklim değişiyor, fırtına büyüyor%s" % (" — sis var" if fog else ""))
	banner_t = 3.0
	state = State.PLAYING
	play("wave", 0.0)


func year() -> int:
	if wave <= YEARS.size():
		return YEARS[max(wave - 1, 0)]
	return YEARS[-1] + 5 * (wave - YEARS.size())


func _wave_complete() -> void:
	var bonus := 200 * wave
	score += bonus
	if not spill_this_wave:
		sea_health = min(sea_health + 10.0, MAX_SEA)
	if lost_this_wave == 0:
		if lives < MAX_LIVES:
			lives += 1
		banner = "KUSURSUZ GECE!"
		banner_sub = "+%d bonus  ·  +1 can" % bonus
	else:
		banner = "%d ATLATILDI" % year()
		banner_sub = "+%d bonus" % bonus
	if not spill_this_wave:
		banner_sub += "  ·  deniz toparlanıyor"
	banner_t = 2.6
	fact = FACTS[(wave - 1) % FACTS.size()]
	break_timer = 7.5
	state = State.BREAK


func _game_over() -> void:
	state = State.OVER
	over_timer = 1.2
	if score > best:
		best = score
		_save_best()
	play("gameover", 0.0)


func _new_rocks(count: int) -> void:
	for r in rocks_node.get_children():
		r.queue_free()
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < count and tries < 2000:
		tries += 1
		var p := Vector2(randf_range(90, W - 90), randf_range(120, 560))
		if p.distance_to(LAMP_POS) < 200:
			continue
		var ok := true
		for q in placed:
			if p.distance_to(q) < 85:
				ok = false
				break
		if not ok:
			continue
		placed.append(p)
		var r := Node2D.new()
		r.set_script(RockScript)
		rocks_node.add_child(r)
		r.setup(p, randf_range(15, 30))


func _spawn_ship() -> void:
	var kinds := [ShipScript.Kind.FISHER]
	if wave >= 2:
		kinds += [ShipScript.Kind.SPEED, ShipScript.Kind.TANKER]
	if wave >= 4:
		kinds += [ShipScript.Kind.CARGO, ShipScript.Kind.FISHER]
	var k: int = kinds.pick_random()
	var pos: Vector2
	match randi() % 3:
		0: pos = Vector2(randf_range(120, W - 120), -30)
		1: pos = Vector2(-30, randf_range(60, 360))
		_: pos = Vector2(W + 30, randf_range(60, 360))
	var aim := Vector2(randf_range(260, W - 260), randf_range(220, 440))
	var s := Node2D.new()
	s.set_script(ShipScript)
	ships_node.add_child(s)
	s.setup(k, pos, (aim - pos).angle(), 1.0 + 0.035 * wave)
	to_spawn -= 1
	play("horn", 0.15)


# ---------------------------------------------------------------- loop
func _process(delta: float) -> void:
	time += delta
	_update_beam(delta)
	_update_weather(delta)

	match state:
		State.TITLE:
			pass
		State.PLAYING:
			if to_spawn > 0:
				spawn_timer -= delta
				if spawn_timer <= 0.0:
					_spawn_ship()
					spawn_timer = spawn_interval * randf_range(0.75, 1.2)
			elif _active_ships() == 0:
				_wave_complete()
		State.BREAK:
			break_timer -= delta
			if break_timer <= 0.0:
				next_wave()
		State.OVER:
			over_timer -= delta

	_update_ships(delta)
	_update_rock_memory()

	banner_t = max(banner_t - delta, 0.0)
	for f in floaters:
		f.t += delta
		f.pos.y -= 28.0 * delta
	floaters = floaters.filter(func(f): return f.t < 1.6)

	shake = max(shake - delta * 30.0, 0.0)
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake

	_push_shader()
	_take_shots()
	hud.queue_redraw()
	overlay.queue_redraw()
	glow.queue_redraw()


func _update_beam(delta: float) -> void:
	var desired := beam_angle
	if state == State.TITLE or state == State.OVER:
		desired = -PI / 2 + sin(time * 0.45) * 1.15
	elif autoplay:
		desired = _autoplay_angle()
	elif mouse_aim:
		desired = (get_global_mouse_position() - LAMP_POS).angle()
	var key_dir := int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) \
		- int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	if key_dir != 0 and state != State.TITLE:
		mouse_aim = false
		desired = beam_angle + key_dir * 1.0
	if desired > 0.0:
		desired = -PI + 0.08 if desired > PI / 2 else -0.08
	desired = clamp(desired, -PI + 0.08, -0.08)
	beam_angle = rotate_toward(beam_angle, desired, ROT_SPEED * delta)

	var target_len := FOG_LEN if fog and state != State.TITLE else BEAM_LEN
	beam_len = move_toward(beam_len, target_len, 300.0 * delta)
	flash = max(flash - delta * 1.4, 0.0)
	flash_cd = max(flash_cd - delta * wind_power(), 0.0)
	turbine_angle += delta * (0.6 + wind.length() * 0.22)
	for sp in spills:
		sp.t += delta
		if sp.r < sp.max_r:
			sp.r = min(sp.r + delta * 26.0, sp.max_r)
	if flash_ring > 0.0:
		flash_ring += delta * 1.6
		if flash_ring > 1.0:
			flash_ring = 0.0


func _update_weather(delta: float) -> void:
	lightning = max(lightning - delta * 3.0, 0.0)
	if storm and state != State.TITLE:
		lightning_timer -= delta
		if lightning_timer <= 0.0:
			lightning = 1.0
			lightning_timer = randf_range(6.0, 13.0)
			get_tree().create_timer(randf_range(0.3, 0.9)).timeout.connect(func(): play("thunder", 0.1))
	sea_mat.set_shader_parameter("storm", 1.0 if storm else 0.0)


func wind_power() -> float:
	## Flash is charged by the wind turbine: stronger wind, faster charge.
	return 0.55 + clampf(wind.length() / 22.0, 0.0, 1.0) * 0.8


func is_in_beam(p: Vector2, margin := 0.0) -> bool:
	var dv := p - LAMP_POS
	var dist := dv.length()
	if dist > beam_len * 0.92 + margin:
		return false
	var diff := absf(wrapf(dv.angle() - beam_angle, -PI, PI))
	return diff < BEAM_HALF * 0.85 + atan2(margin, max(dist, 1.0))


func _active_ships() -> int:
	var n := 0
	for s in ships_node.get_children():
		if s.state == ShipScript.St.SAILING:
			n += 1
	return n


func _update_ships(delta: float) -> void:
	var rocks := rocks_node.get_children()
	for s in ships_node.get_children():
		if s.is_queued_for_deletion():
			continue
		if s.state != ShipScript.St.SAILING:
			s.update_ship(delta, LAMP_POS)
			if s.fade <= 0.0:
				s.queue_free()
			continue
		s.lit = is_in_beam(s.position, s.radius)
		s.drift = wind
		s.slow = 1.0
		for sp in spills:
			if s.position.distance_to(sp.pos) < sp.r:
				s.slow = 0.55
				break
		s.update_ship(delta, LAMP_POS, rocks)
		var p: Vector2 = s.position
		if p.distance_to(HARBOR_POS) < HARBOR_R:
			_ship_saved(s)
			continue
		if not s.entered:
			if Rect2(10, 10, W - 20, H - 20).has_point(p):
				s.entered = true
		elif not Rect2(-45, -45, W + 90, H + 90).has_point(p):
			_ship_lost(s, "KAYBOLDU")
			continue
		if p.y > COAST_Y - s.radius * 0.5:
			_ship_lost(s, "KARAYA OTURDU")
			continue
		var hit := false
		for r in rocks:
			if p.distance_to(r.position) < r.radius + s.radius * 0.8:
				r.memory = 6.0
				hit = true
				break
		if hit:
			_ship_lost(s, "KAZA!")
			continue
		s.danger = _predict_danger(s, rocks)


func _predict_danger(s, rocks: Array) -> bool:
	var v: Vector2 = s.velocity()
	for i in range(1, 8):
		var p: Vector2 = s.position + v * (i * 0.3)
		if p.y > COAST_Y and p.distance_to(HARBOR_POS) > HARBOR_R:
			return true
		for r in rocks:
			if r.memory > 0.0 and p.distance_to(r.position) < r.radius + s.radius:
				return true
	return false


func _update_rock_memory() -> void:
	var lanterns: Array[Vector2] = []
	for s in ships_node.get_children():
		if s.state == ShipScript.St.SAILING:
			lanterns.append(s.position)
	for r in rocks_node.get_children():
		var seen: bool = flash > 0.3 or lightning > 0.4 or is_in_beam(r.position, r.radius)
		if not seen:
			for lp in lanterns:
				if lp.distance_to(r.position) < 40.0 + r.radius:
					seen = true
					break
		if seen:
			r.memory = 4.0


func _ship_saved(s) -> void:
	if state == State.OVER:
		s.state = ShipScript.St.SAVED
		s.sink_target = HARBOR_POS
		return
	combo = min(combo + 1, MAX_COMBO)
	var gained: int = s.pts * combo
	score += gained
	saved_total += 1
	s.state = ShipScript.St.SAVED
	if s.kind == ShipScript.Kind.TANKER:
		spills_prevented += 1
	if autoplay:
		print("SAVED t=%.1f wave=%d" % [time, wave])
	s.sink_target = HARBOR_POS + Vector2(randf_range(-40, 40), 20)
	var txt := "+%d" % gained
	if combo > 1:
		txt += "  x%d" % combo
	if s.kind == ShipScript.Kind.TANKER:
		_floater(s.position + Vector2(0, -48), "sızıntı önlendi", Color(0.5, 1.0, 0.7))
	_floater(s.position + Vector2(0, -24), txt, Color(1.0, 0.86, 0.45))
	play("saved")


func _ship_lost(s, reason: String) -> void:
	if state == State.OVER:
		s.state = ShipScript.St.SINKING
		return
	lives -= 1
	combo = 0
	lost_total += 1
	lost_this_wave += 1
	shake = 14.0
	s.state = ShipScript.St.SINKING
	if s.kind == ShipScript.Kind.TANKER and reason != "KAYBOLDU":
		spills.append({"pos": s.position, "r": 8.0, "max_r": randf_range(85.0, 110.0), "t": 0.0})
		spills_caused += 1
		spill_this_wave = true
		sea_health -= 30.0
		reason = "PETROL SIZINTISI!"
	elif reason != "KAYBOLDU":
		sea_health -= 5.0
	_floater(s.position + Vector2(0, -24), reason, Color(1.0, 0.35, 0.3))
	if autoplay:
		print("LOST t=%.1f wave=%d kind=%d reason=%s pos=%s lit=%s" % [time, wave, s.kind, reason, s.position, s.lit])
	play("crash")
	if sea_health <= 0.0 and state == State.PLAYING:
		sea_health = 0.0
		sea_died = true
		_game_over()
	elif lives <= 0 and state == State.PLAYING:
		_game_over()


func _floater(p: Vector2, text: String, c: Color) -> void:
	floaters.append({"pos": p, "text": text, "color": c, "t": 0.0})


func _push_shader() -> void:
	var lights := PackedVector2Array()
	for s in ships_node.get_children():
		if s.state == ShipScript.St.SAILING and lights.size() < 32:
			lights.append(s.position)
	while lights.size() < 32:
		lights.append(Vector2(-999, -999))
	dark_mat.set_shader_parameter("lamp_pos", LAMP_POS)
	dark_mat.set_shader_parameter("beam_angle", beam_angle)
	dark_mat.set_shader_parameter("beam_half", BEAM_HALF)
	dark_mat.set_shader_parameter("beam_len", beam_len)
	dark_mat.set_shader_parameter("flash", flash)
	dark_mat.set_shader_parameter("lightning", lightning)
	dark_mat.set_shader_parameter("fog", 1.0 if fog and state != State.TITLE else 0.0)
	dark_mat.set_shader_parameter("ship_count", 32)
	dark_mat.set_shader_parameter("ship_lights", lights)


# ---------------------------------------------------------------- autoplay (for testing / demo)
func _autoplay_angle() -> float:
	if dumb:
		return -PI / 2 + sin(time * 0.25) * 1.3
	# Sticky targeting: guide one ship until it is on final approach, then pick the next.
	var t = ap_target
	if t != null and (not is_instance_valid(t) or t.state != ShipScript.St.SAILING
			or (t.position.distance_to(HARBOR_POS) < 230.0 and absf(wrapf(t.heading - (LAMP_POS - t.position).angle(), -PI, PI)) < 0.25)):
		t = null
	if t == null:
		var best_sc := INF
		for s in ships_node.get_children():
			if s.state != ShipScript.St.SAILING:
				continue
			if s.position.distance_to(HARBOR_POS) < 230.0:
				continue
			var p: Vector2 = s.position
			var edge: float = min(min(p.x, W - p.x), p.y) if s.entered else 0.0
			var sc: float = edge + p.distance_to(LAMP_POS) * 0.3 - (250.0 if s.danger else 0.0) \
				- (180.0 if s.kind == ShipScript.Kind.TANKER else 0.0)
			if sc < best_sc:
				best_sc = sc
				t = s
		ap_target = t
	if t == null:
		return -PI / 2 + sin(time * 0.6) * 1.0
	if flash_cd <= 0.0 and t.danger:
		try_flash()
	return (t.position + t.velocity() * 0.25 - LAMP_POS).angle()


# ---------------------------------------------------------------- save
func _load_best() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://son_fener.cfg") == OK:
		best = int(cf.get_value("score", "best", 0))


func _save_best() -> void:
	var cf := ConfigFile.new()
	cf.set_value("score", "best", best)
	cf.save("user://son_fener.cfg")
