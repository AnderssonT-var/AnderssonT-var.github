extends Node2D
## Sobrecarga — un juego de Tovel. Desarrollado por A.T.
## La placa es la base. Desde ahí el robot entra a cada componente tomado por las fallas,
## lo libera, gana un arma nueva y la amenaza sube. Todo se dibuja con formas.

enum { MENU, HUB, INFO, PLAY, PICK, END }

const HUB_RECT := Rect2(0, 0, 900, 900)
const LVL_RECT := Rect2(0, 0, 1300, 1300)
const WAVES := 5
const SAVE := "user://sobrecarga2.save"

const C_BOARD := Color("0E3B2C")
const C_PAD := Color("C9A227")
const C_EDGE := Color("072019")
const C_ORANGE := Color("F2542D")
const C_AMBER := Color("FFB627")
const C_INK := Color("101014")
const C_PAPER := Color("F5F5F7")
const C_OK := Color("3FBF7F")

## Componentes de la placa: cada uno es un nivel y da un arma al liberarlo.
const COMPS := [
	{"id": "res", "n": "Resistencia", "pos": Vector2(290, 290), "bg": Color("3A2A16"), "arma": "calor",
		"f": "Limita la corriente para que nada se queme.", "jefe": "Óxido"},
	{"id": "cap", "n": "Condensador", "pos": Vector2(610, 290), "bg": Color("14233F"), "arma": "arco",
		"f": "Guarda carga y la suelta de golpe.", "jefe": "Descarga"},
	{"id": "dio", "n": "Diodo", "pos": Vector2(290, 610), "bg": Color("3B1422"), "arma": "laser",
		"f": "Deja pasar la corriente en un solo sentido.", "jefe": "Inversa"},
	{"id": "tra", "n": "Transistor", "pos": Vector2(610, 610), "bg": Color("2C2466"), "arma": "dron",
		"f": "Con una señal pequeña controla una corriente grande.", "jefe": "Saturación"},
	{"id": "mcu", "n": "Microcontrolador", "pos": Vector2(450, 450), "bg": Color("16161C"), "arma": "",
		"f": "El cerebro de la placa: lee, decide y manda.", "jefe": "Sobrecarga"},
]

## Armas: nombre, nombre al evolucionar (nivel 3) y qué hacen.
const ARMAS := {
	"chispa": {"n": "Chispa", "evo": "Ráfaga", "d": "Dispara a la falla más cercana", "e": "tres disparos a la vez"},
	"calor": {"n": "Calor", "evo": "Fundición", "d": "Quema a las fallas que se acercan", "e": "zona más grande que además las frena"},
	"arco": {"n": "Arco", "evo": "Tormenta", "d": "Un rayo que salta de falla en falla", "e": "salta entre seis fallas"},
	"laser": {"n": "Láser", "evo": "Haz doble", "d": "Un haz que atraviesa todo en línea", "e": "dispara también hacia atrás"},
	"dron": {"n": "Dron", "evo": "Enjambre", "d": "Dos drones que giran a tu alrededor", "e": "cuatro drones"},
}

## Mejoras de estadísticas: componentes reales con lo que hacen en un circuito.
const UPS := [
	{"id": "res", "n": "Resistencia", "d": "+25 de vida máxima", "f": "Limita la corriente para que nada se queme."},
	{"id": "cri", "n": "Cristal", "d": "Todas las armas 15 % más rápidas", "f": "Un cristal de cuarzo marca el ritmo del circuito."},
	{"id": "bob", "n": "Bobina", "d": "Te mueves 12 % más rápido", "f": "Se opone a los cambios bruscos de corriente."},
	{"id": "amp", "n": "Amplificador", "d": "+20 % de daño en todas las armas", "f": "Hace más grande una señal sin cambiar su forma."},
	{"id": "led", "n": "LED", "d": "+20 % de alcance", "f": "Convierte la corriente en luz."},
	{"id": "fus", "n": "Fusible", "d": "Absorbe un golpe en cada oleada", "f": "Se funde a propósito para proteger el circuito."},
	{"id": "ima", "n": "Imán", "d": "Recoges fichas desde más lejos", "f": "Un cable con corriente crea un campo magnético."},
	{"id": "bat", "n": "Batería", "d": "Cura 40 y recuperas vida poco a poco", "f": "Convierte energía química en eléctrica."},
]

## Fallas: radio, vida, velocidad, daño, color y fichas.
const KINDS := [
	{"n": "Ruido", "r": 11.0, "hp": 16.0, "sp": 92.0, "dmg": 6.0, "col": Color("9B7BFF"), "val": 1},
	{"n": "Corto", "r": 15.0, "hp": 34.0, "sp": 70.0, "dmg": 10.0, "col": Color("FF5A5A"), "val": 2},
	{"n": "Pico", "r": 23.0, "hp": 120.0, "sp": 46.0, "dmg": 16.0, "col": Color("FFD23F"), "val": 5},
	{"n": "Enjambre", "r": 7.0, "hp": 8.0, "sp": 132.0, "dmg": 4.0, "col": Color("5AE0C8"), "val": 1},
	{"n": "Tirador", "r": 13.0, "hp": 30.0, "sp": 58.0, "dmg": 8.0, "col": Color("FF8AD1"), "val": 3},
	{"n": "Jefe", "r": 44.0, "hp": 500.0, "sp": 52.0, "dmg": 22.0, "col": Color("FF8A3D"), "val": 40},
]

var state := MENU
var world := HUB_RECT
var comp: Dictionary = {}
var freed: Dictionary = {}
var total_chips := 0
var hub_gate := ""

var wave := 0
var wave_t := 0.0
var spawn_t := 0.0
var chips := 0
var kills := 0

var p_pos := Vector2(450, 780)
var p_hp := 100.0
var p_max := 100.0
var p_speed := 205.0
var p_range := 300.0
var p_magnet := 85.0
var p_regen := 0.0
var p_fuses := 0
var p_shield := 0
var p_inv := 0.0
var p_face := Vector2.RIGHT
var g_dmg := 1.0
var g_rate := 1.0
var wl: Dictionary = {}
var wt: Dictionary = {}
var shake := 0.0
var clock := 0.0

var enemies: Array = []
var bullets: Array = []
var ebul: Array = []
var drops: Array = []
var sparks: Array = []
var warns: Array = []
var fx: Array = []

var joy_id := -1
var joy_o := Vector2.ZERO
var joy_v := Vector2.ZERO

var cam: Camera2D
var hud: Control
var bar: ProgressBar
var lbl_top: Label
var lbl_chips: Label
var btn_pause: Button
var center: CenterContainer
var box: VBoxContainer
var font: Font
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	font = ThemeDB.fallback_font
	cam = Camera2D.new()
	add_child(cam)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_load()
	# solo en compilaciones de prueba: ?liberados=3 abre el juego con componentes ya liberados
	if OS.is_debug_build() and OS.has_feature("web"):
		var n := int(JavaScriptBridge.eval("new URLSearchParams(location.search).get('liberados')||0"))
		for i in mini(n, COMPS.size()):
			freed[COMPS[i]["id"]] = true
	_build_ui()
	_set_world(HUB_RECT)
	_menu()


## En vertical se ve más lejos (pantalla angosta); en horizontal, más cerca.
func _fit() -> void:
	var s := get_viewport_rect().size
	var z := clampf(minf(s.x, s.y) / 512.0, 0.78, 1.15)
	cam.zoom = Vector2(z, z)


func _set_world(r: Rect2) -> void:
	world = r
	cam.limit_left = int(r.position.x) - 60
	cam.limit_top = int(r.position.y) - 60
	cam.limit_right = int(r.end.x) + 60
	cam.limit_bottom = int(r.end.y) + 60


func _threat() -> int:
	var n := 0
	for c in COMPS:
		if freed.has(c["id"]):
			n += 1
	return n


func _owned() -> Array:
	var a: Array = ["chispa"]
	for c in COMPS:
		if freed.has(c["id"]) and String(c["arma"]) != "":
			a.append(c["arma"])
	return a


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

	lbl_chips = _label("", 16)
	lbl_chips.position = Vector2(14, 58)
	hud.add_child(lbl_chips)

	lbl_top = _label("", 16)
	lbl_top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl_top.position.y = 10
	hud.add_child(lbl_top)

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
	box.add_theme_constant_override("separation", 11)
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


func _button(text: String, primary: bool, action: Callable, tall := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(312, 84 if tall else 50)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 15 if tall else 18)
	var base := C_PAPER if primary else Color(1, 1, 1, 0.1)
	var ink := C_INK if primary else Color.WHITE
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink)
	b.add_theme_color_override("font_pressed_color", C_INK)
	b.add_theme_stylebox_override("normal", _flat(base, 18, 12))
	b.add_theme_stylebox_override("hover", _flat(base.lightened(0.12), 18, 12))
	b.add_theme_stylebox_override("pressed", _flat(C_AMBER, 18, 12))
	b.pressed.connect(action)
	return b


func _panel(title: String, body: String, buttons: Array) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	box.add_child(_text(title, 27))
	if body != "":
		box.add_child(_text(body, 16, Color(1, 1, 1, 0.8)))
	for b in buttons:
		box.add_child(b)
	center.visible = true


func _set_hud(play: bool, any: bool) -> void:
	bar.visible = play
	lbl_chips.visible = any
	lbl_top.visible = any
	btn_pause.visible = play


func _menu() -> void:
	state = MENU
	get_tree().paused = false
	_set_world(HUB_RECT)
	p_pos = Vector2(450, 780)
	cam.position = Vector2(450, 450)
	_set_hud(false, false)
	var n := _threat()
	var body := "Las fallas tomaron los componentes de la placa. Entra a cada uno, libéralo y gana un arma nueva.\n\nCada componente que liberas hace más fuertes a las fallas que quedan.\n\nMuévete arrastrando el dedo o con las flechas. Las armas disparan solas."
	var buttons: Array = [_button("Entrar a la placa" if n == 0 else "Seguir: %d de %d liberados" % [n, COMPS.size()], true, _hub)]
	if n > 0:
		buttons.append(_button("Empezar de cero", false, _reset))
	_panel("Sobrecarga", body, buttons)
	box.add_child(_text("Un juego de Tovel · Desarrollado por A.T.", 13, Color(1, 1, 1, 0.5)))


func _reset() -> void:
	freed.clear()
	total_chips = 0
	comp = {}
	_save()
	_menu()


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
		_panel("Pausa", "%s · oleada %d de %d" % [comp["n"], wave, WAVES], [
			_button("Seguir", true, _toggle_pause),
			_button("Volver a la base", false, _hub),
		])


# ───────────────────────── la base ─────────────────────────

func _hub() -> void:
	get_tree().paused = false
	state = HUB
	_set_world(HUB_RECT)
	if comp.is_empty():
		p_pos = Vector2(450, 780)
	else:
		p_pos = comp["pos"] + Vector2(0, 92)
		hub_gate = comp["id"]
	enemies.clear()
	bullets.clear()
	ebul.clear()
	drops.clear()
	warns.clear()
	fx.clear()
	sparks.clear()
	joy_id = -1
	joy_v = Vector2.ZERO
	p_inv = 0.0
	center.visible = false
	_set_hud(false, true)
	cam.position = p_pos


func _mcu_open() -> bool:
	var n := 0
	for i in 4:
		if freed.has(COMPS[i]["id"]):
			n += 1
	return n >= 4


func _info(c: Dictionary) -> void:
	state = INFO
	joy_id = -1
	joy_v = Vector2.ZERO
	var id: String = c["id"]
	var body: String = String(c["f"]) + "\n\n"
	var buttons: Array = []
	if id == "mcu" and not _mcu_open():
		body += "Está bloqueado. Libera antes los otros cuatro componentes."
	else:
		if freed.has(id):
			body += "Ya está liberado. Puedes volver a entrar para reunir fichas."
		else:
			body += "Tomado por las fallas. Dentro te espera %s." % c["jefe"]
			if String(c["arma"]) != "":
				var a: Dictionary = ARMAS[c["arma"]]
				body += "\n\nAl liberarlo ganas el arma %s: %s." % [a["n"], String(a["d"]).to_lower()]
			body += "\n\nDespués, las fallas de toda la placa serán más fuertes."
		buttons.append(_button("Entrar", true, _enter.bind(c)))
	buttons.append(_button("Seguir en la base", false, _leave_info.bind(id)))
	_panel(c["n"], body, buttons)


func _leave_info(id: String) -> void:
	hub_gate = id
	state = HUB
	center.visible = false


# ───────────────────────── un componente ─────────────────────────

func _enter(c: Dictionary) -> void:
	comp = c
	_set_world(LVL_RECT)
	p_pos = LVL_RECT.get_center()
	p_max = 100.0
	p_hp = 100.0
	p_speed = 205.0
	p_range = 300.0
	p_magnet = 85.0
	p_regen = 0.0
	p_fuses = 0
	g_dmg = 1.0
	g_rate = 1.0
	chips = 0
	kills = 0
	wave = 0
	wl.clear()
	wt.clear()
	for w in _owned():
		wl[w] = 1
		wt[w] = 0.4
	enemies.clear()
	bullets.clear()
	ebul.clear()
	drops.clear()
	sparks.clear()
	warns.clear()
	fx.clear()
	_next_wave()


func _next_wave() -> void:
	wave += 1
	wave_t = 20.0 + wave * 2.0
	spawn_t = 0.6
	p_shield = p_fuses
	p_inv = 1.0
	joy_id = -1
	joy_v = Vector2.ZERO
	state = PLAY
	get_tree().paused = false
	center.visible = false
	_set_hud(true, true)
	if wave == WAVES:
		warns.append({"pos": _spawn_point(), "t": 1.3, "k": 5})


func _end_wave() -> void:
	for d in drops:
		chips += int(d["v"])
	drops.clear()
	enemies.clear()
	bullets.clear()
	ebul.clear()
	warns.clear()
	fx.clear()
	if wave >= WAVES:
		_finish(true)
		return
	state = PICK
	_set_hud(false, false)
	var options: Array = []
	var arms: Array = []
	for w in wl.keys():
		if int(wl[w]) < 3:
			arms.append(w)
	arms.shuffle()
	var pool := UPS.duplicate()
	pool.shuffle()
	var n_arms := mini(arms.size(), 2 if arms.size() > 1 and rng.randf() < 0.5 else 1)
	for i in n_arms:
		var w: String = arms[i]
		var a: Dictionary = ARMAS[w]
		var lvl := int(wl[w])
		var txt := ""
		if lvl == 2:
			txt = "Evolucionar %s → %s\nMás daño y %s." % [a["n"], a["evo"], a["e"]]
		else:
			txt = "Mejorar %s a nivel 2\n%s, con más daño." % [a["n"], a["d"]]
		options.append(_button(txt, options.is_empty(), _pick.bind("w:" + w), true))
	var i := 0
	while options.size() < 3:
		var u: Dictionary = pool[i]
		i += 1
		options.append(_button("%s · %s\n%s" % [u["n"], u["d"], u["f"]], options.is_empty(), _pick.bind(String(u["id"])), true))
	_panel("Oleada %d superada" % wave, "Elige una mejora. Llevas %d fichas." % chips, options)


func _pick(id: String) -> void:
	if id.begins_with("w:"):
		var w := id.substr(2)
		wl[w] = int(wl[w]) + 1
	else:
		match id:
			"res":
				p_max += 25.0
				p_hp += 25.0
			"cri":
				g_rate *= 1.15
			"bob":
				p_speed *= 1.12
			"amp":
				g_dmg *= 1.2
			"led":
				p_range *= 1.2
			"fus":
				p_fuses += 1
			"ima":
				p_magnet *= 1.6
			"bat":
				p_hp = minf(p_max, p_hp + 40.0)
				p_regen += 1.2
	_next_wave()


func _finish(won: bool) -> void:
	state = END
	_set_hud(false, false)
	total_chips += chips
	var id: String = comp["id"]
	var title := ""
	var body := ""
	var buttons: Array = []
	if won:
		var first := not freed.has(id)
		freed[id] = true
		title = "%s liberado" % comp["n"]
		body = "Venciste a %s. %d fichas · %d fallas eliminadas." % [comp["jefe"], chips, kills]
		if first and String(comp["arma"]) != "":
			var a: Dictionary = ARMAS[comp["arma"]]
			body += "\n\nArma nueva: %s. %s. La llevarás en todos los componentes." % [a["n"], a["d"]]
		if id == "mcu":
			title = "¡Placa a salvo!"
			body += "\n\nLiberaste toda la placa. Reuniste %d fichas en total." % total_chips
		elif first:
			body += "\n\nAmenaza %d: las fallas que quedan son más fuertes" % _threat()
			body += " y aparece el Enjambre." if _threat() == 1 else (" y aparece el Tirador." if _threat() == 2 else ".")
			if _mcu_open():
				body += "\n\nEl Microcontrolador ya está abierto."
		buttons.append(_button("Volver a la base", true, _hub))
	else:
		title = "Te sacaron del componente"
		body = "Caíste en la oleada %d de %d de %s. %d fichas · %d fallas eliminadas.\n\nNo pierdes lo que ya liberaste." % [wave, WAVES, comp["n"], chips, kills]
		buttons.append(_button("Intentar otra vez", true, _enter.bind(comp)))
		buttons.append(_button("Volver a la base", false, _hub))
	_save()
	_panel(title, body, buttons)


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	for id in data.get("freed", []):
		freed[String(id)] = true
	total_chips = int(data.get("chips", 0))


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"freed": freed.keys(), "chips": total_chips}))


# ───────────────────────── entrada ─────────────────────────

func _unhandled_input(e: InputEvent) -> void:
	if (state != PLAY and state != HUB) or get_tree().paused:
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


func _move(dt: float) -> void:
	var mv := joy_v if joy_id != -1 else _keys()
	if mv.length() > 0.05:
		p_face = mv.normalized()
		p_pos += mv * p_speed * dt
		p_pos.x = clampf(p_pos.x, world.position.x + 18.0, world.end.x - 18.0)
		p_pos.y = clampf(p_pos.y, world.position.y + 18.0, world.end.y - 18.0)


# ───────────────────────── simulación ─────────────────────────

func _spawn_point() -> Vector2:
	for i in 12:
		var a := rng.randf() * TAU
		var q := p_pos + Vector2.from_angle(a) * rng.randf_range(300.0, 430.0)
		if world.grow(-30.0).has_point(q):
			return q
	return world.get_center()


func _spawn_kind() -> int:
	var th := _threat()
	var r := rng.randf()
	if th >= 2 and r < 0.14:
		return 4
	if th >= 1 and r < 0.3:
		return 3
	if wave >= 4 and r < 0.42:
		return 2
	if wave >= 2 and r < 0.68:
		return 1
	return 0


func _add_enemy(k: int, at: Vector2) -> void:
	var d: Dictionary = KINDS[k]
	var th := float(_threat())
	var hp: float = float(d["hp"]) * (1.0 + 0.28 * th) * (1.0 + 0.12 * (wave - 1))
	var r: float = float(d["r"])
	if k == 5:
		hp = float(d["hp"]) * (1.0 + 0.4 * th)
		if comp["id"] == "res":
			hp *= 1.25
			r = 54.0
		elif comp["id"] == "mcu":
			hp *= 1.5
	enemies.append({
		"k": k, "pos": at, "hp": hp, "max": hp,
		"sp": float(d["sp"]) * (1.0 + 0.05 * th) * rng.randf_range(0.9, 1.1),
		"r": r, "hit": 0.0, "cd": 0.0, "ph": rng.randf() * TAU, "t": 1.5, "dash": 0.0, "slow": 0.0,
		"dv": Vector2.ZERO,
	})


func _burst(at: Vector2, col: Color, n: int) -> void:
	if sparks.size() > 180:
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
	p_hp -= dmg * (1.0 + 0.06 * _threat())
	_burst(p_pos, C_ORANGE, 8)
	if p_hp <= 0.0:
		p_hp = 0.0
		_finish(false)


func _damage(e: Dictionary, dmg: float) -> void:
	e["hp"] = float(e["hp"]) - dmg * g_dmg
	e["hit"] = 0.1


func _nearest(from: Vector2, max_d: float, skip: Array = []) -> Dictionary:
	var best: Dictionary = {}
	var bd := max_d * max_d
	for e in enemies:
		if skip.has(e):
			continue
		var d := from.distance_squared_to(e["pos"])
		if d < bd:
			bd = d
			best = e
	return best


func _weapons(dt: float) -> void:
	for w in wl.keys():
		var lvl := int(wl[w])
		var power := 1.0 + 0.3 * (lvl - 1)
		wt[w] = float(wt[w]) - dt * g_rate
		if float(wt[w]) > 0.0:
			continue
		match w:
			"chispa":
				var t := _nearest(p_pos, p_range)
				if t.is_empty():
					continue
				wt[w] = 1.0 / 2.2
				var aim: Vector2 = (t["pos"] - p_pos).normalized()
				p_face = aim
				var n := 3 if lvl >= 3 else 1
				for s in n:
					var off := (float(s) - float(n - 1) / 2.0) * 0.17
					bullets.append({"pos": p_pos + aim * 14.0, "v": aim.rotated(off) * 520.0, "t": p_range / 520.0 + 0.15, "d": 10.0 * power})
			"arco":
				var t := _nearest(p_pos, p_range)
				if t.is_empty():
					continue
				wt[w] = 1.5
				var jumps := 6 if lvl >= 3 else 3
				var seen: Array = []
				var pts: PackedVector2Array = [p_pos]
				while not t.is_empty() and seen.size() < jumps:
					seen.append(t)
					_damage(t, 15.0 * power)
					pts.append(t["pos"])
					t = _nearest(t["pos"], 150.0, seen)
				fx.append({"k": "arco", "pts": pts, "t": 0.14})
			"laser":
				var t := _nearest(p_pos, p_range * 1.2)
				if t.is_empty():
					continue
				wt[w] = 2.1
				var dir: Vector2 = (t["pos"] - p_pos).normalized()
				var dirs: Array = [dir, -dir] if lvl >= 3 else [dir]
				for dv in dirs:
					var d2: Vector2 = dv
					for e in enemies:
						var ep: Vector2 = e["pos"]
						var along := clampf((ep - p_pos).dot(d2), 0.0, 440.0)
						if ep.distance_to(p_pos + d2 * along) < float(e["r"]) + 7.0:
							_damage(e, 24.0 * power)
					fx.append({"k": "laser", "a": p_pos, "b": p_pos + d2 * 440.0, "t": 0.18})
			"calor":
				wt[w] = 0.25
				var rad := _heat_radius()
				for e in enemies:
					if p_pos.distance_to(e["pos"]) < rad + float(e["r"]):
						_damage(e, 3.4 * power)
						if lvl >= 3:
							e["slow"] = 0.4
			"dron":
				wt[w] = 0.3
				for q in _drones():
					var qp: Vector2 = q
					for e in enemies:
						if qp.distance_to(e["pos"]) < float(e["r"]) + 9.0:
							_damage(e, 9.0 * power)


func _heat_radius() -> float:
	var lvl := int(wl.get("calor", 0))
	return 0.0 if lvl == 0 else (125.0 if lvl >= 3 else 66.0 + 14.0 * lvl)


func _drones() -> Array:
	var lvl := int(wl.get("dron", 0))
	var out: Array = []
	if lvl == 0:
		return out
	var n := 4 if lvl >= 3 else 2
	for i in n:
		out.append(p_pos + Vector2.from_angle(clock * 3.2 + TAU * i / n) * 64.0)
	return out


## El jefe de cada componente se porta distinto: embiste, dispara en círculo o cría fallas.
func _boss(e: Dictionary, dt: float, dir: Vector2) -> Vector2:
	var id: String = comp["id"]
	if float(e["dash"]) > 0.0:
		e["dash"] = float(e["dash"]) - dt
		var dv: Vector2 = e["dv"]
		return dv * float(e["sp"]) * 5.0
	e["t"] = float(e["t"]) - dt
	var vel := dir * float(e["sp"])
	if float(e["t"]) > 0.0:
		return vel
	var acts: Array = []
	if id == "cap" or id == "mcu":
		acts.append("dash")
	if id == "dio" or id == "mcu":
		acts.append("radial")
	if id == "tra" or id == "mcu":
		acts.append("cria")
	if acts.is_empty():
		e["t"] = 4.0
		return vel
	var act: String = acts[rng.randi() % acts.size()]
	e["t"] = 2.3 if id == "mcu" else 3.0
	var at: Vector2 = e["pos"]
	match act:
		"dash":
			e["dash"] = 0.55
			e["dv"] = dir
			fx.append({"k": "aviso", "a": at, "b": at + dir * 300.0, "t": 0.3})
		"radial":
			for i in 10:
				ebul.append({"pos": at, "v": Vector2.from_angle(TAU * i / 10.0 + clock) * 150.0, "t": 4.0, "d": 9.0})
		"cria":
			for i in 3:
				warns.append({"pos": at + Vector2.from_angle(rng.randf() * TAU) * 70.0, "t": 0.5, "k": 0})
	return vel


func _process(dt: float) -> void:
	clock += dt
	if get_tree().paused:
		return
	dt = minf(dt, 0.05)
	if state == HUB:
		_move(dt)
		cam.position = p_pos
		cam.offset = Vector2.ZERO
		var near := ""
		for c in COMPS:
			var cp: Vector2 = c["pos"]
			if p_pos.distance_to(cp) < 58.0:
				near = c["id"]
				if hub_gate != near:
					_info(c)
		if near == "":
			hub_gate = ""
		lbl_top.text = "La base · amenaza %d" % _threat()
		lbl_chips.text = "%d de %d liberados · %d fichas" % [_threat(), COMPS.size(), total_chips]
		hud.queue_redraw()
		queue_redraw()
		return
	if state != PLAY:
		hud.queue_redraw()
		queue_redraw()
		return

	_move(dt)
	p_inv = maxf(0.0, p_inv - dt)
	shake = maxf(0.0, shake - dt)
	if p_regen > 0.0:
		p_hp = minf(p_max, p_hp + p_regen * dt)

	# oleada
	wave_t -= dt
	if wave == WAVES:
		if wave_t < 18.0 and not _boss_alive():
			_end_wave()
			return
	elif wave_t <= 0.0:
		_end_wave()
		return
	spawn_t -= dt
	if spawn_t <= 0.0 and (wave == WAVES or wave_t > 1.5) and enemies.size() < 110:
		spawn_t = maxf(0.34, 0.95 - 0.07 * wave - 0.04 * _threat()) * (2.3 if wave == WAVES else 1.0)
		for i in 1 + int(wave / 3.0):
			var k := _spawn_kind()
			var at := _spawn_point()
			if k == 3:
				for j in 4:
					warns.append({"pos": at + Vector2.from_angle(rng.randf() * TAU) * 26.0, "t": 0.75, "k": 3})
			else:
				warns.append({"pos": at, "t": 0.75, "k": k})
	for i in range(warns.size() - 1, -1, -1):
		var w: Dictionary = warns[i]
		w["t"] = float(w["t"]) - dt
		if float(w["t"]) <= 0.0:
			_add_enemy(int(w["k"]), w["pos"])
			warns.remove_at(i)

	# fallas
	for e in enemies:
		var pos: Vector2 = e["pos"]
		var k := int(e["k"])
		var to := p_pos - pos
		var dist := to.length()
		var dir := to / maxf(dist, 0.001)
		var vel := Vector2.ZERO
		if k == 5:
			vel = _boss(e, dt, dir)
		elif k == 4:
			# el Tirador guarda distancia y dispara
			var want := 1.0 if dist > 240.0 else (-1.0 if dist < 170.0 else 0.0)
			vel = (dir * want + Vector2(-dir.y, dir.x) * 0.5) * float(e["sp"])
			e["t"] = float(e["t"]) - dt
			if float(e["t"]) <= 0.0 and dist < 380.0:
				e["t"] = 2.4
				ebul.append({"pos": pos, "v": dir * 165.0, "t": 3.2, "d": 8.0})
		else:
			var side := Vector2(-dir.y, dir.x) * sin(clock * 2.0 + float(e["ph"])) * 0.45
			vel = (dir + side) * float(e["sp"])
		if float(e["slow"]) > 0.0:
			e["slow"] = float(e["slow"]) - dt
			vel *= 0.65
		pos += vel * dt
		pos.x = clampf(pos.x, world.position.x + 8.0, world.end.x - 8.0)
		pos.y = clampf(pos.y, world.position.y + 8.0, world.end.y - 8.0)
		e["pos"] = pos
		e["hit"] = maxf(0.0, float(e["hit"]) - dt)
		e["cd"] = maxf(0.0, float(e["cd"]) - dt)
		if dist < float(e["r"]) + 13.0 and float(e["cd"]) <= 0.0:
			e["cd"] = 0.5
			_hurt(float(KINDS[k]["dmg"]))
			if state != PLAY:
				return

	_weapons(dt)

	# disparos del robot
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		var bv: Vector2 = b["v"]
		var bp: Vector2 = b["pos"]
		bp += bv * dt
		b["pos"] = bp
		b["t"] = float(b["t"]) - dt
		var dead := float(b["t"]) <= 0.0
		if not dead:
			for e in enemies:
				var rr := float(e["r"]) + 5.0
				var ep: Vector2 = e["pos"]
				if bp.distance_squared_to(ep) < rr * rr:
					_damage(e, float(b["d"]))
					dead = true
					break
		if dead:
			bullets.remove_at(i)

	# disparos de las fallas
	for i in range(ebul.size() - 1, -1, -1):
		var b: Dictionary = ebul[i]
		var bv: Vector2 = b["v"]
		var bp: Vector2 = b["pos"]
		bp += bv * dt
		b["pos"] = bp
		b["t"] = float(b["t"]) - dt
		if bp.distance_to(p_pos) < 17.0:
			ebul.remove_at(i)
			_hurt(float(b["d"]))
			if state != PLAY:
				return
		elif float(b["t"]) <= 0.0 or not world.has_point(bp):
			ebul.remove_at(i)

	# bajas
	for i in range(enemies.size() - 1, -1, -1):
		if float(enemies[i]["hp"]) <= 0.0:
			_kill(i)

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

	for i in range(sparks.size() - 1, -1, -1):
		var s: Dictionary = sparks[i]
		var sv: Vector2 = s["v"]
		var sp: Vector2 = s["pos"]
		s["t"] = float(s["t"]) - dt
		s["pos"] = sp + sv * dt
		s["v"] = sv * 0.9
		if float(s["t"]) <= 0.0:
			sparks.remove_at(i)
	for i in range(fx.size() - 1, -1, -1):
		fx[i]["t"] = float(fx[i]["t"]) - dt
		if float(fx[i]["t"]) <= 0.0:
			fx.remove_at(i)

	cam.position = p_pos
	cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 22.0
	bar.max_value = p_max
	bar.value = p_hp
	lbl_chips.text = "%d fichas" % chips
	if wave == WAVES:
		lbl_top.text = "%s · acaba con %s" % [comp["n"], comp["jefe"]]
	else:
		lbl_top.text = "%s · oleada %d de %d · %d s" % [comp["n"], wave, WAVES, int(ceil(maxf(wave_t, 0.0)))]
	hud.queue_redraw()
	queue_redraw()


func _boss_alive() -> bool:
	for e in enemies:
		if int(e["k"]) == 5:
			return true
	for w in warns:
		if int(w["k"]) == 5:
			return true
	return false


func _kill(index: int) -> void:
	var e: Dictionary = enemies[index]
	var k: Dictionary = KINDS[int(e["k"])]
	kills += 1
	_burst(e["pos"], k["col"], 5 if int(e["k"]) != 5 else 30)
	if drops.size() < 220:
		drops.append({"pos": e["pos"], "v": int(k["val"])})
	else:
		chips += int(k["val"])
	enemies.remove_at(index)


# ───────────────────────── dibujo ─────────────────────────

func _draw_board(bg: Color, outside: Color) -> void:
	var half := get_viewport_rect().size / (2.0 * cam.zoom.x) + Vector2(40, 40)
	var c := cam.get_screen_center_position()
	var view := Rect2(c - half, half * 2.0)
	var trace := bg.lightened(0.12)
	draw_rect(world.grow(400.0), outside)
	draw_rect(world, bg)
	var x0 := maxf(world.position.x, floorf(view.position.x / 100.0) * 100.0)
	var y0 := maxf(world.position.y, floorf(view.position.y / 100.0) * 100.0)
	var x := x0
	while x <= minf(view.end.x, world.end.x):
		draw_line(Vector2(x, maxf(view.position.y, world.position.y)), Vector2(x, minf(view.end.y, world.end.y)), trace, 3.0)
		x += 100.0
	var y := y0
	while y <= minf(view.end.y, world.end.y):
		draw_line(Vector2(maxf(view.position.x, world.position.x), y), Vector2(minf(view.end.x, world.end.x), y), trace, 3.0)
		y += 100.0
	x = x0
	while x <= minf(view.end.x, world.end.x):
		y = y0
		while y <= minf(view.end.y, world.end.y):
			if int(x / 100.0 + y / 100.0) % 2 == 0:
				draw_circle(Vector2(x, y), 7.0, C_PAD)
				draw_circle(Vector2(x, y), 3.0, bg)
			y += 100.0
		x += 100.0
	draw_rect(world, C_PAD, false, 4.0)


func _draw() -> void:
	if world == HUB_RECT:
		_draw_board(C_BOARD, C_EDGE)
		_draw_hub()
		if state != MENU:
			_draw_robot()
		return

	var bg: Color = comp["bg"]
	_draw_board(bg, bg.darkened(0.45))
	var hr := _heat_radius()
	if hr > 0.0:
		draw_circle(p_pos, hr, Color(1, 0.45, 0.15, 0.1 + 0.03 * sin(clock * 8.0)))
		draw_arc(p_pos, hr, 0.0, TAU, 40, Color(1, 0.5, 0.2, 0.45), 2.0)

	for w in warns:
		var rr := 9.0 + 5.0 * sin(clock * 18.0)
		draw_arc(w["pos"], rr if int(w["k"]) != 5 else rr * 3.0, 0.0, TAU, 20, Color(1, 0.35, 0.35, 0.8), 2.5)

	for d in drops:
		var dp: Vector2 = d["pos"]
		draw_rect(Rect2(dp - Vector2(7, 2), Vector2(14, 4)), C_PAD)
		draw_rect(Rect2(dp - Vector2(5, 5), Vector2(10, 10)), C_INK)

	for e in enemies:
		_draw_bug(e)

	for b in ebul:
		draw_circle(b["pos"], 6.0, Color(1, 0.3, 0.45))
		draw_circle(b["pos"], 3.0, Color.WHITE)

	for b in bullets:
		var bp: Vector2 = b["pos"]
		var bv: Vector2 = b["v"]
		draw_line(bp - bv.normalized() * 12.0, bp, Color(1, 0.71, 0.15, 0.55), 4.0)
		draw_circle(bp, 4.0, C_AMBER)

	for f in fx:
		var a := clampf(float(f["t"]) * 7.0, 0.0, 1.0)
		match String(f["k"]):
			"arco":
				var pts: PackedVector2Array = f["pts"]
				for i in pts.size() - 1:
					var mid := (pts[i] + pts[i + 1]) / 2.0 + Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12))
					draw_polyline(PackedVector2Array([pts[i], mid, pts[i + 1]]), Color(0.6, 0.85, 1, a), 3.0)
			"laser":
				draw_line(f["a"], f["b"], Color(1, 0.3, 0.3, a * 0.5), 14.0)
				draw_line(f["a"], f["b"], Color(1, 0.9, 0.9, a), 4.0)
			"aviso":
				draw_line(f["a"], f["b"], Color(1, 0.3, 0.3, 0.35), 30.0)

	for s in sparks:
		var col: Color = s["col"]
		var sp: Vector2 = s["pos"]
		col.a = clampf(float(s["t"]) * 3.0, 0.0, 1.0)
		draw_rect(Rect2(sp - Vector2(2, 2), Vector2(4, 4)), col)

	for q in _drones():
		draw_circle(q, 8.0, C_PAPER)
		draw_circle(q, 4.0, Color("6C5CE7"))

	_draw_robot()


func _draw_hub() -> void:
	# pistas gruesas del microcontrolador a cada componente
	var mid: Vector2 = COMPS[4]["pos"]
	for i in 4:
		var c: Dictionary = COMPS[i]
		var on := freed.has(c["id"])
		var a: Vector2 = c["pos"]
		draw_polyline(PackedVector2Array([a, Vector2(a.x, mid.y), mid]), C_OK if on else C_PAD.darkened(0.35), 6.0)
	for c in COMPS:
		var pos: Vector2 = c["pos"]
		var id: String = c["id"]
		var on := freed.has(id)
		var locked := id == "mcu" and not _mcu_open()
		draw_circle(pos, 58.0, Color(0.03, 0.12, 0.09))
		draw_arc(pos, 58.0, 0.0, TAU, 44, C_OK if on else (Color(1, 1, 1, 0.25) if locked else C_AMBER), 3.0)
		match id:
			"res":
				draw_line(pos + Vector2(-46, 0), pos + Vector2(46, 0), Color("B8B8C0"), 4.0)
				draw_rect(Rect2(pos + Vector2(-28, -13), Vector2(56, 26)), Color("D9B98A"))
				var bands: Array = [Color("8B4513"), C_INK, Color("D0342C"), C_PAD]
				for j in 4:
					var band: Color = bands[j]
					draw_rect(Rect2(pos + Vector2(-22 + j * 12, -13), Vector2(5, 26)), band)
			"cap":
				draw_line(pos + Vector2(-9, 20), pos + Vector2(-9, 40), Color("B8B8C0"), 4.0)
				draw_line(pos + Vector2(9, 20), pos + Vector2(9, 40), Color("B8B8C0"), 4.0)
				draw_rect(Rect2(pos + Vector2(-20, -32), Vector2(40, 54)), Color("2456C8"))
				draw_rect(Rect2(pos + Vector2(8, -32), Vector2(8, 54)), Color("B8C8F0"))
			"dio":
				draw_line(pos + Vector2(-46, 0), pos + Vector2(46, 0), Color("B8B8C0"), 4.0)
				draw_rect(Rect2(pos + Vector2(-26, -12), Vector2(52, 24)), C_INK)
				draw_rect(Rect2(pos + Vector2(12, -12), Vector2(7, 24)), Color("C8C8D0"))
			"tra":
				for j in 3:
					draw_line(pos + Vector2(-14 + j * 14, 10), pos + Vector2(-14 + j * 14, 40), Color("B8B8C0"), 4.0)
				draw_rect(Rect2(pos + Vector2(-24, -30), Vector2(48, 42)), C_INK)
				draw_rect(Rect2(pos + Vector2(-24, -30), Vector2(48, 6)), Color("44444F"))
			"mcu":
				for j in 6:
					draw_rect(Rect2(pos + Vector2(-44, -28 + j * 11), Vector2(88, 4)), Color("B8B8C0"))
				draw_rect(Rect2(pos + Vector2(-32, -36), Vector2(64, 72)), C_INK)
				draw_circle(pos + Vector2(-22, -26), 4.0, Color("44444F"))
		var led := pos + Vector2(40, -40)
		draw_circle(led, 8.0, C_INK)
		draw_circle(led, 5.5, C_OK if on else (Color("55555F") if locked else Color(1, 0.3, 0.3, 0.6 + 0.4 * sin(clock * 5.0))))
		var title := String(c["n"])
		var sub := "Liberado" if on else ("Bloqueado" if locked else "Tomado")
		var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, pos + Vector2(-w / 2.0, 82), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		var w2 := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, pos + Vector2(-w2 / 2.0, 98), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6))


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
	if k == 4:
		draw_arc(pos, r + 4.0, 0.0, TAU, 16, col, 2.0)
	var look := (p_pos - pos).normalized() * r * 0.35
	draw_circle(pos + look + Vector2(-r * 0.28, 0), r * 0.2, C_INK)
	draw_circle(pos + look + Vector2(r * 0.28, 0), r * 0.2, C_INK)
	if (k == 2 or k == 5) and float(e["hp"]) < float(e["max"]):
		var w := r * 2.0
		draw_rect(Rect2(pos + Vector2(-r, -r - 12.0), Vector2(w, 4)), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(pos + Vector2(-r, -r - 12.0), Vector2(w * float(e["hp"]) / float(e["max"]), 4)), col)


func _draw_robot() -> void:
	if state == PLAY and p_inv > 0.0 and int(clock * 20.0) % 2 == 0:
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
	if state == PLAY and p_shield > 0:
		draw_arc(pos, 24.0, 0.0, TAU, 28, Color(1, 0.71, 0.15, 0.9), 2.5)


func _draw_hud() -> void:
	if state == PLAY:
		# armas que llevas, con su nivel
		var y := 96.0
		for w in wl.keys():
			var lvl := int(wl[w])
			var a: Dictionary = ARMAS[w]
			var txt := "%s · evolucionada" % a["evo"] if lvl >= 3 else "%s · nivel %d" % [a["n"], lvl]
			hud.draw_string(font, Vector2(14, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_AMBER if lvl >= 3 else Color(1, 1, 1, 0.75))
			y += 17.0
	if (state != PLAY and state != HUB) or joy_id == -1:
		return
	hud.draw_circle(joy_o, 46.0, Color(1, 1, 1, 0.1))
	hud.draw_arc(joy_o, 46.0, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
	hud.draw_circle(joy_o + joy_v * 46.0, 20.0, Color(1, 1, 1, 0.5))
