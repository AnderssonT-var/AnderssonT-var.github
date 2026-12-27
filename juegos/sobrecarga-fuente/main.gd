extends Node2D
## Sobrecarga — un juego de Tovel. Desarrollado por A.T.
## Un robot de mantenimiento resiste diez oleadas de fallas dentro de una placa.
## Todo se dibuja con formas: no hay imágenes ni sonidos externos.

enum { MENU, PLAY, PICK, OVER, WIN }

const WORLD := Rect2(0, 0, 1400, 1400)
const WAVES := 10
const SAVE := "user://sobrecarga.save"

const C_BOARD := Color("0E3B2C")
const C_TRACE := Color("17543F")
const C_PAD := Color("C9A227")
const C_EDGE := Color("072019")
const C_ORANGE := Color("F2542D")
const C_AMBER := Color("FFB627")
const C_INK := Color("101014")
const C_PAPER := Color("F5F5F7")

## Fallas: radio, vida, velocidad, daño, color y fichas que sueltan.
const KINDS := [
	{"n": "Ruido", "r": 11.0, "hp": 16.0, "sp": 92.0, "dmg": 6.0, "col": Color("9B7BFF"), "val": 1},
	{"n": "Corto", "r": 15.0, "hp": 34.0, "sp": 70.0, "dmg": 10.0, "col": Color("FF5A5A"), "val": 2},
	{"n": "Pico", "r": 23.0, "hp": 120.0, "sp": 46.0, "dmg": 16.0, "col": Color("FFD23F"), "val": 5},
	{"n": "Sobrecarga", "r": 46.0, "hp": 1500.0, "sp": 58.0, "dmg": 24.0, "col": Color("FF8A3D"), "val": 40},
]

## Mejoras: cada una es un componente real y dice qué hace en un circuito de verdad.
const UPS := [
	{"id": "res", "n": "Resistencia", "d": "+25 de vida máxima", "f": "Limita la corriente para que nada se queme."},
	{"id": "cap", "n": "Condensador", "d": "Dispara 18 % más rápido", "f": "Guarda carga y la suelta de golpe."},
	{"id": "bob", "n": "Bobina", "d": "Te mueves 12 % más rápido", "f": "Se opone a los cambios bruscos de corriente."},
	{"id": "dio", "n": "Diodo", "d": "Los disparos atraviesan una falla más", "f": "Deja pasar la corriente en un solo sentido."},
	{"id": "tra", "n": "Transistor", "d": "+30 % de daño", "f": "Con una señal pequeña controla una corriente grande."},
	{"id": "led", "n": "LED", "d": "+25 % de alcance", "f": "Convierte la corriente en luz."},
	{"id": "fus", "n": "Fusible", "d": "Absorbe un golpe en cada oleada", "f": "Se funde a propósito para proteger el circuito."},
	{"id": "ima", "n": "Imán", "d": "Recoges fichas desde más lejos", "f": "Un cable con corriente crea un campo magnético."},
	{"id": "bat", "n": "Batería", "d": "Cura 40 y recuperas vida poco a poco", "f": "Convierte energía química en eléctrica."},
	{"id": "rel", "n": "Relé", "d": "+1 disparo a la vez", "f": "Un interruptor que se acciona con electricidad."},
]

var state := MENU
var wave := 0
var wave_t := 0.0
var spawn_t := 0.0
var chips := 0
var best := 0
var kills := 0

var p_pos := Vector2(700, 700)
var p_hp := 100.0
var p_max := 100.0
var p_speed := 205.0
var p_dmg := 10.0
var p_rate := 2.2
var p_range := 300.0
var p_pierce := 0
var p_shots := 1
var p_magnet := 85.0
var p_regen := 0.0
var p_fuses := 0
var p_shield := 0
var p_inv := 0.0
var p_face := Vector2.RIGHT
var shot_t := 0.0
var shake := 0.0
var clock := 0.0
var taken: Dictionary = {}

var enemies: Array = []
var bullets: Array = []
var drops: Array = []
var sparks: Array = []
var warns: Array = []

var joy_id := -1
var joy_o := Vector2.ZERO
var joy_v := Vector2.ZERO

var cam: Camera2D
var hud: Control
var bar: ProgressBar
var lbl_wave: Label
var lbl_chips: Label
var btn_pause: Button
var center: CenterContainer
var box: VBoxContainer
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	cam = Camera2D.new()
	cam.limit_left = int(WORLD.position.x) - 60
	cam.limit_top = int(WORLD.position.y) - 60
	cam.limit_right = int(WORLD.end.x) + 60
	cam.limit_bottom = int(WORLD.end.y) + 60
	add_child(cam)
	get_viewport().size_changed.connect(_fit)
	_fit()
	cam.position = p_pos
	_load_best()
	_build_ui()
	_menu()


## En vertical se ve más lejos (pantalla angosta); en horizontal, más cerca.
func _fit() -> void:
	var s := get_viewport_rect().size
	var z := clampf(minf(s.x, s.y) / 512.0, 0.78, 1.15)
	cam.zoom = Vector2(z, z)


# ───────────────────────── interfaz ─────────────────────────

func _flat(col: Color, radius := 16, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)

	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.position = Vector2(14, 40)
	bar.size = Vector2(150, 14)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.45), 8, 0))
	bar.add_theme_stylebox_override("fill", _flat(C_ORANGE, 8, 0))
	hud.add_child(bar)

	lbl_chips = _label("", 17)
	lbl_chips.position = Vector2(14, 58)
	hud.add_child(lbl_chips)

	lbl_wave = _label("", 17)
	lbl_wave.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_wave.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl_wave.position.y = 10
	hud.add_child(lbl_wave)

	btn_pause = Button.new()
	btn_pause.text = "Pausa"
	btn_pause.focus_mode = Control.FOCUS_NONE
	btn_pause.add_theme_font_size_override("font_size", 15)
	btn_pause.add_theme_color_override("font_color", Color.WHITE)
	btn_pause.add_theme_stylebox_override("normal", _flat(Color(0, 0, 0, 0.45), 14, 9))
	btn_pause.add_theme_stylebox_override("hover", _flat(Color(0, 0, 0, 0.6), 14, 9))
	btn_pause.add_theme_stylebox_override("pressed", _flat(Color(0, 0, 0, 0.75), 14, 9))
	btn_pause.anchor_left = 1.0
	btn_pause.anchor_right = 1.0
	btn_pause.offset_left = -84.0
	btn_pause.offset_right = -12.0
	btn_pause.offset_top = 38.0
	btn_pause.offset_bottom = 72.0
	btn_pause.pressed.connect(_toggle_pause)
	hud.add_child(btn_pause)

	center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _flat(Color(0.063, 0.063, 0.078, 0.96), 22, 20))
	panel.custom_minimum_size = Vector2(352, 0)
	center.add_child(panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)


func _label(text: String, size: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _text(text: String, size: int, col := Color.WHITE) -> Label:
	var l := _label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(312, 0)
	return l


func _button(text: String, primary: bool, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(312, 50)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 18)
	var base := C_PAPER if primary else Color(1, 1, 1, 0.1)
	var ink := C_INK if primary else Color.WHITE
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink)
	b.add_theme_color_override("font_pressed_color", C_INK)
	b.add_theme_stylebox_override("normal", _flat(base, 18, 14))
	b.add_theme_stylebox_override("hover", _flat(base.lightened(0.12), 18, 14))
	b.add_theme_stylebox_override("pressed", _flat(C_AMBER, 18, 14))
	b.pressed.connect(action)
	return b


func _panel(title: String, body: String, buttons: Array) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	box.add_child(_text(title, 28))
	if body != "":
		box.add_child(_text(body, 17, Color(1, 1, 1, 0.78)))
	for b in buttons:
		box.add_child(b)
	center.visible = true


func _menu() -> void:
	state = MENU
	get_tree().paused = false
	_set_hud(false)
	var body := "Eres un robot de mantenimiento dentro de una placa. Resiste diez oleadas de fallas y mejora con componentes reales.\n\nMuévete arrastrando el dedo o con las flechas. Dispara solo."
	if best > 0:
		body += "\n\nTu mejor marca: %d fichas." % best
	_panel("Sobrecarga", body, [_button("Jugar", true, _start)])
	box.add_child(_text("Un juego de Tovel · Desarrollado por A.T.", 13, Color(1, 1, 1, 0.5)))


func _set_hud(on: bool) -> void:
	bar.visible = on
	lbl_chips.visible = on
	lbl_wave.visible = on
	btn_pause.visible = on


func _toggle_pause() -> void:
	if state != PLAY:
		return
	var tree := get_tree()
	if tree.paused:
		tree.paused = false
		center.visible = false
	else:
		tree.paused = true
		joy_id = -1
		joy_v = Vector2.ZERO
		_panel("Pausa", "Oleada %d de %d · %d fichas" % [wave, WAVES, chips], [
			_button("Seguir", true, _toggle_pause),
			_button("Salir al inicio", false, _menu),
		])


# ───────────────────────── partida ─────────────────────────

func _start() -> void:
	p_pos = WORLD.get_center()
	p_max = 100.0
	p_hp = 100.0
	p_speed = 205.0
	p_dmg = 10.0
	p_rate = 2.2
	p_range = 300.0
	p_pierce = 0
	p_shots = 1
	p_magnet = 85.0
	p_regen = 0.0
	p_fuses = 0
	chips = 0
	kills = 0
	wave = 0
	taken.clear()
	enemies.clear()
	bullets.clear()
	drops.clear()
	sparks.clear()
	warns.clear()
	_next_wave()


func _next_wave() -> void:
	wave += 1
	wave_t = 18.0 + wave * 3.0
	spawn_t = 0.6
	p_shield = p_fuses
	p_inv = 1.0
	joy_id = -1
	joy_v = Vector2.ZERO
	state = PLAY
	get_tree().paused = false
	center.visible = false
	_set_hud(true)
	if wave == WAVES:
		warns.append({"pos": _spawn_point(), "t": 1.2, "k": 3})


func _end_wave() -> void:
	for d in drops:
		chips += int(d["v"])
	drops.clear()
	enemies.clear()
	bullets.clear()
	warns.clear()
	if wave >= WAVES:
		_finish(true)
		return
	state = PICK
	_set_hud(false)
	var pool := UPS.duplicate()
	pool.shuffle()
	var options: Array = []
	for i in 3:
		var u: Dictionary = pool[i]
		options.append(_button("%s · %s\n%s" % [u["n"], u["d"], u["f"]], i == 0, _pick.bind(u["id"])))
	for b in options:
		var btn: Button = b
		btn.custom_minimum_size.y = 86
		btn.add_theme_font_size_override("font_size", 16)
	_panel("Oleada %d superada" % wave, "Elige un componente. Llevas %d fichas." % chips, options)


func _pick(id: String) -> void:
	taken[id] = int(taken.get(id, 0)) + 1
	match id:
		"res":
			p_max += 25.0
			p_hp += 25.0
		"cap":
			p_rate *= 1.18
		"bob":
			p_speed *= 1.12
		"dio":
			p_pierce += 1
		"tra":
			p_dmg *= 1.3
		"led":
			p_range *= 1.25
		"fus":
			p_fuses += 1
		"ima":
			p_magnet *= 1.6
		"bat":
			p_hp = minf(p_max, p_hp + 40.0)
			p_regen += 1.2
		"rel":
			p_shots += 1
	_next_wave()


func _finish(won: bool) -> void:
	state = WIN if won else OVER
	_set_hud(false)
	var record := chips > best
	if record:
		best = chips
		_save_best()
	var title := "¡Placa a salvo!" if won else "Sobrecarga"
	var body := ("Resististe las %d oleadas." % WAVES) if won else ("Caíste en la oleada %d de %d." % [wave, WAVES])
	body += "\n\n%d fichas · %d fallas eliminadas" % [chips, kills]
	body += "\n" + ("¡Nueva mejor marca!" if record else "Mejor marca: %d fichas" % best)
	_panel(title, body, [
		_button("Jugar otra vez", true, _start),
		_button("Volver al inicio", false, _menu),
	])


func _load_best() -> void:
	if FileAccess.file_exists(SAVE):
		var f := FileAccess.open(SAVE, FileAccess.READ)
		if f:
			best = int(f.get_32())


func _save_best() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_32(best)


# ───────────────────────── entrada ─────────────────────────

func _unhandled_input(e: InputEvent) -> void:
	if state != PLAY or get_tree().paused:
		return
	if e is InputEventScreenTouch:
		if e.pressed and joy_id == -1:
			joy_id = e.index
			joy_o = e.position
			joy_v = Vector2.ZERO
		elif not e.pressed and e.index == joy_id:
			joy_id = -1
			joy_v = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == joy_id:
		joy_v = ((e.position - joy_o) / 56.0).limit_length(1.0)
	elif e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_ESCAPE or e.physical_keycode == KEY_P):
		_toggle_pause()


func _keys() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v.normalized()


# ───────────────────────── simulación ─────────────────────────

func _spawn_point() -> Vector2:
	for i in 12:
		var a := rng.randf() * TAU
		var q := p_pos + Vector2.from_angle(a) * rng.randf_range(300.0, 430.0)
		if WORLD.grow(-30.0).has_point(q):
			return q
	return WORLD.get_center()


func _spawn_kind() -> int:
	var r := rng.randf()
	if wave >= 5 and r < 0.1 + 0.02 * wave:
		return 2
	if wave >= 3 and r < 0.45:
		return 1
	return 0


func _add_enemy(k: int, at: Vector2) -> void:
	var d: Dictionary = KINDS[k]
	var grow := 1.0 + 0.2 * (wave - 1)
	var hp: float = float(d["hp"]) * (grow if k < 3 else 1.0)
	enemies.append({
		"k": k, "pos": at, "hp": hp, "max": hp,
		"sp": float(d["sp"]) * (1.0 + 0.025 * (wave - 1)) * rng.randf_range(0.9, 1.1),
		"r": float(d["r"]), "hit": 0.0, "cd": 0.0, "ph": rng.randf() * TAU,
	})


func _burst(at: Vector2, col: Color, n: int) -> void:
	if sparks.size() > 160:
		return
	for i in n:
		var v := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40.0, 170.0)
		sparks.append({"pos": at, "v": v, "t": rng.randf_range(0.25, 0.5), "col": col})


func _hurt(dmg: float) -> void:
	if p_inv > 0.0:
		return
	p_inv = 0.6
	shake = 0.25
	if p_shield > 0:
		p_shield -= 1
		_burst(p_pos, C_AMBER, 14)
		return
	p_hp -= dmg
	_burst(p_pos, C_ORANGE, 8)
	if p_hp <= 0.0:
		p_hp = 0.0
		_finish(false)


func _process(dt: float) -> void:
	clock += dt
	if state != PLAY or get_tree().paused:
		hud.queue_redraw()
		queue_redraw()
		return
	dt = minf(dt, 0.05)

	# jugador
	var mv := joy_v if joy_id != -1 else _keys()
	if mv.length() > 0.05:
		p_face = mv.normalized()
		p_pos += mv * p_speed * dt
		p_pos.x = clampf(p_pos.x, WORLD.position.x + 18.0, WORLD.end.x - 18.0)
		p_pos.y = clampf(p_pos.y, WORLD.position.y + 18.0, WORLD.end.y - 18.0)
	p_inv = maxf(0.0, p_inv - dt)
	shake = maxf(0.0, shake - dt)
	if p_regen > 0.0:
		p_hp = minf(p_max, p_hp + p_regen * dt)

	# oleada
	wave_t -= dt
	if wave_t <= 0.0 and not (wave == WAVES and _boss_alive()):
		_end_wave()
		return
	spawn_t -= dt
	if spawn_t <= 0.0 and wave_t > 1.5 and enemies.size() < 110:
		spawn_t = maxf(0.3, 0.95 - 0.065 * wave)
		for i in 1 + int(wave / 3.0):
			warns.append({"pos": _spawn_point(), "t": 0.75, "k": _spawn_kind()})
	for i in range(warns.size() - 1, -1, -1):
		var w: Dictionary = warns[i]
		w["t"] = float(w["t"]) - dt
		if float(w["t"]) <= 0.0:
			_add_enemy(int(w["k"]), w["pos"])
			warns.remove_at(i)

	# fallas
	var near_i := -1
	var near_d := p_range
	for i in enemies.size():
		var e: Dictionary = enemies[i]
		var pos: Vector2 = e["pos"]
		var to := p_pos - pos
		var dist := to.length()
		var dir := to / maxf(dist, 0.001)
		var side := Vector2(-dir.y, dir.x) * sin(clock * 2.0 + float(e["ph"])) * 0.45
		pos += (dir + side) * float(e["sp"]) * dt
		e["pos"] = pos
		e["hit"] = maxf(0.0, float(e["hit"]) - dt)
		e["cd"] = maxf(0.0, float(e["cd"]) - dt)
		if dist < float(e["r"]) + 13.0 and float(e["cd"]) <= 0.0:
			e["cd"] = 0.5
			_hurt(float(KINDS[int(e["k"])]["dmg"]))
			if state != PLAY:
				return
		if dist < near_d:
			near_d = dist
			near_i = i

	# disparo automático a la falla más cercana
	shot_t -= dt
	if shot_t <= 0.0 and near_i != -1:
		shot_t = 1.0 / p_rate
		var target: Vector2 = enemies[near_i]["pos"]
		var aim := (target - p_pos).normalized()
		p_face = aim
		for s in p_shots:
			var off := (float(s) - float(p_shots - 1) / 2.0) * 0.16
			bullets.append({"pos": p_pos + aim * 14.0, "v": aim.rotated(off) * 520.0, "t": p_range / 520.0 + 0.15, "p": p_pierce, "seen": []})

	# disparos
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		var bp: Vector2 = b["pos"] + b["v"] * dt
		b["pos"] = bp
		b["t"] = float(b["t"]) - dt
		var dead := float(b["t"]) <= 0.0
		if not dead:
			for j in range(enemies.size() - 1, -1, -1):
				var e: Dictionary = enemies[j]
				if b["seen"].has(e):
					continue
				var ep: Vector2 = e["pos"]
				var rr := float(e["r"]) + 5.0
				if bp.distance_squared_to(ep) < rr * rr:
					e["hp"] = float(e["hp"]) - p_dmg
					e["hit"] = 0.1
					if float(e["hp"]) <= 0.0:
						_kill(j)
					else:
						b["seen"].append(e)
					if int(b["p"]) <= 0:
						dead = true
						break
					b["p"] = int(b["p"]) - 1
		if dead:
			bullets.remove_at(i)

	# fichas
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		var dp: Vector2 = d["pos"]
		var gap := dp.distance_to(p_pos)
		if gap < 20.0:
			chips += int(d["v"])
			drops.remove_at(i)
		elif gap < p_magnet:
			d["pos"] = dp.move_toward(p_pos, (260.0 + (p_magnet - gap) * 4.0) * dt)

	# chispas
	for i in range(sparks.size() - 1, -1, -1):
		var s: Dictionary = sparks[i]
		s["t"] = float(s["t"]) - dt
		s["pos"] = s["pos"] + s["v"] * dt
		s["v"] = s["v"] * 0.9
		if float(s["t"]) <= 0.0:
			sparks.remove_at(i)

	cam.position = p_pos
	cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 22.0
	bar.max_value = p_max
	bar.value = p_hp
	lbl_chips.text = "%d fichas" % chips
	lbl_wave.text = ("Oleada %d de %d · %d s" % [wave, WAVES, int(ceil(maxf(wave_t, 0.0)))]) if not (wave == WAVES and wave_t <= 0.0) else "Acaba con la Sobrecarga"
	hud.queue_redraw()
	queue_redraw()


func _boss_alive() -> bool:
	for e in enemies:
		if int(e["k"]) == 3:
			return true
	for w in warns:
		if int(w["k"]) == 3:
			return true
	return false


func _kill(index: int) -> void:
	var e: Dictionary = enemies[index]
	var k: Dictionary = KINDS[int(e["k"])]
	kills += 1
	_burst(e["pos"], k["col"], 6 if int(e["k"]) < 2 else 14)
	if drops.size() < 220:
		drops.append({"pos": e["pos"], "v": int(k["val"])})
	else:
		chips += int(k["val"])
	enemies.remove_at(index)


# ───────────────────────── dibujo ─────────────────────────

func _draw() -> void:
	var half := get_viewport_rect().size / (2.0 * cam.zoom.x) + Vector2(40, 40)
	var c := cam.get_screen_center_position()
	var view := Rect2(c - half, half * 2.0)

	draw_rect(WORLD.grow(400.0), C_EDGE)
	draw_rect(WORLD, C_BOARD)
	# pistas de la placa
	var x0 := maxf(WORLD.position.x, floorf(view.position.x / 100.0) * 100.0)
	var y0 := maxf(WORLD.position.y, floorf(view.position.y / 100.0) * 100.0)
	var x := x0
	while x <= minf(view.end.x, WORLD.end.x):
		draw_line(Vector2(x, maxf(view.position.y, WORLD.position.y)), Vector2(x, minf(view.end.y, WORLD.end.y)), C_TRACE, 3.0)
		x += 100.0
	var y := y0
	while y <= minf(view.end.y, WORLD.end.y):
		draw_line(Vector2(maxf(view.position.x, WORLD.position.x), y), Vector2(minf(view.end.x, WORLD.end.x), y), C_TRACE, 3.0)
		y += 100.0
	x = x0
	while x <= minf(view.end.x, WORLD.end.x):
		y = y0
		while y <= minf(view.end.y, WORLD.end.y):
			if int(x / 100.0 + y / 100.0) % 2 == 0:
				draw_circle(Vector2(x, y), 7.0, C_PAD)
				draw_circle(Vector2(x, y), 3.0, C_BOARD)
			y += 100.0
		x += 100.0
	draw_rect(WORLD, C_PAD, false, 4.0)

	if state == MENU:
		return

	for w in warns:
		var wp: Vector2 = w["pos"]
		var rr := 9.0 + 5.0 * sin(clock * 18.0)
		draw_arc(wp, rr if int(w["k"]) < 3 else rr * 3.0, 0.0, TAU, 20, Color(1, 0.35, 0.35, 0.8), 2.5)

	for d in drops:
		var dp: Vector2 = d["pos"]
		draw_rect(Rect2(dp - Vector2(5, 5), Vector2(10, 10)), C_INK)
		draw_rect(Rect2(dp - Vector2(7, 2), Vector2(14, 4)), C_PAD)
		draw_rect(Rect2(dp - Vector2(4, 4), Vector2(8, 8)), C_INK)

	for e in enemies:
		_draw_bug(e)

	for b in bullets:
		var bp: Vector2 = b["pos"]
		var bv: Vector2 = b["v"]
		draw_line(bp - bv.normalized() * 12.0, bp, Color(1, 0.71, 0.15, 0.55), 4.0)
		draw_circle(bp, 4.0, C_AMBER)

	for s in sparks:
		var col: Color = s["col"]
		col.a = clampf(float(s["t"]) * 3.0, 0.0, 1.0)
		draw_rect(Rect2(s["pos"] - Vector2(2, 2), Vector2(4, 4)), col)

	_draw_robot()


func _draw_bug(e: Dictionary) -> void:
	var pos: Vector2 = e["pos"]
	var r := float(e["r"])
	var k := int(e["k"])
	var col: Color = KINDS[k]["col"]
	if float(e["hit"]) > 0.0:
		col = Color.WHITE
	var step := sin(clock * 14.0 + float(e["ph"])) * 0.35
	for i in 3:
		var a := -0.9 + i * 0.9 + step * (1.0 if i % 2 == 0 else -1.0)
		draw_line(pos, pos + Vector2(cos(a), sin(a)) * (r + 7.0), col.darkened(0.35), 2.5)
		draw_line(pos, pos + Vector2(-cos(a), sin(a)) * (r + 7.0), col.darkened(0.35), 2.5)
	draw_circle(pos, r, col)
	draw_circle(pos, r * 0.62, col.darkened(0.22))
	var look := (p_pos - pos).normalized() * r * 0.35
	draw_circle(pos + look + Vector2(-r * 0.28, 0), r * 0.2, C_INK)
	draw_circle(pos + look + Vector2(r * 0.28, 0), r * 0.2, C_INK)
	if k >= 2 and float(e["hp"]) < float(e["max"]):
		var w := r * 2.0
		draw_rect(Rect2(pos + Vector2(-r, -r - 12.0), Vector2(w, 4)), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(pos + Vector2(-r, -r - 12.0), Vector2(w * float(e["hp"]) / float(e["max"]), 4)), col)


func _draw_robot() -> void:
	var blink := p_inv > 0.0 and int(clock * 20.0) % 2 == 0
	if blink and state == PLAY:
		return
	var pos := p_pos
	draw_circle(pos + Vector2(0, 15), 13.0, Color(0, 0, 0, 0.25))
	var bob := sin(clock * 6.0) * 1.5
	var body := Rect2(pos + Vector2(-13, -13 + bob), Vector2(26, 26))
	draw_line(pos + Vector2(0, -13 + bob), pos + Vector2(0, -23 + bob), C_PAPER, 2.5)
	draw_circle(pos + Vector2(0, -24 + bob), 4.0, C_AMBER)
	draw_rect(body, C_ORANGE)
	draw_rect(Rect2(body.position + Vector2(-3, 7), Vector2(3, 12)), C_ORANGE.darkened(0.25))
	draw_rect(Rect2(body.position + Vector2(26, 7), Vector2(3, 12)), C_ORANGE.darkened(0.25))
	var eye := pos + Vector2(p_face.x * 4.0, -3.0 + bob + p_face.y * 3.0)
	draw_rect(Rect2(eye - Vector2(9, 5), Vector2(18, 10)), C_INK)
	draw_rect(Rect2(eye + Vector2(-6, -2), Vector2(4, 4)), C_PAPER)
	draw_rect(Rect2(eye + Vector2(2, -2), Vector2(4, 4)), C_PAPER)
	if p_shield > 0:
		draw_arc(pos, 24.0, 0.0, TAU, 28, Color(1, 0.71, 0.15, 0.9), 2.5)
	draw_arc(pos, p_range, 0.0, TAU, 64, Color(1, 1, 1, 0.05), 1.5)


func _draw_hud() -> void:
	if state != PLAY or joy_id == -1:
		return
	hud.draw_circle(joy_o, 46.0, Color(1, 1, 1, 0.1))
	hud.draw_arc(joy_o, 46.0, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
	hud.draw_circle(joy_o + joy_v * 46.0, 20.0, Color(1, 1, 1, 0.5))
