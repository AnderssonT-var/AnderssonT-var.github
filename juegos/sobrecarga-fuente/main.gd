extends Node2D
## Sobrecarga — un juego de Tovel. Desarrollado por A.T.
## La placa es la base. Desde ahí el robot entra a cada componente tomado por las fallas,
## lo libera, gana un arma nueva y la amenaza sube. Todo se dibuja con formas.

enum { MENU, HUB, INFO, PLAY, PICK, END, CODE, LVLUP }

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
	{"id": "res", "n": "Resistencia", "pos": Vector2(270, 270), "sz": Vector2(88, 30), "h": 14.0, "ref": "R1", "bg": Color("3A2A16"), "arma": "calor",
		"f": "Limita la corriente para que nada se queme.", "jefe": "Óxido"},
	{"id": "cap", "n": "Condensador", "pos": Vector2(630, 270), "sz": Vector2(68, 68), "h": 26.0, "ref": "C1", "bg": Color("14233F"), "arma": "arco",
		"f": "Guarda carga y la suelta de golpe.", "jefe": "Descarga"},
	{"id": "dio", "n": "Diodo", "pos": Vector2(270, 600), "sz": Vector2(80, 28), "h": 12.0, "ref": "D1", "bg": Color("3B1422"), "arma": "laser",
		"f": "Deja pasar la corriente en un solo sentido.", "jefe": "Inversa"},
	{"id": "tra", "n": "Transistor", "pos": Vector2(630, 600), "sz": Vector2(56, 64), "h": 13.0, "ref": "Q1", "bg": Color("2C2466"), "arma": "dron",
		"f": "Con una señal pequeña controla una corriente grande.", "jefe": "Saturación"},
	{"id": "mcu", "n": "Microcontrolador", "pos": Vector2(450, 430), "sz": Vector2(112, 112), "h": 8.0, "ref": "U1", "bg": Color("16161C"), "arma": "",
		"f": "El cerebro de la placa: lee, decide y manda.", "jefe": "Sobrecarga"},
]

## Pistas de la base: de cada pieza al microcontrolador. «c» dice qué componente les da corriente.
const TRACES := [
	{"c": "res", "p": [Vector2(336, 270), Vector2(390, 270), Vector2(420, 300), Vector2(420, 374)]},
	{"c": "cap", "p": [Vector2(642, 300), Vector2(642, 340), Vector2(590, 392), Vector2(506, 392)]},
	{"c": "dio", "p": [Vector2(330, 600), Vector2(384, 600), Vector2(420, 564), Vector2(420, 486)]},
	{"c": "tra", "p": [Vector2(630, 560), Vector2(630, 520), Vector2(586, 476), Vector2(506, 476)]},
	{"c": "", "p": [Vector2(450, 672), Vector2(450, 486)]},
	{"c": "", "p": [Vector2(164, 410), Vector2(230, 410), Vector2(250, 430), Vector2(394, 430)]},
	{"c": "", "p": [Vector2(730, 430), Vector2(506, 430)]},
	{"c": "", "p": [Vector2(480, 486), Vector2(480, 560), Vector2(540, 620), Vector2(540, 872)]},
	{"c": "", "p": [Vector2(450, 250), Vector2(450, 374)]},
	{"c": "", "p": [Vector2(760, 598), Vector2(760, 520), Vector2(700, 460), Vector2(506, 460)]},
]

## Piezas pequeñas de adorno, soldadas a la placa.
const DECOR := [
	{"p": Vector2(360, 200), "r": "R3", "col": "101014"}, {"p": Vector2(540, 200), "r": "C4", "col": "B08A5A"},
	{"p": Vector2(200, 350), "r": "R5", "col": "101014"}, {"p": Vector2(700, 350), "r": "C6", "col": "B08A5A"},
	{"p": Vector2(340, 520), "r": "R8", "col": "101014"}, {"p": Vector2(560, 540), "r": "C2", "col": "B08A5A"},
	{"p": Vector2(200, 700), "r": "R9", "col": "101014"}, {"p": Vector2(700, 720), "r": "R11", "col": "101014"},
	{"p": Vector2(320, 780), "r": "C8", "col": "B08A5A"}, {"p": Vector2(600, 780), "r": "R12", "col": "101014"},
]

## Averías de la base: unas se sueldan y otras piden traer un repuesto.
const SITES := [
	{"t": "soldar", "pos": Vector2(140, 500), "n": "Flex agrietado", "f": "Un cable flex se agrieta de tanto doblarse; se repara puenteando la pista con estaño."},
	{"t": "soldar", "pos": Vector2(738, 423), "n": "Soldadura fría", "f": "Una soldadura fría se ve opaca y hace mal contacto; se arregla recalentándola."},
	{"t": "cambiar", "pos": Vector2(450, 250), "n": "Resistencia SMD quemada", "f": "Una resistencia SMD quemada no se repara: se desuelda y se pone otra del mismo valor."},
	{"t": "cambiar", "pos": Vector2(760, 610), "n": "Condensador hinchado", "f": "Un condensador hinchado perdió su capacidad; se cambia respetando la polaridad."},
	{"t": "quiz", "pos": Vector2(200, 350), "n": "Resistencia sin marcar", "f": "El valor de una resistencia se lee en sus bandas: dos cifras y luego cuántos ceros."},
	{"t": "ruta", "pos": Vector2(480, 520), "n": "Pista cortada", "f": "Una pista cortada se repara punto por punto, uniendo los tramos con estaño.",
		"pts": [Vector2(480, 520), Vector2(510, 590), Vector2(540, 680), Vector2(540, 780)]},
]
const SHOP := Rect2(402, 672, 96, 36)
const TRAY := Rect2(374, 792, 152, 28)

## Mejoras permanentes del taller: tres niveles cada una.
const PERMS := [
	{"id": "bli", "n": "Blindaje", "d": "+15 vida"},
	{"id": "mot", "n": "Motores", "d": "+5 % velocidad"},
	{"id": "nuc", "n": "Núcleo", "d": "+8 % daño"},
	{"id": "rlj", "n": "Reloj", "d": "+6 % cadencia"},
	{"id": "rec", "n": "Recolector", "d": "+25 % recogida"},
	{"id": "aut", "n": "Autorreparación", "d": "recupera vida"},
]

## Núcleos del microcontrolador: lo que el virus infecta por dentro.
const NODES := [
	{"n": "Memoria Flash", "pos": Vector2(330, 340)},
	{"n": "Memoria RAM", "pos": Vector2(970, 340)},
	{"n": "Procesador", "pos": Vector2(650, 650)},
	{"n": "Reloj", "pos": Vector2(330, 960)},
	{"n": "Puertos de entrada y salida", "pos": Vector2(970, 960)},
]

## Líneas de código para desinfectar. La primera opción es siempre la correcta; se barajan al mostrarlas.
const CODE_QS := [
	{"q": "Enciende el LED del pin 13.", "o": ["digitalWrite(13, HIGH);", "digitalWrite(13, LOW);", "digitalRead(13);"]},
	{"q": "Configura el pin 7 como salida.", "o": ["pinMode(7, OUTPUT);", "pinMode(7, INPUT);", "analogRead(7);"]},
	{"q": "Espera un segundo.", "o": ["delay(1000);", "delay(1);", "digitalWrite(1000);"]},
	{"q": "Lee el botón conectado al pin 2.", "o": ["digitalRead(2);", "digitalWrite(2, HIGH);", "pinMode(2, OUTPUT);"]},
	{"q": "Lee el sensor de la entrada analógica A0.", "o": ["analogRead(A0);", "analogWrite(A0, 0);", "digitalWrite(A0, HIGH);"]},
	{"q": "Repite algo diez veces.", "o": ["for (int i = 0; i < 10; i++)", "for (int i = 0; i > 10; i++)", "if (i < 10)"]},
	{"q": "Si la temperatura pasa de 30, enciende el ventilador.", "o": ["if (temp > 30)", "if (temp < 30)", "if (temp = 30)"]},
	{"q": "Guarda un número entero.", "o": ["int cuenta = 0;", "int cuenta = \"cero\";", "cuenta int 0"]},
	{"q": "Pon el LED del pin 9 a medio brillo (el máximo es 255).", "o": ["analogWrite(9, 127);", "analogWrite(9, 512);", "digitalRead(9);"]},
	{"q": "Abre el puerto serie a 9600.", "o": ["Serial.begin(9600);", "Serial.println(9600);", "Serial.read(9600);"]},
	{"q": "Muestra un texto por el puerto serie.", "o": ["Serial.println(\"Hola\");", "Serial.begin(\"Hola\");", "delay(\"Hola\");"]},
	{"q": "El virus dejó un bucle que nunca acaba. ¿Cuál sí termina?", "o": ["while (i < 5) { i++; }", "while (true) { }", "while (i < 5) { }"]},
	{"q": "Apaga el motor del pin 5.", "o": ["digitalWrite(5, LOW);", "digitalWrite(5, HIGH);", "pinMode(5, INPUT);"]},
	{"q": "Comprueba si dos valores son iguales.", "o": ["if (a == b)", "if (a = b)", "if (a != b)"]},
	{"q": "¿Dónde va lo que se hace una sola vez al encender?", "o": ["void setup() { }", "void loop() { }", "void delay() { }"]},
]

## Armas: nombre, nombre al evolucionar (nivel 3) y qué hacen.
const ARMAS := {
	"chispa": {"n": "Chispa", "evo": "Ráfaga", "d": "Dispara a la falla más cercana", "e": "tres disparos a la vez"},
	"calor": {"n": "Calor", "evo": "Fundición", "d": "Quema a las fallas que se acercan", "e": "zona más grande que además las frena"},
	"arco": {"n": "Arco", "evo": "Tormenta", "d": "Un rayo que salta de falla en falla", "e": "salta entre seis fallas"},
	"laser": {"n": "Láser", "evo": "Haz doble", "d": "Un haz que atraviesa todo en línea", "e": "dispara también hacia atrás"},
	"dron": {"n": "Dron", "evo": "Enjambre", "d": "Dos drones que giran a tu alrededor", "e": "cuatro drones"},
	"mina": {"n": "Mina", "evo": "Racimo", "d": "Deja minas que estallan al tocarlas una falla", "e": "al estallar lanza seis esquirlas"},
	"disco": {"n": "Disco", "evo": "Doble disco", "d": "Una sierra que va y vuelve a ti", "e": "lanza dos discos"},
	"misil": {"n": "Misil", "evo": "Salva", "d": "Un misil que persigue y estalla", "e": "tres misiles a la vez"},
}

## Armas que no se ganan liberando: aparecen como «arma nueva» entre oleadas.
const EXTRA_ARMS := ["mina", "disco", "misil"]
const MAX_ARMS := 6

## Robots para elegir. «need» es cuántos componentes hay que liberar para tenerlo.
const HEROES := [
	{"id": "tec", "n": "Técnico", "d": "Equilibrado: sin ventajas ni defectos.", "need": 0, "col": "F2542D"},
	{"id": "vel", "n": "Veloz", "d": "+25 % de velocidad e Impulso cada 2 s. −30 de vida.", "need": 1, "col": "3FA7F2"},
	{"id": "tan", "n": "Tanque", "d": "+60 de vida y un escudo por oleada. −15 % de velocidad.", "need": 2, "col": "6FBF4A"},
	{"id": "ing", "n": "Ingeniero", "d": "La tienda cuesta 20 % menos. −10 % de daño.", "need": 3, "col": "B06CF2"},
]

## Familias de armas: dos o tres de la misma dan un extra.
const FAM := {"chispa": "ele", "arco": "ele", "laser": "ele", "calor": "exp", "mina": "exp", "misil": "exp", "dron": "mec", "disco": "mec"}
const FAM_N := {"ele": "Familia eléctrica", "exp": "Familia de calor", "mec": "Familia mecánica"}

## Objetos raros: un efecto fuerte con su costo.
const RARES := [
	{"id": "r:sob", "n": "Sobretensión", "l": ["Daño ×1,5", "Tu vida máxima baja al 60 %."], "ic": "chispa"},
	{"id": "r:sup", "n": "Supercondensador", "l": ["Cadencia ×1,4", "Te mueves 15 % más lento."], "ic": "cri"},
	{"id": "r:rec", "n": "Reciclador", "l": ["Cada ficha que recoges te cura", "Sin costo: solo es difícil de encontrar."], "ic": "bat"},
	{"id": "r:esp", "n": "Blindaje reactivo", "l": ["Las fallas que te tocan reciben 12 de daño", "Recibes 10 % más de daño."], "ic": "bli"},
	{"id": "r:tur", "n": "Turbo", "l": ["Velocidad ×1,25", "Tu alcance baja a 0,8."], "ic": "mot"},
]

const FIN := {"id": "fin", "n": "Sin fin", "pos": Vector2(450, 700), "sz": Vector2(0, 0), "h": 0.0, "ref": "", "bg": Color("10343A"), "arma": "", "f": "", "jefe": "Sobrecarga"}
const MINIS := [
	{"id": "m:vid", "n": "+10 de vida máxima"}, {"id": "m:dmg", "n": "+5 % de daño"}, {"id": "m:rat", "n": "+5 % de cadencia"},
	{"id": "m:vel", "n": "+4 % de velocidad"}, {"id": "m:alc", "n": "+6 % de alcance"},
]
const DAY_MODS := [
	{"id": "fast", "n": "fallas 25 % más rápidas"}, {"id": "cheap", "n": "tienda a mitad de precio"}, {"id": "rich", "n": "doble de fichas"},
	{"id": "half", "n": "vida a la mitad"}, {"id": "noab", "n": "sin habilidades"},
]

## Puntos calientes de la Resistencia y aviso del peligro de cada componente.
const HOT := [Vector2(330, 330), Vector2(970, 330), Vector2(650, 520), Vector2(330, 960), Vector2(970, 960), Vector2(650, 1090)]
const HZ_TXT := {
	"res": "Ojo con las zonas calientes: se encienden y queman a quien esté encima, también a las fallas.",
	"cap": "Cada cierto tiempo el condensador se descarga: una onda sale del centro. Esquívala con el Impulso.",
	"dio": "La corriente empuja todo hacia un solo lado, a ti y a las fallas.",
	"tra": "En la zona central (la base) todo va más rápido: tú y las fallas.",
}

## Lo que muestra la tarjeta de cada arma en la tienda.
const WSTATS := {
	"chispa": ["Daño 10 por disparo", "Dispara a la falla más cercana, dos veces por segundo."],
	"calor": ["Daño 14 por segundo", "Quema a las fallas que se te acercan."],
	"arco": ["Daño 15 · salta entre 3 fallas", "Un rayo cada 1,5 s."],
	"laser": ["Daño 24 · atraviesa todo", "Un haz en línea cada 2,1 s."],
	"dron": ["Daño 9 por toque", "Dos drones giran a tu alrededor."],
	"mina": ["Daño 30 en área", "Deja una mina cada 2,3 s; estalla al tocarla una falla."],
	"disco": ["Daño 16 · va y vuelve", "Una sierra cada 2,6 s."],
	"misil": ["Daño 20 en área", "Persigue a la falla; uno cada 1,9 s."],
}

## Habilidades que activas tú. «need» es la amenaza mínima para tenerla.
const ABS := [
	{"id": "dash", "n": "Impulso", "cd": 3.0, "need": 0},
	{"id": "emp", "n": "Pulso", "cd": 12.0, "need": 1},
	{"id": "tor", "n": "Torreta", "cd": 20.0, "need": 3},
]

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
	{"n": "Chispazo", "r": 10.0, "hp": 14.0, "sp": 150.0, "dmg": 0.0, "col": Color("FFF06A"), "val": 2},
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

var p_z := 0.0
var tasks: Array = []
var carrying := false
var hint_s := -1
var perm: Dictionary = {}
var sound_on := true
var sfx: Dictionary = {}
var sfx_t: Dictionary = {}
var sfx_i := 0
var players: Array = []
var music: AudioStreamPlayer
var lbl_toast: Label
var toast_box: PanelContainer
var toast_t := 0.0

var node_clean: Array = []
var node_gate := -1
var stand_t := 0.0
var boss_out := false
var code_node := -1
var code_left := 0
var code_pool: Array = []
var ab_cd: Dictionary = {}
var offers: Array = []
var level_t := 0.0
var hero := "tec"
var best_fin := 0
var st: Dictionary = {}
var daily_done := ""
var daily_score := 0
var mode := ""
var mods: Dictionary = {}
var syn_rate := 1.0
var syn_dmg := 1.0
var syn_speed := 1.0
var syn_txt := ""
var rare: Dictionary = {}
var combo := 0
var combo_t := 0.0
var xp := 0
var p_lvl := 1
var lvl_pending := false
var ev_t := -1.0
var quiz: Array = [1, 0, 2]
var quiz_gate := false
var dark_t := 0.0
var banner := ""
var banner_t := 0.0
var hurt_t := 0.0
var flash := 0.0
var slow_t := 0.0
var shop_title := ""
var reroll_n := 0
var dash_t := 0.0
var dash_dir := Vector2.RIGHT
var mines: Array = []
var discs: Array = []
var missiles: Array = []
var turrets: Array = []
var nums: Array = []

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
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	_make_sounds()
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
	# solo en compilaciones de prueba: ?nivel=tra entra directo y ?tienda=90 abre la tienda con esas fichas
	if OS.is_debug_build() and OS.has_feature("web"):
		match String(JavaScriptBridge.eval("new URLSearchParams(location.search).get('pantalla')||''")):
			"robots":
				_heroes()
			"coleccion":
				st = {"w": {"chispa": true, "calor": true, "mina": true, "arco": true}, "k": {"0": true, "1": true, "2": true, "5": true}, "j": {"res": true}, "kills": 412, "combo": 31, "rep": 4, "evo": true}
				_collection()
			"reto":
				_day_info()
			"examen":
				_hub()
				_quiz("")
			"sinfin":
				_start_fin()
				combo = 14
				combo_t = 2.0
				xp = 14
		var lvl := String(JavaScriptBridge.eval("new URLSearchParams(location.search).get('nivel')||''"))
		for c in COMPS:
			if c["id"] == lvl:
				_enter(c)
				var money := int(JavaScriptBridge.eval("new URLSearchParams(location.search).get('tienda')||0"))
				if money > 0:
					chips = money
					_offer("Oleada 1 superada", "")


## En vertical se ve más lejos (pantalla angosta); en horizontal, más cerca.
func _fit() -> void:
	var s := get_viewport_rect().size
	var z := clampf(minf(s.x, s.y) / 512.0, 0.78, 1.15)
	if world == HUB_RECT:
		# en la base se ve la placa casi entera a lo ancho
		z = clampf(minf(z, s.x / 660.0), 0.58, 1.15)
	cam.zoom = Vector2(z, z)


func _set_world(r: Rect2) -> void:
	world = r
	cam.limit_left = int(r.position.x) - 60
	cam.limit_top = int(r.position.y) - 60
	cam.limit_right = int(r.end.x) + 60
	cam.limit_bottom = int(r.end.y) + 60
	_fit()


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
	lbl_chips.position = Vector2(14, 62)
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

	toast_box = PanelContainer.new()
	toast_box.add_theme_stylebox_override("panel", _flat(Color(0.063, 0.063, 0.078, 0.9), 16, 12))
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.anchor_top = 1.0
	toast_box.anchor_bottom = 1.0
	toast_box.offset_left = -176.0
	toast_box.offset_right = 176.0
	toast_box.offset_bottom = -58.0
	toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.visible = false
	lbl_toast = _label("", 14)
	lbl_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_toast.custom_minimum_size = Vector2(328, 0)
	toast_box.add_child(lbl_toast)
	hud.add_child(toast_box)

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


func _small(text: String, action: Callable, on := true) -> Button:
	var b := _button(text, false, action)
	b.custom_minimum_size = Vector2(151, 46)
	b.add_theme_font_size_override("font_size", 14)
	b.disabled = not on
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.add_theme_stylebox_override("disabled", _flat(Color(1, 1, 1, 0.04), 18, 12))
	return b


func _menu() -> void:
	state = MENU
	mode = ""
	mods.clear()
	get_tree().paused = false
	_set_world(HUB_RECT)
	p_pos = Vector2(450, 748)
	cam.position = Vector2(450, 450)
	_set_hud(false, false)
	var n := _threat()
	var body := "Las fallas tomaron la placa. Libera cada componente, compra armas entre oleadas y repara averías en la base."
	var extra := n >= 1
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.add_child(_small("Robot: %s" % _hero()["n"], _heroes))
	grid.add_child(_small("Colección y logros", _collection))
	grid.add_child(_small("Sin fin%s" % ((" · oleada %d" % best_fin) if best_fin > 0 else ""), _start_fin, extra))
	grid.add_child(_small("Reto de hoy%s" % (" · hecho" if daily_done == _today() else ""), _day_info, extra))
	grid.add_child(_small("Sonido: sí" if sound_on else "Sonido: no", _toggle_sound))
	grid.add_child(_small("Empezar de cero", _reset, n > 0 or total_chips > 0))
	toast_box.visible = false
	_panel("Sobrecarga", body, [_button("Entrar a la placa" if n == 0 else "Seguir: %d de %d liberados" % [n, COMPS.size()], true, _hub), grid])
	if not extra:
		box.add_child(_text("El modo sin fin y el reto de hoy se abren al liberar un componente.", 12, Color(1, 1, 1, 0.55)))
	box.add_child(_text("Un juego de Tovel · Desarrollado por A.T.", 13, Color(1, 1, 1, 0.5)))


func _day_info() -> void:
	var p := _day_plan()
	var body := "Hoy toca: %s.\nReglas: %s y %s.\n\nEs igual para todos durante el día. Puntos: fichas más el doble de fallas eliminadas." % [p["comp"]["n"], p["a"]["n"], p["b"]["n"]]
	if daily_done == _today():
		body += "\n\nYa lo superaste hoy con %d puntos. Puedes mejorar tu marca." % daily_score
	_panel("Reto de hoy", body, [_button("Jugar el reto", true, _start_day), _button("Volver", false, _menu)])


func _reset() -> void:
	freed.clear()
	perm.clear()
	tasks.clear()
	hero = "tec"
	best_fin = 0
	st.clear()
	daily_done = ""
	carrying = false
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
		_panel("Pausa", ("Microcontrolador · núcleos limpios: %d de %d" % [_clean_count(), NODES.size()]) if comp["id"] == "mcu" else "%s · %s" % [comp["n"], _wave_txt()], [
			_button("Seguir", true, _toggle_pause),
			_button("Volver a la base", false, _hub),
			_sound_button(),
		])


# ───────────────────────── la base ─────────────────────────

func _hub() -> void:
	get_tree().paused = false
	state = HUB
	_set_world(HUB_RECT)
	if comp.is_empty():
		p_pos = Vector2(450, 748)
	else:
		p_pos = comp["pos"] + Vector2(0, float(comp["sz"].y) / 2.0 + 74.0)
	p_z = 0.0
	hint_s = -1
	music.pitch_scale = 1.0
	banner_t = 0.0
	if slow_t > 0.0:
		slow_t = 0.0
		Engine.time_scale = 1.0
	_spawn_tasks()
	_music_sync()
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
			if HZ_TXT.has(id):
				body += "\n\n" + String(HZ_TXT[id])
			if String(c["arma"]) != "":
				var a: Dictionary = ARMAS[c["arma"]]
				body += "\n\nAl liberarlo ganas el arma %s: %s." % [a["n"], String(a["d"]).to_lower()]
			if id == "mcu":
				body += "\n\nPor dentro hay cinco núcleos infectados por un virus. Párate junto a cada uno, abre la laptop y elige la línea de código correcta para limpiarlo."
			else:
				body += "\n\nDespués, las fallas de toda la placa serán más fuertes."
		buttons.append(_button("Entrar", true, _enter_normal.bind(c)))
	buttons.append(_button("Seguir en la base", false, _leave_info.bind(id)))
	_panel(c["n"], body, buttons)


func _leave_info(id: String) -> void:
	hub_gate = id
	state = HUB
	center.visible = false
	_save()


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
	g_dmg = 1.0 + 0.08 * int(perm.get("nuc", 0))
	g_rate = 1.0 + 0.06 * int(perm.get("rlj", 0))
	p_max += 15.0 * int(perm.get("bli", 0))
	p_hp = p_max
	p_speed *= 1.0 + 0.05 * int(perm.get("mot", 0))
	p_magnet *= 1.0 + 0.25 * int(perm.get("rec", 0))
	p_regen = 0.5 * int(perm.get("aut", 0))
	match hero:
		"vel":
			p_speed *= 1.25
			p_max -= 30.0
		"tan":
			p_max += 60.0
			p_speed *= 0.85
			p_fuses += 1
		"ing":
			g_dmg *= 0.9
	if mods.has("half"):
		p_max *= 0.5
	p_hp = p_max
	rare.clear()
	combo = 0
	combo_t = 0.0
	xp = 0
	p_lvl = 1
	lvl_pending = false
	toast_box.visible = false
	_sfx("entra")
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
	mines.clear()
	discs.clear()
	missiles.clear()
	turrets.clear()
	nums.clear()
	ab_cd.clear()
	dash_t = 0.0
	node_clean.clear()
	for n in NODES:
		node_clean.append(false)
	node_gate = -1
	stand_t = 0.0
	boss_out = false
	_resyn()
	_next_wave()
	level_t = 0.0
	if comp["id"] == "mcu":
		p_pos = Vector2(650, 830)
		banner = "Limpia los cinco núcleos"
		banner_t = 2.6


func _next_wave() -> void:
	wave += 1
	wave_t = minf(30.0, 20.0 + wave * 2.0)
	ev_t = rng.randf_range(6.0, 13.0) if comp["id"] != "mcu" else -1.0
	dark_t = 0.0
	spawn_t = 0.6
	p_shield = p_fuses
	p_inv = 1.0
	joy_id = -1
	joy_v = Vector2.ZERO
	state = PLAY
	get_tree().paused = false
	center.visible = false
	_set_hud(true, true)
	banner = "Oleada %d" % wave
	banner_t = 1.8
	music.pitch_scale = 1.0
	if _boss_wave():
		warns.append({"pos": _spawn_point(), "t": 1.3, "k": 5})
		_sfx("jefe")
		banner = String(comp["jefe"])
		banner_t = 2.4
		music.pitch_scale = 1.12


func _end_wave() -> void:
	for d in drops:
		chips += int(d["v"])
	drops.clear()
	enemies.clear()
	bullets.clear()
	ebul.clear()
	warns.clear()
	fx.clear()
	if wave >= WAVES and mode != "fin":
		_finish(true)
		return
	_offer("Oleada %d superada" % wave, "Elige una mejora. Llevas %d fichas." % chips)


## Tienda entre oleadas: las fichas de la partida compran armas y componentes.
## Hasta seis armas a la vez; comprar una que ya llevas la sube de nivel.
func _offer(title: String, _text: String) -> void:
	state = PICK
	_set_hud(false, false)
	shop_title = title
	reroll_n = 0
	_roll()
	_run_shop()


func _price(base: float, per_wave: float) -> int:
	var w := wave if comp["id"] != "mcu" else 1 + _clean_count()
	return int(round((base + per_wave * minf(w, 12.0)) * (1.0 + 0.2 * _th()) * (pow(1.07, wave) if mode == "fin" else 1.0) * (0.8 if hero == "ing" else 1.0) * (0.5 if mods.has("cheap") else 1.0)))


func _roll() -> void:
	offers.clear()
	var arms: Array = []
	for w in wl.keys():
		var lvl := int(wl[w])
		var a: Dictionary = ARMAS[w]
		if lvl == 1:
			arms.append({"id": "w:" + w, "n": String(a["n"]), "c": "Subir a nivel 2", "l": ["+30 % de daño", String(a["d"]) + "."], "p": _price(20.0, 4.0)})
		elif lvl == 2:
			arms.append({"id": "w:" + w, "n": "%s → %s" % [a["n"], a["evo"]], "c": "Evolución", "l": ["+30 % de daño", "Además: %s." % a["e"]], "p": _price(36.0, 5.0)})
	if wl.size() < MAX_ARMS:
		for w in EXTRA_ARMS:
			if not wl.has(w):
				var a: Dictionary = ARMAS[w]
				arms.append({"id": "n:" + w, "n": String(a["n"]), "c": "Arma nueva", "l": WSTATS[w], "p": _price(16.0, 4.0)})
	arms.shuffle()
	for i in mini(2, arms.size()):
		offers.append(arms[i])
	var pool := UPS.duplicate()
	pool.shuffle()
	var i := 0
	while offers.size() < 4:
		var u: Dictionary = pool[i]
		i += 1
		offers.append({"id": String(u["id"]), "n": String(u["n"]), "c": "Componente", "l": [String(u["d"]), String(u["f"])], "p": _price(10.0, 3.0)})
	if rng.randf() < 0.22:
		var rs: Array = []
		for r in RARES:
			if not rare.has(r["id"]):
				rs.append(r)
		if not rs.is_empty():
			var r: Dictionary = rs[rng.randi() % rs.size()]
			offers[offers.size() - 1] = {"id": String(r["id"]), "n": String(r["n"]), "c": "Objeto raro", "l": r["l"], "p": _price(24.0, 5.0), "ic": String(r["ic"])}
	offers.shuffle()
	for o in offers:
		o["sold"] = false


func _reroll_cost() -> int:
	return 3 + 3 * reroll_n


func _run_shop() -> void:
	var wide := get_viewport_rect().size.x >= 800.0
	var cw := 168.0 if wide else 151.0
	var grid := GridContainer.new()
	grid.columns = 4 if wide else 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in offers.size():
		var o: Dictionary = offers[i]
		var sold: bool = o["sold"]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(cw, 204)
		b.disabled = sold or int(o["p"]) > chips
		var base := Color(0.02, 0.02, 0.03) if not sold else Color(0.03, 0.1, 0.07)
		b.add_theme_stylebox_override("normal", _flat(base, 14, 0))
		b.add_theme_stylebox_override("hover", _flat(base.lightened(0.06), 14, 0))
		b.add_theme_stylebox_override("pressed", _flat(Color(0.2, 0.14, 0.03), 14, 0))
		b.add_theme_stylebox_override("disabled", _flat(base, 14, 0))
		b.pressed.connect(_buy_run.bind(i))
		var art := Control.new()
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.draw.connect(_draw_card.bind(art, i))
		b.add_child(art)
		grid.add_child(b)
	var arms := Control.new()
	arms.custom_minimum_size = Vector2(46.0 * MAX_ARMS, 118)
	arms.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arms.draw.connect(_draw_arms.bind(arms))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var rr := _button("Cambiar · %d" % _reroll_cost(), false, _reroll)
	rr.custom_minimum_size = Vector2(118, 50)
	rr.add_theme_font_size_override("font_size", 15)
	rr.disabled = chips < _reroll_cost()
	rr.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.38))
	rr.add_theme_stylebox_override("disabled", _flat(Color(1, 1, 1, 0.04), 18, 12))
	var go_txt := "Seguir"
	if comp["id"] != "mcu":
		go_txt = "Ir contra %s" % comp["jefe"] if ((wave + 1) % 5 == 0 if mode == "fin" else wave + 1 >= WAVES) else "Ir a la oleada %d" % (wave + 1)
	var go := _button(go_txt, true, _shop_go)
	go.custom_minimum_size = Vector2(170, 50)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.add_theme_font_size_override("font_size", 16)
	row.add_child(rr)
	row.add_child(go)
	var where := ("Núcleos limpios: %d de %d" % [_clean_count(), NODES.size()]) if comp["id"] == "mcu" else _wave_txt().capitalize()
	_panel("Tienda", "%s · tienes %d fichas" % [where, chips], [grid, arms, row])


func _buy_run(i: int) -> void:
	var o: Dictionary = offers[i]
	if bool(o["sold"]) or int(o["p"]) > chips:
		_sfx("no")
		return
	if String(o["id"]).begins_with("n:") and wl.size() >= MAX_ARMS:
		_sfx("no")
		return
	chips -= int(o["p"])
	o["sold"] = true
	_sfx("compra")
	_pick(String(o["id"]))
	_run_shop()


func _reroll() -> void:
	if chips < _reroll_cost():
		_sfx("no")
		return
	chips -= _reroll_cost()
	reroll_n += 1
	_sfx("toma")
	_roll()
	_run_shop()


func _shop_go() -> void:
	_sfx("mejora")
	if comp["id"] == "mcu":
		_code_close()
	else:
		_next_wave()


## Aplica lo comprado: arma nueva, subida de nivel o componente.
func _pick(id: String) -> void:
	if id.begins_with("n:"):
		wl[id.substr(2)] = 1
		wt[id.substr(2)] = 0.3
	elif id.begins_with("r:"):
		rare[id] = true
		match id:
			"r:sob":
				g_dmg *= 1.5
				p_max *= 0.6
				p_hp = minf(p_hp, p_max)
			"r:sup":
				g_rate *= 1.4
				p_speed *= 0.85
			"r:tur":
				p_speed *= 1.25
				p_range *= 0.8
	elif id.begins_with("w:"):
		var w := id.substr(2)
		wl[w] = int(wl[w]) + 1
		if int(wl[w]) >= 3:
			st["evo"] = true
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
	_resyn()


func _finish(won: bool) -> void:
	state = END
	_set_hud(false, false)
	total_chips += chips
	_sfx("gana" if won else "pierde")
	var id: String = comp["id"]
	var title := ""
	var body := ""
	var buttons: Array = []
	if mode == "fin":
		var record := wave > best_fin
		best_fin = maxi(best_fin, wave)
		_save()
		_panel("Fin de la racha", "Llegaste a la oleada %d del modo sin fin. %d fichas · %d fallas eliminadas.\n\n%s" % [wave, chips, kills, "¡Nueva mejor marca!" if record else "Mejor marca: oleada %d." % best_fin], [
			_button("Otra vez", true, _start_fin), _button("Volver a la base", false, _hub)])
		return
	if mode == "dia":
		var score := chips + kills * 2
		if won:
			st["dia"] = int(st.get("dia", 0)) + (1 if daily_done != _today() else 0)
			if daily_done != _today() or score > daily_score:
				daily_score = score
			daily_done = _today()
		_save()
		_panel("Reto de hoy superado" if won else "Reto de hoy fallido", "%s\n\nPuntos: %d (fichas más el doble de fallas eliminadas).%s" % [_day_txt(), score, ("\nTu mejor marca de hoy: %d." % daily_score) if daily_done == _today() else ""], [
			_button("Intentar otra vez", true, _start_day), _button("Volver a la base", false, _hub)])
		return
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
		if id == "mcu":
			body = "El virus te sacó con %d de %d núcleos limpios. %d fichas · %d virus eliminados.\n\nNo pierdes lo que ya liberaste." % [_clean_count(), NODES.size(), chips, kills]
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
	sound_on = bool(data.get("sound", true))
	hero = String(data.get("hero", "tec"))
	best_fin = int(data.get("fin", 0))
	daily_done = String(data.get("dia", ""))
	daily_score = int(data.get("dia_p", 0))
	var sd = data.get("st", {})
	if typeof(sd) == TYPE_DICTIONARY:
		st = sd
	var pm = data.get("perm", {})
	if typeof(pm) == TYPE_DICTIONARY:
		for k in pm.keys():
			perm[String(k)] = int(pm[k])


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"freed": freed.keys(), "chips": total_chips, "perm": perm, "sound": sound_on, "hero": hero, "fin": best_fin, "dia": daily_done, "dia_p": daily_score, "st": st}))


# ───────────────────────── sonido ─────────────────────────

## Cada sonido se calcula al abrir el juego: no hay archivos de audio.
func _snd(dur: float, f0: float, f1: float, kind: int, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		ph += lerpf(f0, f1, t) / rate
		var s := 0.0
		match kind:
			0:
				s = sin(ph * TAU)
			1:
				s = 0.6 if fmod(ph, 1.0) < 0.5 else -0.6
			2:
				s = rng.randf_range(-1.0, 1.0)
			_:
				s = absf(fmod(ph, 1.0) * 4.0 - 2.0) - 1.0
		var env := minf(1.0, t * 40.0) * pow(1.0 - t, 1.6)
		data.encode_s16(i * 2, int(clampf(s * env * vol, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func _make_music() -> AudioStreamWAV:
	var rate := 11025
	var step := 0.25
	var notes: Array = [110.0, 164.8, 220.0, 261.6, 329.6, 261.6, 220.0, 164.8, 98.0, 146.8, 196.0, 246.9, 293.7, 246.9, 196.0, 146.8]
	var per := int(step * rate)
	var n := per * notes.size() * 2
	var data := PackedByteArray()
	data.resize(n * 2)
	var pa := 0.0
	var pb := 0.0
	for i in n:
		var k := int(i / per) % notes.size()
		var t := float(i % per) / per
		var f: float = notes[k]
		var bass: float = notes[int(k / 8) * 8] * 0.5
		pa += f * 2.0 / rate
		pb += bass / rate
		var arp := (absf(fmod(pa, 1.0) * 4.0 - 2.0) - 1.0) * pow(1.0 - t, 2.2) * minf(1.0, t * 30.0)
		var s := arp * 0.2 + sin(pb * TAU) * 0.24
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


func _make_sounds() -> void:
	sfx = {
		"tiro": _snd(0.08, 900.0, 420.0, 1, 0.16),
		"arco": _snd(0.16, 1500.0, 300.0, 3, 0.26),
		"laser": _snd(0.22, 260.0, 1300.0, 1, 0.2),
		"baja": _snd(0.1, 320.0, 90.0, 3, 0.3),
		"ficha": _snd(0.07, 1100.0, 1700.0, 0, 0.22),
		"golpe": _snd(0.22, 200.0, 60.0, 2, 0.5),
		"escudo": _snd(0.2, 700.0, 1400.0, 3, 0.3),
		"mejora": _snd(0.32, 440.0, 1320.0, 0, 0.32),
		"gana": _snd(0.7, 392.0, 1568.0, 3, 0.36),
		"pierde": _snd(0.7, 330.0, 70.0, 3, 0.4),
		"jefe": _snd(0.6, 90.0, 55.0, 1, 0.45),
		"suelda": _snd(0.06, 2400.0, 1800.0, 2, 0.14),
		"listo": _snd(0.34, 660.0, 1320.0, 0, 0.34),
		"compra": _snd(0.24, 520.0, 1040.0, 3, 0.32),
		"no": _snd(0.16, 180.0, 140.0, 1, 0.24),
		"entra": _snd(0.3, 180.0, 720.0, 3, 0.3),
		"toma": _snd(0.1, 500.0, 900.0, 0, 0.26),
		"dash": _snd(0.12, 300.0, 1200.0, 3, 0.24),
		"bum": _snd(0.32, 150.0, 40.0, 2, 0.5),
	}
	for i in 8:
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		players.append(pl)
	music = AudioStreamPlayer.new()
	music.stream = _make_music()
	music.volume_db = -9.0
	add_child(music)


func _sfx(key: String, gap := 0.05) -> void:
	if not sound_on:
		return
	if clock - float(sfx_t.get(key, -1.0)) < gap:
		return
	sfx_t[key] = clock
	var pl: AudioStreamPlayer = players[sfx_i]
	sfx_i = (sfx_i + 1) % players.size()
	pl.stream = sfx[key]
	pl.play()


func _music_sync() -> void:
	if sound_on and not music.playing:
		music.play()
	elif not sound_on and music.playing:
		music.stop()


func _sound_button() -> Button:
	return _button("Sonido: activado" if sound_on else "Sonido: apagado", false, _toggle_sound)


func _toggle_sound() -> void:
	sound_on = not sound_on
	_save()
	_music_sync()
	if state == MENU:
		_menu()
	else:
		get_tree().paused = false
		_toggle_pause()


# ───────────────────────── averías y taller ─────────────────────────

func _toast(text: String) -> void:
	lbl_toast.text = text
	toast_t = 6.0
	toast_box.visible = true


func _spawn_tasks() -> void:
	var free: Array = []
	for i in SITES.size():
		if _task_at(i).is_empty():
			free.append(i)
	free.shuffle()
	while tasks.size() < 2 and not free.is_empty():
		tasks.append({"s": free.pop_back(), "p": 0.0})


func _repairs(dt: float, moving: bool) -> void:
	var needs_part := false
	for i in range(tasks.size() - 1, -1, -1):
		var t: Dictionary = tasks[i]
		var s: Dictionary = SITES[int(t["s"])]
		var near := p_pos.distance_to(s["pos"]) < 40.0
		var kind := String(s["t"])
		if kind == "ruta":
			# pasar por los cuatro puntos, en orden, soldando cada tramo
			var idx := int(t.get("i", 0))
			var pts: Array = s["pts"]
			var goal: Vector2 = pts[idx]
			if hint_s != int(t["s"]) and p_pos.distance_to(goal) < 90.0:
				hint_s = int(t["s"])
				_toast("Pista cortada. Pasa por los cuatro puntos en orden para soldarla.")
			if p_pos.distance_to(goal) < 26.0:
				t["i"] = idx + 1
				t["p"] = float(idx + 1) / 4.0
				_sfx("suelda")
				_burst(goal, C_AMBER, 8)
				if idx + 1 >= pts.size():
					_task_done(i)
			continue
		if kind == "quiz":
			var close := p_pos.distance_to(s["pos"]) < 44.0
			if not close:
				quiz_gate = false
			elif not moving and not quiz_gate:
				_quiz("")
				return
			continue
		if kind == "cambiar" and not carrying:
			needs_part = true
		var working := near and not moving and (kind == "soldar" or carrying)
		if near and not working and float(t["p"]) <= 0.0 and hint_s != int(t["s"]):
			hint_s = int(t["s"])
			_toast("%s. %s" % [s["n"], "Quédate quieto para soldar." if kind == "soldar" else ("Quédate quieto para cambiarla." if carrying else "Trae un repuesto de la cinta de abajo.")])
		if working:
			t["p"] = float(t["p"]) + dt / (2.2 if kind == "soldar" else 1.4)
			_sfx("suelda", 0.09)
			if float(t["p"]) >= 1.0:
				tasks.remove_at(i)
				if kind == "cambiar":
					carrying = false
				total_chips += 12
				st["rep"] = int(st.get("rep", 0)) + 1
				_save()
				_sfx("listo")
				_burst(s["pos"], C_OK, 12)
				_toast("Reparado: +12 fichas. %s" % s["f"])
		else:
			t["p"] = maxf(0.0, float(t["p"]) - dt * 0.8)
	if needs_part and TRAY.grow(10.0).has_point(p_pos):
		carrying = true
		_sfx("toma")
		_toast("Llevas un repuesto. Ponlo donde sale humo.")


func _perm_cost(id: String) -> int:
	var lvl := int(perm.get(id, 0))
	return -1 if lvl >= 3 else int([50, 120, 260][lvl])


func _shop() -> void:
	state = INFO
	joy_id = -1
	joy_v = Vector2.ZERO
	var wide := get_viewport_rect().size.x >= 800.0
	var grid := GridContainer.new()
	grid.columns = 3 if wide else 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in PERMS.size():
		var id: String = PERMS[i]["id"]
		var cost := _perm_cost(id)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(168.0 if wide else 151.0, 132)
		b.disabled = cost < 0 or cost > total_chips
		var base := Color(0.02, 0.02, 0.03) if cost >= 0 else Color(0.03, 0.1, 0.07)
		b.add_theme_stylebox_override("normal", _flat(base, 14, 0))
		b.add_theme_stylebox_override("hover", _flat(base.lightened(0.06), 14, 0))
		b.add_theme_stylebox_override("pressed", _flat(Color(0.2, 0.14, 0.03), 14, 0))
		b.add_theme_stylebox_override("disabled", _flat(base, 14, 0))
		b.pressed.connect(_buy.bind(id))
		var art := Control.new()
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.draw.connect(_draw_perm.bind(art, i))
		b.add_child(art)
		grid.add_child(b)
	_panel("Taller", "Mejoras para siempre · tienes %d fichas" % total_chips, [grid, _button("Salir del taller", true, _leave_info.bind("shop"))])


func _buy(id: String) -> void:
	var cost := _perm_cost(id)
	if cost < 0 or cost > total_chips:
		_sfx("no")
		return
	total_chips -= cost
	perm[id] = int(perm.get(id, 0)) + 1
	_save()
	_sfx("compra")
	_shop()


# ───────────────────────── dentro del microcontrolador ─────────────────────────

## Cada cierto tiempo llegan virus; mientras más núcleos limpias, más rápido.
## Devuelve true si la partida terminó en este cuadro.
func _mcu_tick(dt: float, moving: bool) -> bool:
	var clean := _clean_count()
	if clean >= NODES.size():
		if not boss_out:
			boss_out = true
			banner = "Sobrecarga"
			banner_t = 2.4
			music.pitch_scale = 1.12
			warns.append({"pos": _spawn_point(), "t": 1.3, "k": 5})
			_sfx("jefe")
		elif not _boss_alive():
			wave = WAVES
			_end_wave()
			return true
	spawn_t -= dt
	if spawn_t <= 0.0 and enemies.size() < 90:
		spawn_t = maxf(0.45, 1.05 - 0.1 * clean) * (2.0 if boss_out else 1.0)
		for i in 1 + int(clean / 2.0):
			var k := _spawn_kind()
			var at := _spawn_point()
			if k == 3:
				for j in 4:
					warns.append({"pos": at + Vector2.from_angle(rng.randf() * TAU) * 26.0, "t": 0.75, "k": 3})
			else:
				warns.append({"pos": at, "t": 0.75, "k": k})
	# los núcleos son sólidos: el robot los rodea
	var near := -1
	for i in NODES.size():
		var np: Vector2 = NODES[i]["pos"]
		var box := Rect2(np - Vector2(62, 46), Vector2(124, 92))
		if box.has_point(p_pos):
			var d := p_pos - np
			if absf(d.x) / 62.0 > absf(d.y) / 46.0:
				p_pos.x = np.x + 63.0 * signf(d.x)
			else:
				p_pos.y = np.y + 47.0 * signf(d.y)
		if not node_clean[i] and p_pos.distance_to(np) < 125.0:
			near = i
	if near == -1:
		node_gate = -1
		stand_t = 0.0
	elif near != node_gate:
		stand_t = 0.0 if moving else stand_t + dt
		if stand_t > 0.45:
			_code_open(near)
			return true
	return false


func _clean_count() -> int:
	var n := 0
	for c in node_clean:
		if c:
			n += 1
	return n


func _code_open(i: int) -> void:
	state = CODE
	code_node = i
	code_left = 3
	joy_id = -1
	joy_v = Vector2.ZERO
	_set_hud(false, true)
	_sfx("entra")
	_code_ask("")


func _code_ask(lead: String) -> void:
	if code_pool.is_empty():
		code_pool = range(CODE_QS.size())
		code_pool.shuffle()
	var q: Dictionary = CODE_QS[code_pool.pop_back()]
	var opts: Array = []
	var list: Array = q["o"]
	for j in list.size():
		opts.append({"t": list[j], "ok": j == 0})
	opts.shuffle()
	var buttons: Array = []
	for o in opts:
		var b := _button(String(o["t"]), false, _code_answer.bind(bool(o["ok"])))
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", Color("9DFFB0"))
		b.add_theme_color_override("font_hover_color", Color("9DFFB0"))
		b.add_theme_stylebox_override("normal", _flat(Color(0.02, 0.09, 0.05), 12, 12))
		b.add_theme_stylebox_override("hover", _flat(Color(0.04, 0.16, 0.09), 12, 12))
		buttons.append(b)
	buttons.append(_button("Cerrar la laptop", false, _code_close))
	var body := lead + ("\n\n" if lead != "" else "") + "Línea %d de 3. %s" % [4 - code_left, q["q"]]
	_panel("Laptop · %s" % NODES[code_node]["n"], body, buttons)


func _code_answer(ok: bool) -> void:
	if ok:
		code_left -= 1
		_sfx("mejora")
		if code_left > 0:
			_code_ask("Línea correcta: el virus retrocede.")
			return
		node_clean[code_node] = true
		chips += 10
		_sfx("listo")
		var np: Vector2 = NODES[code_node]["pos"]
		_burst(np, C_OK, 24)
		for e in enemies:
			var ep: Vector2 = e["pos"]
			if int(e["k"]) != 5 and ep.distance_to(np) < 280.0:
				e["hp"] = 0.0
		if _clean_count() < NODES.size():
			_offer("%s limpio" % NODES[code_node]["n"], "")
		else:
			_panel("Todos los núcleos limpios", "Ya no le queda dónde esconderse: Sobrecarga sale a pelear.", [_button("Cerrar la laptop", true, _code_close)])
	else:
		_sfx("no")
		p_hp = maxf(1.0, p_hp - 8.0)
		for i in 2:
			warns.append({"pos": p_pos + Vector2.from_angle(rng.randf() * TAU) * 150.0, "t": 0.9, "k": 0})
		_code_ask("Esa línea no era: el virus se copió y perdiste 8 de vida.")


func _code_close() -> void:
	node_gate = code_node
	stand_t = 0.0
	state = PLAY
	p_inv = 1.0
	center.visible = false
	_set_hud(true, true)


func _draw_nodes() -> void:
	var cpu: Vector2 = NODES[2]["pos"]
	for i in NODES.size():
		if i == 2:
			continue
		var np: Vector2 = NODES[i]["pos"]
		var live: bool = node_clean[i]
		var col := Color("2FA36F") if live else Color("5A2030")
		for off in [-8.0, 0.0, 8.0]:
			draw_polyline(PackedVector2Array([np + Vector2(off, 0), Vector2(np.x + off, cpu.y + off), cpu + Vector2(off, off)]), col, 3.0)
		if live:
			draw_circle(_along([np, Vector2(np.x, cpu.y), cpu], fmod(clock * 0.5 + i * 0.2, 1.0)), 4.0, Color("C8FFE0"))
	for i in NODES.size():
		var n: Dictionary = NODES[i]
		var np: Vector2 = n["pos"]
		var live: bool = node_clean[i]
		var top := _box(np, Vector2(120, 88), 22.0, Color("24242E"), Color("111118"))
		for r in 5:
			var ry := top.position.y + 8.0 + r * 15.0
			draw_rect(Rect2(Vector2(top.position.x + 8, ry), Vector2(104, 11)), Color("0E0E14"))
			for l in 7:
				var blink := sin(clock * (5.0 + l) + r * 1.7 + i) > 0.0
				var lc := (C_OK if blink else Color("1E5A3C")) if live else (Color(1, 0.25, 0.25) if blink else Color("5A1E1E"))
				draw_rect(Rect2(Vector2(top.position.x + 13 + l * 8, ry + 4), Vector2(4, 3)), lc)
			draw_rect(Rect2(Vector2(top.position.x + 76, ry + 3), Vector2(30, 5)), Color("2A2A36"))
		if not live:
			# la infección: venas rojas que salen del núcleo
			for v in 6:
				var a := TAU * v / 6.0 + sin(clock + v) * 0.2
				var len := 84.0 + 12.0 * sin(clock * 2.0 + v)
				draw_line(np, np + Vector2.from_angle(a) * len, Color(1, 0.2, 0.3, 0.4), 3.0)
				draw_circle(np + Vector2.from_angle(a) * len, 4.0, Color(1, 0.2, 0.3, 0.7))
			draw_arc(np, 125.0, 0.0, TAU, 48, Color(1, 1, 1, 0.12 + 0.08 * sin(clock * 4.0)), 2.0)
		var title := String(n["n"])
		var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, np + Vector2(-w / 2.0, 66), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		var sub := "Limpio" if live else "Infectado"
		var w2 := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, np + Vector2(-w2 / 2.0, 81), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_OK if live else Color(1, 0.45, 0.45))


# ───────────────────────── habilidades y armas nuevas ─────────────────────────

func _abilities() -> Array:
	var out: Array = []
	if mods.has("noab"):
		return out
	for a in ABS:
		if _threat() >= int(a["need"]):
			out.append(a)
	return out


func _ab_pos(i: int) -> Vector2:
	return Vector2(hud.size.x - 46.0, hud.size.y - 150.0 - i * 82.0)


func _ab_touch(at: Vector2) -> bool:
	var list := _abilities()
	for i in list.size():
		if at.distance_to(_ab_pos(i)) < 34.0:
			_use(String(list[i]["id"]))
			return true
	return false


func _use(id: String) -> void:
	if state != PLAY or float(ab_cd.get(id, 0.0)) > 0.0:
		return
	match id:
		"dash":
			ab_cd[id] = 2.0 if hero == "vel" else 3.0
			dash_t = 0.18
			dash_dir = p_face
			p_inv = maxf(p_inv, 0.4)
			_sfx("dash")
		"emp":
			ab_cd[id] = 12.0
			for e in enemies:
				var ep: Vector2 = e["pos"]
				var d := ep.distance_to(p_pos)
				if d < 200.0:
					_damage(e, 30.0)
					if int(e["k"]) != 5:
						e["pos"] = ep + (ep - p_pos).normalized() * 70.0
						e["slow"] = 1.2
			for i in range(ebul.size() - 1, -1, -1):
				var bp: Vector2 = ebul[i]["pos"]
				if bp.distance_to(p_pos) < 200.0:
					ebul.remove_at(i)
			fx.append({"k": "anillo", "a": p_pos, "t": 0.4, "T": 0.4, "r": 200.0, "col": Color(0.6, 0.85, 1)})
			shake = 0.2
			flash = 0.25
			_sfx("bum")
		"tor":
			ab_cd[id] = 20.0
			turrets.append({"pos": p_pos, "t": 9.0, "cd": 0.0})
			_sfx("toma")


func _boom(at: Vector2, radius: float, dmg: float, col: Color) -> void:
	for e in enemies:
		var ep: Vector2 = e["pos"]
		if ep.distance_to(at) < radius + float(e["r"]):
			_damage(e, dmg)
	fx.append({"k": "anillo", "a": at, "t": 0.3, "T": 0.3, "r": radius, "col": col})
	_burst(at, col, 8)
	_sfx("bum", 0.08)


func _extras(dt: float) -> void:
	for k in ab_cd.keys():
		ab_cd[k] = maxf(0.0, float(ab_cd[k]) - dt)
	var power_m := 1.0 + 0.3 * (int(wl.get("mina", 1)) - 1)
	for i in range(mines.size() - 1, -1, -1):
		var m: Dictionary = mines[i]
		var mp: Vector2 = m["pos"]
		m["t"] = float(m["t"]) - dt
		m["arm"] = float(m["arm"]) - dt
		var hit := false
		if float(m["arm"]) <= 0.0:
			for e in enemies:
				var ep: Vector2 = e["pos"]
				if ep.distance_to(mp) < float(e["r"]) + 14.0:
					hit = true
					break
		if hit:
			_boom(mp, 85.0, 30.0 * power_m, C_AMBER)
			if int(wl.get("mina", 0)) >= 3:
				for j in 6:
					bullets.append({"pos": mp, "v": Vector2.from_angle(TAU * j / 6.0) * 420.0, "t": 0.5, "d": 10.0 * power_m})
		if hit or float(m["t"]) <= 0.0:
			mines.remove_at(i)

	var power_d := 1.0 + 0.3 * (int(wl.get("disco", 1)) - 1)
	for i in range(discs.size() - 1, -1, -1):
		var d: Dictionary = discs[i]
		var dp: Vector2 = d["pos"]
		var dv: Vector2 = d["v"]
		d["t"] = float(d["t"]) + dt
		if float(d["t"]) > 0.55:
			dv = dv.lerp((p_pos - dp).normalized() * 460.0, minf(1.0, dt * 7.0))
			d["v"] = dv
		dp += dv * dt
		d["pos"] = dp
		for e in enemies:
			var ep: Vector2 = e["pos"]
			if float(e.get("dcd", 0.0)) <= 0.0 and ep.distance_to(dp) < float(e["r"]) + 13.0:
				_damage(e, 16.0 * power_d)
				e["dcd"] = 0.25
		if (float(d["t"]) > 0.55 and dp.distance_to(p_pos) < 22.0) or float(d["t"]) > 4.0:
			discs.remove_at(i)
	for e in enemies:
		if e.has("dcd"):
			e["dcd"] = float(e["dcd"]) - dt

	var power_x := 1.0 + 0.3 * (int(wl.get("misil", 1)) - 1)
	for i in range(missiles.size() - 1, -1, -1):
		var m: Dictionary = missiles[i]
		var mp: Vector2 = m["pos"]
		var mv: Vector2 = m["v"]
		m["t"] = float(m["t"]) - dt
		var tgt := _nearest(mp, 420.0)
		if not tgt.is_empty():
			var tp: Vector2 = tgt["pos"]
			mv = mv.lerp((tp - mp).normalized() * 330.0, minf(1.0, dt * 5.0))
		mp += mv * dt
		m["pos"] = mp
		m["v"] = mv
		if sparks.size() < 160 and rng.randf() < 0.6:
			sparks.append({"pos": mp - mv.normalized() * 10.0, "v": Vector2.ZERO, "t": 0.35, "col": Color(0.85, 0.85, 0.9)})
		var hit := false
		for e in enemies:
			var ep: Vector2 = e["pos"]
			if ep.distance_to(mp) < float(e["r"]) + 6.0:
				hit = true
				break
		if hit:
			_boom(mp, 58.0, 20.0 * power_x, Color(1, 0.55, 0.3))
		if hit or float(m["t"]) <= 0.0:
			missiles.remove_at(i)

	for i in range(turrets.size() - 1, -1, -1):
		var t: Dictionary = turrets[i]
		var tp: Vector2 = t["pos"]
		t["t"] = float(t["t"]) - dt
		t["cd"] = float(t["cd"]) - dt
		if float(t["cd"]) <= 0.0:
			var tgt := _nearest(tp, 270.0)
			if not tgt.is_empty():
				t["cd"] = 0.3
				var ep: Vector2 = tgt["pos"]
				t["aim"] = (ep - tp).normalized()
				bullets.append({"pos": tp, "v": (ep - tp).normalized() * 520.0, "t": 0.6, "d": 8.0})
				_sfx("tiro", 0.07)
		if float(t["t"]) <= 0.0:
			turrets.remove_at(i)

	for i in range(nums.size() - 1, -1, -1):
		var n: Dictionary = nums[i]
		var np: Vector2 = n["pos"]
		n["t"] = float(n["t"]) - dt
		n["pos"] = np + Vector2(0, -42.0) * dt
		if float(n["t"]) <= 0.0:
			nums.remove_at(i)


## El suelo de cada componente recuerda cómo es la pieza por dentro.
func _draw_theme() -> void:
	var c := world.get_center()
	match String(comp["id"]):
		"res":
			var bands: Array = [Color("8B4513"), C_INK, Color("D0342C"), C_PAD]
			for j in 4:
				var band: Color = bands[j]
				band.a = 0.2
				draw_rect(Rect2(Vector2(190 + j * 250, world.position.y), Vector2(110, world.size.y)), band)
			draw_string(font, c + Vector2(-150, 40), "10 kΩ", HORIZONTAL_ALIGNMENT_LEFT, -1, 110, Color(1, 1, 1, 0.07))
		"cap":
			for j in 6:
				draw_arc(c, 110.0 + j * 105.0, 0.0, TAU, 72, Color(0.7, 0.8, 1, 0.14), 26.0)
			draw_string(font, c + Vector2(-330, 40), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 150, Color(1, 1, 1, 0.08))
			draw_string(font, c + Vector2(250, 30), "−", HORIZONTAL_ALIGNMENT_LEFT, -1, 150, Color(1, 1, 1, 0.08))
		"dio":
			for row in 6:
				for col in 5:
					var p := Vector2(150 + col * 250 + fmod(clock * 30.0, 250.0), 140 + row * 210)
					if p.x < world.end.x - 60.0:
						draw_polyline(PackedVector2Array([p + Vector2(-34, -44), p + Vector2(20, 0), p + Vector2(-34, 44)]), Color(1, 0.6, 0.7, 0.13), 14.0)
			draw_rect(Rect2(Vector2(1090, world.position.y), Vector2(70, world.size.y)), Color(0.85, 0.85, 0.9, 0.14))
		"tra":
			var names: Array = ["E", "B", "C"]
			for j in 3:
				var x := world.position.x + j * world.size.x / 3.0
				draw_rect(Rect2(Vector2(x, world.position.y), Vector2(world.size.x / 3.0, world.size.y)), Color(1, 1, 1, 0.05 if j == 1 else 0.0))
				if j > 0:
					draw_dashed_line(Vector2(x, world.position.y), Vector2(x, world.end.y), Color(1, 1, 1, 0.2), 3.0, 18.0)
				draw_string(font, Vector2(x + world.size.x / 6.0 - 60.0, c.y + 70.0), String(names[j]), HORIZONTAL_ALIGNMENT_LEFT, -1, 200, Color(1, 1, 1, 0.07))


func _draw_extras() -> void:
	for m in mines:
		var mp: Vector2 = m["pos"]
		var armed := float(m["arm"]) <= 0.0
		draw_circle(mp, 9.0, C_INK)
		draw_arc(mp, 9.0, 0.0, TAU, 16, C_AMBER, 2.0)
		draw_circle(mp, 3.5, Color(1, 0.3, 0.3) if (armed and int(clock * 6.0) % 2 == 0) else Color("55555F"))
	for d in discs:
		var dp: Vector2 = d["pos"]
		for j in 8:
			var a := TAU * j / 8.0 + clock * 18.0
			draw_colored_polygon(PackedVector2Array([dp + Vector2.from_angle(a) * 15.0, dp + Vector2.from_angle(a + 0.5) * 9.0, dp + Vector2.from_angle(a - 0.3) * 9.0]), Color("DCE0E6"))
		draw_circle(dp, 10.0, Color("B8BCC4"))
		draw_circle(dp, 3.5, C_INK)
	for m in missiles:
		var mp: Vector2 = m["pos"]
		var mv: Vector2 = m["v"]
		var dir := mv.normalized()
		draw_line(mp - dir * 22.0, mp - dir * 8.0, Color(1, 0.6, 0.2, 0.6), 5.0)
		draw_line(mp - dir * 8.0, mp + dir * 7.0, C_PAPER, 6.0)
		draw_circle(mp + dir * 7.0, 3.5, Color(1, 0.3, 0.3))
	for t in turrets:
		var tp: Vector2 = t["pos"]
		var aim: Vector2 = t.get("aim", Vector2.RIGHT)
		for a in [0.5, 2.6, 4.7]:
			draw_line(tp, tp + Vector2.from_angle(a) * 16.0, Color("8A8E96"), 3.0)
		draw_circle(tp, 10.0, Color("3A3A44"))
		draw_line(tp, tp + aim * 18.0, C_PAPER, 5.0)
		draw_circle(tp, 5.0, C_ORANGE)
		draw_arc(tp, 16.0, -PI / 2.0, -PI / 2.0 + TAU * float(t["t"]) / 9.0, 24, Color(1, 1, 1, 0.5), 2.0)
	for n in nums:
		var np: Vector2 = n["pos"]
		var a := clampf(float(n["t"]) * 3.0, 0.0, 1.0)
		draw_string(font, np, str(int(n["v"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 13 if int(n["v"]) < 25 else 17, Color(1, 0.95, 0.7, a))


func _draw_abilities() -> void:
	var list := _abilities()
	for i in list.size():
		var a: Dictionary = list[i]
		var at := _ab_pos(i)
		var cd := float(ab_cd.get(a["id"], 0.0))
		var ready := cd <= 0.0
		hud.draw_circle(at, 28.0, Color(0.04, 0.04, 0.06, 0.72))
		hud.draw_arc(at, 28.0, 0.0, TAU, 32, C_AMBER if ready else Color(1, 1, 1, 0.25), 2.5)
		if not ready:
			hud.draw_arc(at, 28.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - cd / float(a["cd"])), 32, C_PAPER, 2.5)
		var ink := Color.WHITE if ready else Color(1, 1, 1, 0.4)
		match String(a["id"]):
			"dash":
				for j in 3:
					hud.draw_polyline(PackedVector2Array([at + Vector2(-12 + j * 8, -9), at + Vector2(-3 + j * 8, 0), at + Vector2(-12 + j * 8, 9)]), ink, 3.0)
			"emp":
				hud.draw_arc(at, 7.0, 0.0, TAU, 16, ink, 2.5)
				hud.draw_arc(at, 15.0, 0.0, TAU, 20, ink, 2.0)
			"tor":
				hud.draw_circle(at + Vector2(0, 4), 7.0, ink)
				hud.draw_line(at + Vector2(0, 4), at + Vector2(10, -10), ink, 4.0)
		var w := font.get_string_size(String(a["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		hud.draw_string(font, at + Vector2(-w / 2.0, 43), String(a["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.8))
	# vida del jefe
	for e in enemies:
		if int(e["k"]) == 5:
			var bw := minf(240.0, hud.size.x - 150.0)
			var o := Vector2((hud.size.x - bw) / 2.0, 34.0)
			hud.draw_rect(Rect2(o, Vector2(bw, 8)), Color(0, 0, 0, 0.55))
			hud.draw_rect(Rect2(o, Vector2(bw * clampf(float(e["hp"]) / float(e["max"]), 0.0, 1.0), 8)), Color(1, 0.35, 0.3))
			break


# ───────────────────────── peligros de cada componente ─────────────────────────

func _hot_on(i: int) -> float:
	# 0 apagado · entre 0 y 1 avisando · 1 encendido
	var t := fmod(level_t + i * 0.9, 5.2)
	if t < 2.0:
		return 1.0
	if t > 4.4:
		return (t - 4.4) / 0.8 * 0.99
	return 0.0


func _hazards(dt: float, delta: Vector2) -> void:
	var c := world.get_center()
	match String(comp["id"]):
		"res":
			for i in HOT.size():
				if _hot_on(i) < 1.0:
					continue
				var hp: Vector2 = HOT[i]
				if p_pos.distance_to(hp) < 70.0:
					_hurt(5.0)
					if state != PLAY:
						return
				for e in enemies:
					var ep: Vector2 = e["pos"]
					if ep.distance_to(hp) < 70.0:
						e["hp"] = float(e["hp"]) - 12.0 * dt
		"cap":
			var t := fmod(level_t, 9.0)
			if t > 1.5 and t < 4.6:
				var rad := (t - 1.5) * 380.0
				if absf(p_pos.distance_to(c) - rad) < 16.0:
					_hurt(12.0)
					if state != PLAY:
						return
				for e in enemies:
					var ep: Vector2 = e["pos"]
					if absf(ep.distance_to(c) - rad) < 16.0:
						e["slow"] = 1.0
			if t < dt:
				_sfx("jefe")
		"dio":
			p_pos.x = minf(world.end.x - 18.0, p_pos.x + 42.0 * dt)
			for e in enemies:
				if int(e["k"]) != 5:
					var ep: Vector2 = e["pos"]
					e["pos"] = Vector2(minf(world.end.x - 8.0, ep.x + 30.0 * dt), ep.y)
		"tra":
			var x0 := world.position.x + world.size.x / 3.0
			var x1 := world.position.x + world.size.x * 2.0 / 3.0
			if p_pos.x > x0 and p_pos.x < x1:
				p_pos += delta * 0.35
				p_pos.x = clampf(p_pos.x, world.position.x + 18.0, world.end.x - 18.0)
				p_pos.y = clampf(p_pos.y, world.position.y + 18.0, world.end.y - 18.0)
			for e in enemies:
				var ep: Vector2 = e["pos"]
				if ep.x > x0 and ep.x < x1 and int(e["k"]) != 5:
					e["pos"] = ep + (p_pos - ep).normalized() * float(e["sp"]) * 0.3 * dt


func _draw_hazards() -> void:
	var c := world.get_center()
	match String(comp["id"]):
		"res":
			for i in HOT.size():
				var hp: Vector2 = HOT[i]
				var on := _hot_on(i)
				draw_circle(hp, 70.0, Color(1, 0.35, 0.1, 0.08))
				if on >= 1.0:
					draw_circle(hp, 70.0, Color(1, 0.3, 0.1, 0.32 + 0.08 * sin(clock * 20.0)))
					draw_arc(hp, 70.0, 0.0, TAU, 40, Color(1, 0.75, 0.3), 3.0)
				elif on > 0.0:
					draw_arc(hp, 70.0, 0.0, TAU, 40, Color(1, 0.6, 0.2, 0.4 + 0.5 * absf(sin(clock * 14.0))), 3.0)
					draw_circle(hp, 70.0 * on, Color(1, 0.4, 0.1, 0.14))
				else:
					draw_arc(hp, 70.0, 0.0, TAU, 40, Color(1, 0.6, 0.2, 0.18), 2.0)
		"cap":
			var t := fmod(level_t, 9.0)
			if t < 1.5:
				draw_circle(c, 30.0 + 50.0 * t, Color(0.6, 0.8, 1, 0.12 + 0.2 * absf(sin(clock * 16.0))))
				draw_arc(c, 90.0, 0.0, TAU, 40, Color(0.7, 0.85, 1, 0.7), 3.0)
			elif t < 4.6:
				var rad := (t - 1.5) * 380.0
				draw_arc(c, rad, 0.0, TAU, 96, Color(0.6, 0.85, 1, 0.3), 30.0)
				draw_arc(c, rad, 0.0, TAU, 96, Color(0.9, 0.97, 1), 5.0)
		"tra":
			var x0 := world.position.x + world.size.x / 3.0
			var x1 := world.position.x + world.size.x * 2.0 / 3.0
			for j in 7:
				var y := world.position.y + fmod(clock * 90.0 + j * 190.0, world.size.y)
				draw_line(Vector2(x0 + 30, y), Vector2(x1 - 30, y), Color(1, 1, 1, 0.07), 3.0)


func _draw_perm(ci: Control, i: int) -> void:
	var u: Dictionary = PERMS[i]
	var id: String = u["id"]
	var lvl := int(perm.get(id, 0))
	var cost := _perm_cost(id)
	var poor := cost > total_chips
	ci.draw_rect(Rect2(Vector2(8, 8), Vector2(46, 46)), Color("2A2A36"))
	ci.draw_rect(Rect2(Vector2(8, 8), Vector2(46, 46)), Color(1, 1, 1, 0.25), false, 1.5)
	_icon(ci, id, Vector2(31, 31), 1.05)
	ci.draw_string(font, Vector2(62, 25), "Permanente", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.85, 1))
	for k in 3:
		ci.draw_rect(Rect2(Vector2(62 + k * 11, 34), Vector2(8, 6)), C_OK if k < lvl else Color(1, 1, 1, 0.18))
	ci.draw_string(font, Vector2(9, 74), String(u["n"]), HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 14.0, 15, Color.WHITE)
	ci.draw_string(font, Vector2(9, 92), String(u["d"]), HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 14.0, 12, Color(0.55, 0.95, 0.65))
	if cost < 0:
		ci.draw_string(font, Vector2(9, ci.size.y - 10.0), "Completo", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_OK)
	else:
		_chip_icon(ci, Vector2(18, ci.size.y - 15.0))
		ci.draw_string(font, Vector2(32, ci.size.y - 9.0), str(cost), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.45, 0.45) if poor else Color.WHITE)
		if poor:
			ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color(0.06, 0.06, 0.08, 0.45))


# ───────────────────────── modos, robots, sinergias y eventos ─────────────────────────

## Amenaza que se usa dentro de una partida: la real, la del modo sin fin o la del reto.
func _th() -> int:
	if mode == "fin":
		return mini(4, int(wave / 3.0))
	if mode == "dia":
		return 2
	return _threat()


func _boss_wave() -> bool:
	return wave % 5 == 0 if mode == "fin" else wave == WAVES


func _wave_txt() -> String:
	return "oleada %d" % wave if mode == "fin" else "oleada %d de %d" % [wave, WAVES]


func _hero() -> Dictionary:
	for h in HEROES:
		if h["id"] == hero:
			return h
	return HEROES[0]


func _enter_normal(c: Dictionary) -> void:
	mode = ""
	mods.clear()
	_enter(c)


func _start_fin() -> void:
	mode = "fin"
	mods.clear()
	_enter(FIN)


func _today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


## El reto cambia cada día: un componente y dos reglas, iguales para todos ese día.
func _day_plan() -> Dictionary:
	var d := Time.get_date_dict_from_system()
	var day_n := int(d["year"]) * 372 + int(d["month"]) * 31 + int(d["day"])
	var a := day_n % DAY_MODS.size()
	var b := (a + 1 + (day_n / 5) % (DAY_MODS.size() - 1)) % DAY_MODS.size()
	return {"comp": COMPS[day_n % 4], "a": DAY_MODS[a], "b": DAY_MODS[b]}


func _day_txt() -> String:
	var p := _day_plan()
	return "%s · %s · %s" % [p["comp"]["n"], p["a"]["n"], p["b"]["n"]]


func _start_day() -> void:
	var p := _day_plan()
	mode = "dia"
	mods.clear()
	mods[String(p["a"]["id"])] = true
	mods[String(p["b"]["id"])] = true
	_enter(p["comp"])


## Sinergias: llevar dos o tres armas de la misma familia da un extra.
func _resyn() -> void:
	var n := {"ele": 0, "exp": 0, "mec": 0}
	for w in wl.keys():
		n[String(FAM[w])] = int(n[String(FAM[w])]) + 1
		st_seen("w", w)
	syn_rate = 1.25 if int(n["ele"]) >= 3 else (1.12 if int(n["ele"]) == 2 else 1.0)
	syn_dmg = 1.25 if int(n["exp"]) >= 3 else (1.12 if int(n["exp"]) == 2 else 1.0)
	syn_speed = 1.1 if int(n["mec"]) >= 2 else 1.0
	var parts: Array = []
	if syn_rate > 1.0:
		parts.append("eléctricas +%d %% cadencia" % int(round((syn_rate - 1.0) * 100.0)))
	if syn_dmg > 1.0:
		parts.append("de calor +%d %% daño" % int(round((syn_dmg - 1.0) * 100.0)))
	if syn_speed > 1.0:
		parts.append("mecánicas +10 % velocidad")
	syn_txt = "Sinergias: " + (", ".join(parts) if not parts.is_empty() else "ninguna (junta 2 armas de una familia)")
	if wl.size() >= MAX_ARMS:
		st["six"] = true


func st_seen(group: String, key) -> void:
	var g: Dictionary = st.get(group, {})
	g[str(key)] = true
	st[group] = g


func _xp_need() -> int:
	return 12 + 10 * p_lvl + 2 * p_lvl * p_lvl


func _levelup() -> void:
	lvl_pending = false
	xp -= _xp_need()
	p_lvl += 1
	state = LVLUP
	joy_id = -1
	joy_v = Vector2.ZERO
	_sfx("mejora")
	var pool := MINIS.duplicate()
	pool.shuffle()
	var buttons: Array = []
	for i in 3:
		buttons.append(_button(String(pool[i]["n"]), i == 0, _mini.bind(String(pool[i]["id"]))))
	_panel("Nivel %d" % p_lvl, "Subiste de nivel. Elige un ajuste rápido.", buttons)


func _mini(id: String) -> void:
	match id:
		"m:vid":
			p_max += 10.0
			p_hp += 10.0
		"m:dmg":
			g_dmg *= 1.05
		"m:rat":
			g_rate *= 1.05
		"m:vel":
			p_speed *= 1.04
		"m:alc":
			p_range *= 1.06
	state = PLAY
	p_inv = maxf(p_inv, 0.6)
	center.visible = false


## A mitad de oleada pasa algo: un cofre, una falla dorada que huye o un apagón.
func _event() -> void:
	match rng.randi() % 3:
		0:
			drops.append({"pos": _spawn_point(), "v": 15 + 5 * wave, "c": true, "t": 14.0})
			banner = "¡Cofre!"
		1:
			_add_enemy(0, _spawn_point())
			var g: Dictionary = enemies[enemies.size() - 1]
			g["gold"] = true
			g["life"] = 11.0
			g["hp"] = 55.0 * (1.0 + 0.28 * _th())
			g["max"] = g["hp"]
			g["sp"] = 150.0
			g["r"] = 13.0
			g.erase("el")
			banner = "¡Falla dorada!"
		2:
			dark_t = 6.0
			banner = "Apagón"
	banner_t = 1.8
	_sfx("toma")


# ───────────────────────── robots, colección y averías con juego ─────────────────────────

func _robot_art(ci: CanvasItem, c: Vector2, col: Color, s: float) -> void:
	ci.draw_line(c + Vector2(0, -13) * s, c + Vector2(0, -22) * s, C_PAPER, 2.5 * s)
	ci.draw_circle(c + Vector2(0, -23) * s, 4.0 * s, C_AMBER)
	ci.draw_rect(Rect2(c + Vector2(-15, 10) * s, Vector2(8, 6) * s), C_INK)
	ci.draw_rect(Rect2(c + Vector2(7, 10) * s, Vector2(8, 6) * s), C_INK)
	ci.draw_rect(Rect2(c + Vector2(-13, -13) * s, Vector2(26, 26) * s), col)
	ci.draw_rect(Rect2(c + Vector2(-9, -8) * s, Vector2(18, 10) * s), C_INK)
	ci.draw_rect(Rect2(c + Vector2(-6, -5) * s, Vector2(4, 4) * s), C_PAPER)
	ci.draw_rect(Rect2(c + Vector2(2, -5) * s, Vector2(4, 4) * s), C_PAPER)


func _heroes() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in HEROES.size():
		var h: Dictionary = HEROES[i]
		var open := _threat() >= int(h["need"])
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(151, 150)
		b.disabled = not open
		var base := Color(0.2, 0.14, 0.03) if h["id"] == hero else Color(0.02, 0.02, 0.03)
		b.add_theme_stylebox_override("normal", _flat(base, 14, 0))
		b.add_theme_stylebox_override("hover", _flat(base.lightened(0.06), 14, 0))
		b.add_theme_stylebox_override("pressed", _flat(Color(0.2, 0.14, 0.03), 14, 0))
		b.add_theme_stylebox_override("disabled", _flat(base, 14, 0))
		b.pressed.connect(_pick_hero.bind(String(h["id"])))
		var art := Control.new()
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.draw.connect(_draw_hero.bind(art, i))
		b.add_child(art)
		grid.add_child(b)
	_panel("Elige tu robot", "Cada uno juega distinto. Se abren al liberar componentes.", [grid, _button("Volver", true, _menu)])


func _draw_hero(ci: Control, i: int) -> void:
	var h: Dictionary = HEROES[i]
	var open := _threat() >= int(h["need"])
	_robot_art(ci, Vector2(34, 40), Color(String(h["col"])) if open else Color("44444F"), 1.0)
	ci.draw_string(font, Vector2(62, 34), String(h["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE if open else Color(1, 1, 1, 0.5))
	if h["id"] == hero:
		ci.draw_string(font, Vector2(62, 52), "En uso", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_AMBER)
	var txt := String(h["d"]) if open else "Libera %d componente%s para usarlo." % [int(h["need"]), "" if int(h["need"]) == 1 else "s"]
	ci.draw_multiline_string(font, Vector2(9, 84), txt, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 18.0, 12, 4, Color(1, 1, 1, 0.75 if open else 0.45))


func _pick_hero(id: String) -> void:
	hero = id
	_save()
	_sfx("compra")
	_heroes()


func _achievements() -> Array:
	var seen_j: Dictionary = st.get("j", {})
	return [
		["Primera liberación", _threat() >= 1],
		["Placa a salvo", freed.has("mcu")],
		["Racha de 25 bajas", int(st.get("combo", 0)) >= 25],
		["Seis armas a la vez", bool(st.get("six", false))],
		["Primera evolución", bool(st.get("evo", false))],
		["Oleada 10 del modo sin fin", best_fin >= 10],
		["Diez averías reparadas", int(st.get("rep", 0)) >= 10],
		["Un reto del día superado", int(st.get("dia", 0)) >= 1],
		["Vencer a los cinco jefes", seen_j.size() >= 5],
	]


func _collection() -> void:
	var art := Control.new()
	art.custom_minimum_size = Vector2(312, 412)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_collection.bind(art))
	_panel("Colección y logros", "", [art, _button("Volver", true, _menu)])


func _draw_collection(ci: Control) -> void:
	var seen_w: Dictionary = st.get("w", {})
	var seen_k: Dictionary = st.get("k", {})
	ci.draw_string(font, Vector2(0, 14), "Armas usadas: %d de %d" % [seen_w.size(), ARMAS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.75))
	var x := 0.0
	for w in ARMAS.keys():
		var r := Rect2(Vector2(x, 22), Vector2(35, 35))
		ci.draw_rect(r, Color("2A2A36"))
		if seen_w.has(w):
			_icon(ci, w, r.get_center(), 0.75)
		else:
			ci.draw_string(font, r.get_center() + Vector2(-4, 6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.3))
		x += 39.5
	ci.draw_string(font, Vector2(0, 80), "Fallas vistas: %d de %d" % [seen_k.size(), KINDS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.75))
	x = 0.0
	for k in KINDS.size():
		var c := Vector2(x + 17.0, 106)
		var col: Color = KINDS[k]["col"]
		ci.draw_circle(c, 14.0, col if seen_k.has(str(k)) else Color("2A2A36"))
		if seen_k.has(str(k)):
			ci.draw_circle(c + Vector2(-4, -1), 2.5, C_INK)
			ci.draw_circle(c + Vector2(4, -1), 2.5, C_INK)
		x += 44.0
	ci.draw_string(font, Vector2(0, 146), "Bajas: %d · mejor racha: %d · averías: %d · sin fin: oleada %d" % [int(st.get("kills", 0)), int(st.get("combo", 0)), int(st.get("rep", 0)), best_fin], HORIZONTAL_ALIGNMENT_LEFT, 312.0, 11, Color(1, 1, 1, 0.7))
	var y := 176.0
	for a in _achievements():
		var done: bool = a[1]
		ci.draw_rect(Rect2(Vector2(0, y - 12), Vector2(15, 15)), C_OK if done else Color(1, 1, 1, 0.14))
		if done:
			ci.draw_polyline(PackedVector2Array([Vector2(3, y - 5), Vector2(6.5, y - 1), Vector2(12, y - 9)]), C_INK, 2.2)
		ci.draw_string(font, Vector2(24, y), String(a[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE if done else Color(1, 1, 1, 0.55))
		y += 26.0


## Código de colores de las resistencias: negro 0 … blanco 9.
const BANDS := [Color("101014"), Color("8B4513"), Color("D0342C"), Color("F2852D"), Color("F2D32D"), Color("3FBF4A"), Color("2D6BF2"), Color("9B4DE0"), Color("8A8E96"), Color("F5F5F7")]


func _ohms(v: int) -> String:
	if v >= 1000000:
		return ("%.1f MΩ" % (v / 1000000.0)).replace(".0", "").replace(".", ",")
	if v >= 1000:
		return ("%.1f kΩ" % (v / 1000.0)).replace(".0", "").replace(".", ",")
	return "%d Ω" % v


func _quiz(lead: String) -> void:
	state = INFO
	joy_id = -1
	joy_v = Vector2.ZERO
	quiz = [rng.randi_range(1, 9), rng.randi_range(0, 9), rng.randi_range(0, 4)]
	var good := (int(quiz[0]) * 10 + int(quiz[1])) * int(pow(10, int(quiz[2])))
	var opts: Array = [good, good * 10, (int(quiz[1]) * 10 + int(quiz[0])) * int(pow(10, int(quiz[2])))]
	if int(opts[2]) == good or int(opts[2]) == 0:
		opts[2] = maxi(1, good / 10) if good >= 10 else good * 100
	opts.shuffle()
	var art := Control.new()
	art.custom_minimum_size = Vector2(312, 112)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_quiz.bind(art))
	var buttons: Array = [art]
	for o in opts:
		var b := _button(_ohms(int(o)), false, _quiz_answer.bind(int(o) == good))
		b.custom_minimum_size.y = 44
		buttons.append(b)
	buttons.append(_button("Dejarlo para después", false, _quiz_close))
	_panel("¿De cuánto es?", (lead + "\n\n" if lead != "" else "") + "Las dos primeras bandas son las cifras; la tercera, cuántos ceros se añaden.", buttons)


func _draw_quiz(ci: Control) -> void:
	ci.draw_line(Vector2(20, 30), Vector2(292, 30), Color("B8B8C0"), 4.0)
	ci.draw_rect(Rect2(Vector2(76, 8), Vector2(160, 44)), Color("D9B98A"))
	for j in 3:
		var band: Color = BANDS[int(quiz[j])]
		ci.draw_rect(Rect2(Vector2(98 + j * 34, 8), Vector2(16, 44)), band)
		ci.draw_rect(Rect2(Vector2(98 + j * 34, 8), Vector2(16, 44)), Color(1, 1, 1, 0.35), false, 1.0)
	ci.draw_rect(Rect2(Vector2(206, 8), Vector2(12, 44)), C_PAD)
	for j in 10:
		var sw: Color = BANDS[j]
		ci.draw_rect(Rect2(Vector2(j * 31.2 + 2, 70), Vector2(27, 16)), sw)
		ci.draw_rect(Rect2(Vector2(j * 31.2 + 2, 70), Vector2(27, 16)), Color(1, 1, 1, 0.3), false, 1.0)
		ci.draw_string(font, Vector2(j * 31.2 + 11, 104), str(j), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))


func _quiz_answer(ok: bool) -> void:
	if not ok:
		_sfx("no")
		_quiz("No era ese valor. Prueba con esta otra.")
		return
	for i in tasks.size():
		if String(SITES[int(tasks[i]["s"])]["t"]) == "quiz":
			_task_done(i)
			break
	_quiz_close()


func _quiz_close() -> void:
	quiz_gate = true
	state = HUB
	center.visible = false


func _task_done(i: int) -> void:
	var s: Dictionary = SITES[int(tasks[i]["s"])]
	tasks.remove_at(i)
	total_chips += 12
	st["rep"] = int(st.get("rep", 0)) + 1
	_save()
	_sfx("listo")
	_burst(s["pos"], C_OK, 12)
	_toast("Reparado: +12 fichas. %s" % s["f"])


# ───────────────────────── iconos de la tienda ─────────────────────────

## Dibuja el icono de un arma o de un componente. Todos son propios de Tovel.
func _icon(ci: CanvasItem, id: String, c: Vector2, s: float) -> void:
	var silver := Color("C9CED6")
	match id:
		"chispa":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(3, -17) * s, c + Vector2(-10, 3) * s, c + Vector2(-1, 3) * s, c + Vector2(-5, 17) * s, c + Vector2(10, -4) * s, c + Vector2(1, -4) * s]), C_AMBER)
		"calor":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -17) * s, c + Vector2(11, -2) * s, c + Vector2(10, 9) * s, c + Vector2(0, 16) * s, c + Vector2(-10, 9) * s, c + Vector2(-11, -2) * s, c + Vector2(-4, -6) * s]), C_ORANGE)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4) * s, c + Vector2(5, 6) * s, c + Vector2(0, 13) * s, c + Vector2(-5, 6) * s]), C_AMBER)
		"arco":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-14, 8) * s, c + Vector2(-6, -8) * s, c + Vector2(0, 4) * s, c + Vector2(6, -10) * s, c + Vector2(14, 6) * s]), Color(0.6, 0.85, 1), 3.5 * s)
			ci.draw_circle(c + Vector2(-14, 8) * s, 4.0 * s, silver)
			ci.draw_circle(c + Vector2(14, 6) * s, 4.0 * s, silver)
		"laser":
			ci.draw_rect(Rect2(c + Vector2(-16, -7) * s, Vector2(13, 14) * s), Color("44444F"))
			ci.draw_rect(Rect2(c + Vector2(-3, -4) * s, Vector2(5, 8) * s), silver)
			ci.draw_line(c + Vector2(2, 0) * s, c + Vector2(17, 0) * s, Color(1, 0.3, 0.3, 0.5), 8.0 * s)
			ci.draw_line(c + Vector2(2, 0) * s, c + Vector2(17, 0) * s, Color(1, 0.92, 0.92), 3.0 * s)
		"dron":
			for q in [Vector2(-11, -11), Vector2(11, -11), Vector2(-11, 11), Vector2(11, 11)]:
				var qv: Vector2 = q
				ci.draw_line(c, c + qv * s, Color("8A8E96"), 3.0 * s)
				ci.draw_circle(c + qv * s, 5.5 * s, Color(1, 1, 1, 0.35))
				ci.draw_circle(c + qv * s, 2.0 * s, C_PAPER)
			ci.draw_circle(c, 7.0 * s, C_PAPER)
			ci.draw_circle(c, 3.5 * s, Color("6C5CE7"))
		"mina":
			for i in 8:
				ci.draw_line(c, c + Vector2.from_angle(TAU * i / 8.0) * 16.0 * s, Color("8A8E96"), 3.0 * s)
			ci.draw_circle(c, 11.0 * s, Color("2A2A36"))
			ci.draw_arc(c, 11.0 * s, 0.0, TAU, 20, C_AMBER, 2.0 * s)
			ci.draw_circle(c, 4.0 * s, Color(1, 0.3, 0.3))
		"disco":
			for i in 10:
				var a := TAU * i / 10.0
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * 17.0 * s, c + Vector2.from_angle(a + 0.42) * 11.0 * s, c + Vector2.from_angle(a - 0.2) * 11.0 * s]), Color("DCE0E6"))
			ci.draw_circle(c, 12.0 * s, Color("B8BCC4"))
			ci.draw_circle(c, 4.0 * s, C_INK)
		"misil":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(15, -15) * s, c + Vector2(4, -10) * s, c + Vector2(-10, 4) * s, c + Vector2(-4, 10) * s, c + Vector2(10, -4) * s]), C_PAPER)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(15, -15) * s, c + Vector2(6, -12) * s, c + Vector2(12, -6) * s]), Color(1, 0.3, 0.3))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 4) * s, c + Vector2(-16, 6) * s, c + Vector2(-6, 16) * s, c + Vector2(-4, 10) * s]), Color("8A8E96"))
			ci.draw_circle(c + Vector2(-12, 12) * s, 4.0 * s, C_AMBER)
		"res":
			ci.draw_line(c + Vector2(-18, 0) * s, c + Vector2(18, 0) * s, silver, 2.5 * s)
			ci.draw_rect(Rect2(c + Vector2(-12, -7) * s, Vector2(24, 14) * s), Color("D9B98A"))
			var bands: Array = [Color("8B4513"), C_INK, Color("D0342C"), C_PAD]
			for j in 4:
				var band: Color = bands[j]
				ci.draw_rect(Rect2(c + Vector2(-9 + j * 5.5, -7) * s, Vector2(3, 14) * s), band)
		"cri":
			ci.draw_line(c + Vector2(-5, 6) * s, c + Vector2(-5, 17) * s, silver, 2.5 * s)
			ci.draw_line(c + Vector2(5, 6) * s, c + Vector2(5, 17) * s, silver, 2.5 * s)
			ci.draw_rect(Rect2(c + Vector2(-12, -12) * s, Vector2(24, 20) * s), silver)
			ci.draw_rect(Rect2(c + Vector2(-9, -9) * s, Vector2(18, 14) * s), Color("E8ECF2"))
			ci.draw_line(c + Vector2(-6, -2) * s, c + Vector2(6, -2) * s, Color("8A8E96"), 2.0 * s)
		"bob":
			ci.draw_line(c + Vector2(-18, 6) * s, c + Vector2(18, 6) * s, silver, 2.5 * s)
			for j in 4:
				ci.draw_arc(c + Vector2(-10.5 + j * 7.0, 4) * s, 5.0 * s, PI, TAU, 12, Color("D98A2B"), 3.5 * s)
		"amp":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -14) * s, c + Vector2(14, 0) * s, c + Vector2(-11, 14) * s]), C_PAPER)
			ci.draw_line(c + Vector2(-18, -6) * s, c + Vector2(-11, -6) * s, silver, 2.5 * s)
			ci.draw_line(c + Vector2(-18, 6) * s, c + Vector2(-11, 6) * s, silver, 2.5 * s)
			ci.draw_line(c + Vector2(-7, -6) * s, c + Vector2(-2, -6) * s, C_INK, 2.0 * s)
			ci.draw_line(c + Vector2(-4.5, -8.5) * s, c + Vector2(-4.5, -3.5) * s, C_INK, 2.0 * s)
			ci.draw_line(c + Vector2(-7, 6) * s, c + Vector2(-2, 6) * s, C_INK, 2.0 * s)
		"led":
			ci.draw_line(c + Vector2(-4, 6) * s, c + Vector2(-4, 17) * s, silver, 2.5 * s)
			ci.draw_line(c + Vector2(4, 6) * s, c + Vector2(4, 14) * s, silver, 2.5 * s)
			ci.draw_circle(c + Vector2(0, -3) * s, 9.0 * s, Color(1, 0.3, 0.3))
			ci.draw_rect(Rect2(c + Vector2(-9, -3) * s, Vector2(18, 9) * s), Color(1, 0.3, 0.3))
			ci.draw_rect(Rect2(c + Vector2(-11, 5) * s, Vector2(22, 3) * s), Color(0.8, 0.2, 0.2))
			ci.draw_circle(c + Vector2(-3, -6) * s, 2.5 * s, Color(1, 0.8, 0.8))
			for a in [-2.2, -1.57, -0.94]:
				var av: float = a
				ci.draw_line(c + Vector2(0, -3) * s + Vector2.from_angle(av) * 12.0 * s, c + Vector2(0, -3) * s + Vector2.from_angle(av) * 16.0 * s, C_AMBER, 2.0 * s)
		"fus":
			ci.draw_rect(Rect2(c + Vector2(-10, -6) * s, Vector2(20, 12) * s), Color(0.75, 0.85, 0.95, 0.45))
			ci.draw_line(c + Vector2(-10, 0) * s, c + Vector2(10, 0) * s, Color("8A8E96"), 1.5 * s)
			ci.draw_rect(Rect2(c + Vector2(-17, -7) * s, Vector2(8, 14) * s), silver)
			ci.draw_rect(Rect2(c + Vector2(9, -7) * s, Vector2(8, 14) * s), silver)
		"ima":
			ci.draw_arc(c + Vector2(0, -2) * s, 10.0 * s, PI, TAU, 16, Color(0.85, 0.2, 0.2), 7.0 * s)
			ci.draw_rect(Rect2(c + Vector2(-13.5, -2) * s, Vector2(7, 10) * s), Color(0.85, 0.2, 0.2))
			ci.draw_rect(Rect2(c + Vector2(6.5, -2) * s, Vector2(7, 10) * s), Color(0.85, 0.2, 0.2))
			ci.draw_rect(Rect2(c + Vector2(-13.5, 8) * s, Vector2(7, 7) * s), silver)
			ci.draw_rect(Rect2(c + Vector2(6.5, 8) * s, Vector2(7, 7) * s), silver)
		"bat":
			ci.draw_rect(Rect2(c + Vector2(-4, -17) * s, Vector2(8, 5) * s), silver)
			ci.draw_rect(Rect2(c + Vector2(-9, -12) * s, Vector2(18, 28) * s), Color("2A2A36"))
			ci.draw_rect(Rect2(c + Vector2(-9, -12) * s, Vector2(18, 9) * s), C_PAD)
			ci.draw_rect(Rect2(c + Vector2(-5, 2) * s, Vector2(10, 3) * s), C_OK)
			ci.draw_rect(Rect2(c + Vector2(-1.5, -1.5) * s, Vector2(3, 10) * s), C_OK)
		"bli":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16) * s, c + Vector2(13, -10) * s, c + Vector2(12, 4) * s, c + Vector2(0, 16) * s, c + Vector2(-12, 4) * s, c + Vector2(-13, -10) * s]), silver)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11) * s, c + Vector2(8, -7) * s, c + Vector2(8, 2) * s, c + Vector2(0, 10) * s]), Color("8A8E96"))
		"mot":
			for i in 8:
				ci.draw_line(c, c + Vector2.from_angle(TAU * i / 8.0) * 16.0 * s, silver, 5.0 * s)
			ci.draw_circle(c, 11.0 * s, silver)
			ci.draw_circle(c, 5.0 * s, Color("2A2A36"))
		"nuc":
			ci.draw_arc(c, 14.0 * s, 0.0, TAU, 24, Color(0.6, 0.85, 1), 2.0 * s)
			ci.draw_arc(c, 9.0 * s, 0.0, TAU, 20, Color(0.6, 0.85, 1, 0.6), 2.0 * s)
			ci.draw_circle(c, 5.0 * s, C_ORANGE)
			ci.draw_circle(c + Vector2(14, 0) * s, 3.0 * s, C_AMBER)
		"rlj":
			ci.draw_circle(c, 15.0 * s, C_PAPER)
			ci.draw_arc(c, 15.0 * s, 0.0, TAU, 24, Color("8A8E96"), 2.5 * s)
			ci.draw_line(c, c + Vector2(0, -10) * s, C_INK, 2.5 * s)
			ci.draw_line(c, c + Vector2(7, 3) * s, C_INK, 2.5 * s)
		"rec":
			_icon(ci, "ima", c, s)
		"aut":
			ci.draw_circle(c, 15.0 * s, Color(0.25, 0.75, 0.5, 0.25))
			ci.draw_rect(Rect2(c + Vector2(-11, -4) * s, Vector2(22, 8) * s), C_OK)
			ci.draw_rect(Rect2(c + Vector2(-4, -11) * s, Vector2(8, 22) * s), C_OK)
		_:
			ci.draw_circle(c, 10.0 * s, silver)


func _chip_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c - Vector2(8, 2.5), Vector2(16, 5)), C_PAD)
	ci.draw_rect(Rect2(c - Vector2(2.5, 8), Vector2(5, 16)), C_PAD)
	ci.draw_rect(Rect2(c - Vector2(5.5, 5.5), Vector2(11, 11)), C_INK)
	ci.draw_rect(Rect2(c - Vector2(5.5, 5.5), Vector2(11, 11)), C_PAD, false, 1.0)


func _offer_key(id: String) -> String:
	return id.substr(2) if id.contains(":") else id


func _draw_card(ci: Control, i: int) -> void:
	var o: Dictionary = offers[i]
	var id: String = o["id"]
	var sold: bool = o["sold"]
	var poor: bool = int(o["p"]) > chips and not sold
	var w := ci.size.x
	var h := ci.size.y
	var is_rare := id.begins_with("r:")
	var is_arm := id.contains(":") and not is_rare
	var violet := Color("B06CF2")
	ci.draw_rect(Rect2(Vector2(8, 8), Vector2(46, 46)), Color("2A2A36"))
	ci.draw_rect(Rect2(Vector2(8, 8), Vector2(46, 46)), violet if is_rare else (C_AMBER if is_arm else Color(1, 1, 1, 0.25)), false, 1.5)
	if is_rare:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(31, 11), Vector2(51, 31), Vector2(31, 51), Vector2(11, 31)]), Color(0.69, 0.42, 0.95, 0.3))
		_icon(ci, String(o["ic"]), Vector2(31, 31), 0.7)
	else:
		_icon(ci, _offer_key(id), Vector2(31, 31), 1.05)
	ci.draw_string(font, Vector2(62, 25), String(o["c"]), HORIZONTAL_ALIGNMENT_LEFT, w - 66.0, 12, violet if is_rare else (C_AMBER if is_arm else Color(0.75, 0.85, 1)))
	if is_arm:
		ci.draw_string(font, Vector2(62, 54), String(FAM_N[FAM[_offer_key(id)]]), HORIZONTAL_ALIGNMENT_LEFT, w - 66.0, 10, Color(1, 1, 1, 0.5))
	if is_arm:
		var lvl := int(wl.get(_offer_key(id), 0)) + (0 if sold else 1)
		for k in 3:
			ci.draw_rect(Rect2(Vector2(62 + k * 11, 34), Vector2(8, 6)), C_AMBER if k < lvl else Color(1, 1, 1, 0.18))
	ci.draw_multiline_string(font, Vector2(9, 74), String(o["n"]), HORIZONTAL_ALIGNMENT_LEFT, w - 18.0, 15, 2, Color.WHITE)
	var y := 74.0 + 19.0 * font.get_multiline_string_size(String(o["n"]), HORIZONTAL_ALIGNMENT_LEFT, w - 18.0, 15, 2).y / font.get_height(15) + 2.0
	var lines: Array = o["l"]
	for k in lines.size():
		var txt := String(lines[k])
		var col := Color(0.55, 0.95, 0.65) if k == 0 else Color(1, 1, 1, 0.62)
		ci.draw_multiline_string(font, Vector2(9, y), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 18.0, 12, 3, col)
		y += 15.0 * font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, w - 18.0, 12, 3).y / font.get_height(12) + 3.0
	if sold:
		ci.draw_string(font, Vector2(9, h - 11.0), "Comprado", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_OK)
	else:
		_chip_icon(ci, Vector2(18, h - 16.0))
		ci.draw_string(font, Vector2(32, h - 10.0), str(int(o["p"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.45, 0.45) if poor else Color.WHITE)
	if poor:
		ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color(0.06, 0.06, 0.08, 0.45))


func _draw_arms(ci: Control) -> void:
	ci.draw_string(font, Vector2(0, 14), "Armas %d de %d" % [wl.size(), MAX_ARMS], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.75))
	var x := 0.0
	for k in MAX_ARMS:
		var r := Rect2(Vector2(x, 22), Vector2(40, 40))
		ci.draw_rect(r, Color("2A2A36"))
		if k < wl.size():
			var key: String = wl.keys()[k]
			var lvl := int(wl[key])
			ci.draw_rect(r, C_AMBER if lvl >= 3 else Color(1, 1, 1, 0.3), false, 1.5)
			_icon(ci, key, r.get_center() + Vector2(0, -2), 0.85)
			for j in 3:
				ci.draw_rect(Rect2(Vector2(x + 7 + j * 9, 56), Vector2(7, 3)), C_AMBER if j < lvl else Color(1, 1, 1, 0.18))
		else:
			ci.draw_rect(r, Color(1, 1, 1, 0.12), false, 1.5)
		x += 46.0
	var s1 := "Vida %d de %d · Velocidad %d · Alcance %d" % [int(p_hp), int(p_max), int(p_speed), int(p_range)]
	var s2 := "Daño ×%.2f · Cadencia ×%.2f · Escudos %d" % [g_dmg, g_rate, p_fuses]
	ci.draw_string(font, Vector2(0, 82), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7))
	ci.draw_string(font, Vector2(0, 98), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7))
	ci.draw_string(font, Vector2(0, 114), syn_txt, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x, 11, Color(0.75, 0.85, 1))


# ───────────────────────── entrada ─────────────────────────

func _unhandled_input(e: InputEvent) -> void:
	if (state != PLAY and state != HUB) or get_tree().paused:
		return
	if e is InputEventScreenTouch:
		if e.pressed and state == PLAY and _ab_touch(e.position):
			return
		if e.pressed and joy_id == -1:
			joy_id = e.index
			joy_o = e.position
			joy_v = Vector2.ZERO
		elif not e.pressed and e.index == joy_id:
			joy_id = -1
			joy_v = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == joy_id:
		joy_v = ((e.position - joy_o) / 56.0).limit_length(1.0)
	elif e is InputEventKey and e.pressed and not e.echo and state == PLAY and (e.physical_keycode == KEY_SPACE or e.physical_keycode == KEY_E or e.physical_keycode == KEY_Q):
		var want := "dash" if e.physical_keycode == KEY_SPACE else ("emp" if e.physical_keycode == KEY_E else "tor")
		for a in _abilities():
			if String(a["id"]) == want:
				_use(want)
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
	if dash_t > 0.0:
		dash_t -= dt
		p_pos += dash_dir * 880.0 * dt
		p_pos.x = clampf(p_pos.x, world.position.x + 18.0, world.end.x - 18.0)
		p_pos.y = clampf(p_pos.y, world.position.y + 18.0, world.end.y - 18.0)
		return
	if mv.length() > 0.05:
		p_face = mv.normalized()
		p_pos += mv * p_speed * syn_speed * dt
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
	var th := _th()
	var r := rng.randf()
	if th >= 3 and r < 0.09:
		return 6
	if th >= 2 and r < 0.2:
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
	var th := float(_th())
	var hp: float = float(d["hp"]) * (1.0 + 0.28 * th) * (pow(1.2, wave - 1) if mode == "fin" else 1.0 + 0.12 * (wave - 1))
	var r: float = float(d["r"])
	if k == 5:
		hp = float(d["hp"]) * (1.0 + 0.4 * th)
		if mode == "fin":
			hp *= pow(1.2, wave - 5)
		if comp["id"] == "res":
			hp *= 1.25
			r = 54.0
		elif comp["id"] == "mcu":
			hp *= 1.5
	enemies.append({
		"k": k, "pos": at, "hp": hp, "max": hp,
		"sp": float(d["sp"]) * (1.0 + 0.05 * th) * rng.randf_range(0.9, 1.1) * (1.25 if mods.has("fast") else 1.0),
		"r": r, "hit": 0.0, "cd": 0.0, "ph": rng.randf() * TAU, "t": 1.5, "dash": 0.0, "slow": 0.0,
		"dv": Vector2.ZERO, "fuse": 0.0,
	})
	fx.append({"k": "anillo", "a": at, "t": 0.25, "T": 0.25, "r": r * 2.6, "col": Color(1, 0.35, 0.35)})
	# de vez en cuando llega una falla de élite: más grande, más dura y suelta una cura
	if k < 3 and (wave >= 3 or th >= 1.0) and rng.randf() < 0.07:
		var el: Dictionary = enemies[enemies.size() - 1]
		el["el"] = true
		el["hp"] = hp * 3.0
		el["max"] = hp * 3.0
		el["r"] = r * 1.35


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
		_sfx("escudo")
		_burst(p_pos, C_AMBER, 14)
		return
	p_hp -= dmg * (1.0 + 0.06 * _th()) * (1.0 + 0.05 * maxf(0.0, wave - 5.0) if mode == "fin" else 1.0) * (1.1 if rare.has("r:esp") else 1.0)
	hurt_t = 0.35
	_sfx("golpe")
	_burst(p_pos, C_ORANGE, 8)
	if p_hp <= 0.0:
		p_hp = 0.0
		_finish(false)


func _damage(e: Dictionary, dmg: float) -> void:
	e["hp"] = float(e["hp"]) - dmg * g_dmg * syn_dmg
	e["hit"] = 0.1
	if dmg >= 8.0 and nums.size() < 40:
		var ep: Vector2 = e["pos"]
		nums.append({"pos": ep + Vector2(rng.randf_range(-8, 8), -float(e["r"]) - 4.0), "v": dmg * g_dmg * syn_dmg, "t": 0.6})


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
		wt[w] = float(wt[w]) - dt * g_rate * syn_rate
		if float(wt[w]) > 0.0:
			continue
		match w:
			"chispa":
				var t := _nearest(p_pos, p_range)
				if t.is_empty():
					continue
				wt[w] = 1.0 / 2.2
				_sfx("tiro")
				var aim: Vector2 = (t["pos"] - p_pos).normalized()
				fx.append({"k": "fogonazo", "a": p_pos + aim * 16.0, "t": 0.08, "T": 0.08})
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
				_sfx("arco")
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
				_sfx("laser")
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
			"mina":
				wt[w] = 2.3
				if mines.size() < 8:
					mines.append({"pos": p_pos, "t": 14.0, "arm": 0.5})
			"disco":
				var t := _nearest(p_pos, p_range)
				if t.is_empty():
					continue
				wt[w] = 2.6
				var dd: Vector2 = (t["pos"] - p_pos).normalized()
				discs.append({"pos": p_pos, "v": dd * 430.0, "t": 0.0})
				if lvl >= 3:
					discs.append({"pos": p_pos, "v": -dd * 430.0, "t": 0.0})
				_sfx("dash", 0.1)
			"misil":
				var t := _nearest(p_pos, p_range * 1.3)
				if t.is_empty():
					continue
				wt[w] = 1.9
				var md: Vector2 = (t["pos"] - p_pos).normalized()
				var n := 3 if lvl >= 3 else 1
				for s in n:
					missiles.append({"pos": p_pos, "v": md.rotated((float(s) - float(n - 1) / 2.0) * 0.7) * 260.0, "t": 3.0})
				_sfx("laser", 0.1)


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
	if not bool(e.get("ph2", false)) and float(e["hp"]) < float(e["max"]) * 0.5:
		e["ph2"] = true
		e["sp"] = float(e["sp"]) * 1.3
		e["t"] = 0.6
		banner = "¡Fase 2!"
		banner_t = 1.6
		flash = 0.3
		_sfx("jefe")
	var ph2 := bool(e.get("ph2", false))
	if float(e["dash"]) > 0.0:
		e["dash"] = float(e["dash"]) - dt
		var dv: Vector2 = e["dv"]
		return dv * float(e["sp"]) * 5.0
	e["t"] = float(e["t"]) - dt
	var vel := dir * float(e["sp"])
	if float(e["t"]) > 0.0:
		return vel
	var acts: Array = []
	if id == "cap" or id == "mcu" or id == "fin" or (ph2 and id == "res"):
		acts.append("dash")
	if id == "dio" or id == "mcu" or id == "fin":
		acts.append("radial")
	if id == "tra" or id == "mcu" or id == "fin":
		acts.append("cria")
	if acts.is_empty():
		e["t"] = 4.0
		return vel
	var act: String = acts[rng.randi() % acts.size()]
	e["t"] = (2.3 if (id == "mcu" or id == "fin") else 3.0) * (0.6 if ph2 else 1.0)
	var at: Vector2 = e["pos"]
	match act:
		"dash":
			e["dash"] = 0.55
			e["dv"] = dir
			fx.append({"k": "aviso", "a": at, "b": at + dir * 300.0, "t": 0.3})
		"radial":
			var nb := 14 if ph2 else 10
			for i in nb:
				ebul.append({"pos": at, "v": Vector2.from_angle(TAU * i / float(nb) + clock) * 150.0, "t": 4.0, "d": 9.0})
		"cria":
			for i in 3:
				warns.append({"pos": at + Vector2.from_angle(rng.randf() * TAU) * 70.0, "t": 0.5, "k": 0})
	return vel


func _process(dt: float) -> void:
	clock += dt
	banner_t = maxf(0.0, banner_t - dt)
	flash = maxf(0.0, flash - dt * 1.6)
	if slow_t > 0.0:
		# cámara lenta al caer un jefe (se mide en tiempo real)
		slow_t -= dt / maxf(Engine.time_scale, 0.01)
		if slow_t <= 0.0:
			Engine.time_scale = 1.0
	hurt_t = maxf(0.0, hurt_t - dt)
	if get_tree().paused:
		return
	dt = minf(dt, 0.05)
	if toast_t > 0.0:
		toast_t -= dt
		if toast_t <= 0.0:
			toast_box.visible = false
	if state == HUB:
		var before := p_pos
		_move(dt)
		var moving := p_pos.distance_to(before) > 0.5
		cam.position = p_pos
		cam.offset = Vector2.ZERO
		# subir y bajar de las piezas
		var want := 0.0
		var on_id := ""
		for c in COMPS:
			var cp: Vector2 = c["pos"]
			var sz: Vector2 = c["sz"]
			if Rect2(cp - sz / 2.0, sz).grow(3.0).has_point(p_pos):
				want = float(c["h"])
				on_id = c["id"]
				if hub_gate != on_id:
					_info(c)
		if SHOP.has_point(p_pos):
			want = 10.0
			on_id = "shop"
			if hub_gate != on_id:
				_shop()
		elif TRAY.has_point(p_pos):
			want = 3.0
		if on_id == "":
			hub_gate = ""
		p_z = move_toward(p_z, want, dt * 90.0)
		_repairs(dt, moving)
		for i in range(sparks.size() - 1, -1, -1):
			var s: Dictionary = sparks[i]
			var sv: Vector2 = s["v"]
			var sp: Vector2 = s["pos"]
			s["t"] = float(s["t"]) - dt
			s["pos"] = sp + sv * dt
			s["v"] = sv * 0.9
			if float(s["t"]) <= 0.0:
				sparks.remove_at(i)
		lbl_top.text = "La base · amenaza %d" % _threat()
		lbl_chips.text = "%d de %d liberados · %d fichas" % [_threat(), COMPS.size(), total_chips]
		hud.queue_redraw()
		queue_redraw()
		return
	if state != PLAY:
		hud.queue_redraw()
		queue_redraw()
		return

	var was := p_pos
	_move(dt)
	var moved := p_pos.distance_to(was) > 0.5
	level_t += dt
	p_inv = maxf(0.0, p_inv - dt)
	shake = maxf(0.0, shake - dt)
	if p_regen > 0.0:
		p_hp = minf(p_max, p_hp + p_regen * dt)

	if comp["id"] == "mcu":
		if _mcu_tick(dt, moved):
			return
	else:
		# oleada
		wave_t -= dt
		if _boss_wave():
			if wave_t < 18.0 and not _boss_alive():
				_end_wave()
				return
		elif wave_t <= 0.0:
			_end_wave()
			return
		spawn_t -= dt
		if spawn_t <= 0.0 and (_boss_wave() or wave_t > 1.5) and enemies.size() < 110:
			spawn_t = maxf(0.34 if mode != "fin" else maxf(0.14, 0.34 - 0.012 * wave), 0.95 - 0.07 * minf(wave, 8.0) - 0.04 * _th()) * (2.3 if _boss_wave() else 1.0)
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
		elif k == 6:
			# el Chispazo corre hacia ti, se detiene, avisa y estalla
			if float(e["fuse"]) > 0.0:
				e["fuse"] = float(e["fuse"]) - dt
				if float(e["fuse"]) <= 0.0:
					fx.append({"k": "anillo", "a": pos, "t": 0.3, "T": 0.3, "r": 85.0, "col": Color(1, 0.94, 0.4)})
					_sfx("bum", 0.08)
					e["hp"] = 0.0
					if dist < 85.0:
						_hurt(14.0)
						if state != PLAY:
							return
			else:
				vel = dir * float(e["sp"])
				if dist < 62.0:
					e["fuse"] = 0.65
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
		if e.has("gold"):
			vel = -dir * float(e["sp"])
			e["life"] = float(e["life"]) - dt
			if float(e["life"]) <= 0.0:
				e["gone"] = true
				e["hp"] = 0.0
		if float(e["slow"]) > 0.0:
			e["slow"] = float(e["slow"]) - dt
			vel *= 0.65
		pos += vel * dt
		pos.x = clampf(pos.x, world.position.x + 8.0, world.end.x - 8.0)
		pos.y = clampf(pos.y, world.position.y + 8.0, world.end.y - 8.0)
		e["pos"] = pos
		e["hit"] = maxf(0.0, float(e["hit"]) - dt)
		e["cd"] = maxf(0.0, float(e["cd"]) - dt)
		if k != 6 and dist < float(e["r"]) + 13.0 and float(e["cd"]) <= 0.0:
			e["cd"] = 0.5
			if rare.has("r:esp"):
				_damage(e, 12.0)
			_hurt(float(KINDS[k]["dmg"]))
			if state != PLAY:
				return

	_weapons(dt)
	_extras(dt)
	_hazards(dt, p_pos - was)
	if state != PLAY:
		return
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
	dark_t = maxf(0.0, dark_t - dt)
	if ev_t > 0.0 and not _boss_wave():
		ev_t -= dt
		if ev_t <= 0.0:
			_event()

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
					_burst(bp, C_AMBER, 3)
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
			if d.has("h"):
				p_hp = minf(p_max, p_hp + 15.0)
				_sfx("listo")
			else:
				chips += int(d["v"])
				_sfx("listo" if d.has("c") else "ficha", 0.03)
				if d.has("c"):
					_burst(dp, C_PAD, 22)
				if rare.has("r:rec"):
					p_hp = minf(p_max, p_hp + 0.6 * float(d["v"]))
			drops.remove_at(i)
		elif d.has("c"):
			d["t"] = float(d["t"]) - dt
			if float(d["t"]) <= 0.0:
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

	if lvl_pending and state == PLAY:
		_levelup()
	cam.position = p_pos
	cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 22.0
	bar.max_value = p_max
	bar.value = p_hp
	lbl_chips.text = "%d fichas" % chips
	if comp["id"] == "mcu":
		lbl_top.text = "Acaba con Sobrecarga" if boss_out else "Núcleos limpios: %d de %d" % [_clean_count(), NODES.size()]
	elif _boss_wave():
		lbl_top.text = "%s · acaba con %s" % [comp["n"], comp["jefe"]]
	else:
		lbl_top.text = "%s · %s · %d s" % [comp["n"], _wave_txt(), int(ceil(maxf(wave_t, 0.0)))]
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
	if bool(e.get("gone", false)):
		enemies.remove_at(index)
		return
	kills += 1
	combo += 1
	combo_t = 2.6
	st["kills"] = int(st.get("kills", 0)) + 1
	st["combo"] = maxi(int(st.get("combo", 0)), combo)
	st_seen("k", int(e["k"]))
	var val := (25 if e.has("gold") else int(k["val"])) + (2 if combo >= 25 else (1 if combo >= 10 else 0))
	if mods.has("rich"):
		val *= 2
	xp += int(k["val"])
	if xp >= _xp_need():
		lvl_pending = true
	_sfx("baja", 0.04)
	if int(e["k"]) == 5:
		st_seen("j", String(comp["id"]))
		flash = 0.7
		shake = 0.5
		for j in 5:
			fx.append({"k": "anillo", "a": e["pos"], "t": 0.3 + j * 0.12, "T": 0.3 + j * 0.12, "r": 90.0 + j * 60.0, "col": k["col"]})
		if is_equal_approx(Engine.time_scale, 1.0):
			Engine.time_scale = 0.35
			slow_t = 0.8
	_burst(e["pos"], k["col"], 5 if int(e["k"]) != 5 else 30)
	fx.append({"k": "anillo", "a": e["pos"], "t": 0.22, "T": 0.22, "r": float(e["r"]) * 2.4, "col": k["col"]})
	if bool(e.get("el", false)):
		drops.append({"pos": e["pos"] + Vector2(14, 0), "v": 0, "h": true})
	if drops.size() < 220:
		drops.append({"pos": e["pos"], "v": val})
	else:
		chips += val
	enemies.remove_at(index)


# ───────────────────────── dibujo ─────────────────────────

func _draw_board(bg: Color, outside: Color) -> void:
	var half := get_viewport_rect().size / (2.0 * cam.zoom.x) + Vector2(40, 40)
	var c := cam.get_screen_center_position()
	var view := Rect2(c - half, half * 2.0)
	var trace := bg.lightened(0.12)
	draw_rect(world.grow(400.0), outside)
	draw_rect(world, bg)
	if world == HUB_RECT:
		# la base no lleva cuadrícula: sus pistas las dibuja _draw_hub
		draw_rect(world, C_PAD, false, 4.0)
		return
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
	for j in 14:
		var along := fmod(clock * (70.0 + j * 9.0) + j * 211.0, world.size.x)
		var line := world.position.x + 100.0 * float((j * 5) % 12 + 1)
		var q := Vector2(line, world.position.y + along) if j % 2 == 0 else Vector2(world.position.x + along, world.position.y + line - world.position.x)
		if view.has_point(q):
			draw_circle(q, 6.0, Color(trace.r, trace.g, trace.b, 0.5))
			draw_circle(q, 2.5, Color(1, 1, 1, 0.75))


func _draw() -> void:
	if world == HUB_RECT:
		_draw_board(C_BOARD, C_EDGE)
		_draw_hub()
		for s in sparks:
			var scol: Color = s["col"]
			var spos: Vector2 = s["pos"]
			scol.a = clampf(float(s["t"]) * 3.0, 0.0, 1.0)
			draw_rect(Rect2(spos - Vector2(2, 2), Vector2(4, 4)), scol)
		if state != MENU:
			_draw_robot()
		return

	var bg: Color = comp["bg"]
	_draw_board(bg, bg.darkened(0.45))
	_draw_theme()
	_draw_hazards()
	if comp["id"] == "mcu":
		_draw_nodes()
	var hr := _heat_radius()
	if hr > 0.0:
		draw_circle(p_pos, hr, Color(1, 0.45, 0.15, 0.1 + 0.03 * sin(clock * 8.0)))
		draw_arc(p_pos, hr, 0.0, TAU, 40, Color(1, 0.5, 0.2, 0.3), 2.0)
		for j in 10:
			var ha := TAU * j / 10.0 + clock * 1.6
			draw_arc(p_pos, hr, ha, ha + 0.28, 6, Color(1, 0.7, 0.3, 0.9), 3.5)
			draw_arc(p_pos, hr * 0.62, -ha, -ha + 0.2, 5, Color(1, 0.6, 0.2, 0.35), 2.5)

	for w in warns:
		var rr := 9.0 + 5.0 * sin(clock * 18.0)
		draw_arc(w["pos"], rr if int(w["k"]) != 5 else rr * 3.0, 0.0, TAU, 20, Color(1, 0.35, 0.35, 0.8), 2.5)

	for d in drops:
		var dp: Vector2 = d["pos"]
		if d.has("c"):
			draw_circle(dp, 26.0 + 3.0 * sin(clock * 5.0), Color(1, 0.8, 0.2, 0.18))
			draw_rect(Rect2(dp + Vector2(-15, -4), Vector2(30, 16)), Color("8A5A1E"))
			draw_rect(Rect2(dp + Vector2(-16, -12), Vector2(32, 9)), C_PAD)
			draw_rect(Rect2(dp + Vector2(-3, -6), Vector2(6, 8)), C_INK)
			continue
		if d.has("h"):
			draw_circle(dp, 9.0 + sin(clock * 6.0), Color(0.25, 0.75, 0.5, 0.35))
			draw_rect(Rect2(dp - Vector2(6, 2), Vector2(12, 4)), C_OK)
			draw_rect(Rect2(dp - Vector2(2, 6), Vector2(4, 12)), C_OK)
			continue
		dp.y += sin(clock * 5.0 + dp.x * 0.05) * 2.0
		draw_rect(Rect2(dp - Vector2(7, 2), Vector2(14, 4)), C_PAD)
		draw_rect(Rect2(dp - Vector2(5, 5), Vector2(10, 10)), C_INK)
		if int(clock * 3.0 + dp.x * 0.13) % 4 == 0:
			draw_line(dp + Vector2(-9, -8), dp + Vector2(-3, -8), Color(1, 1, 1, 0.8), 1.5)
			draw_line(dp + Vector2(-6, -11), dp + Vector2(-6, -5), Color(1, 1, 1, 0.8), 1.5)

	for e in enemies:
		_draw_bug(e)

	for b in ebul:
		draw_circle(b["pos"], 6.0, Color(1, 0.3, 0.45))
		draw_circle(b["pos"], 3.0, Color.WHITE)

	for b in bullets:
		var bp: Vector2 = b["pos"]
		var bv: Vector2 = b["v"]
		draw_circle(bp, 9.0, Color(1, 0.71, 0.15, 0.16))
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
			"fogonazo":
				var fk := float(f["t"]) / float(f["T"])
				draw_circle(f["a"], 5.0 + 9.0 * fk, Color(1, 0.92, 0.55, 0.85 * fk))
			"anillo":
				var k := 1.0 - float(f["t"]) / float(f["T"])
				var rc: Color = f["col"]
				draw_circle(f["a"], float(f["r"]) * k, Color(rc.r, rc.g, rc.b, 0.22 * (1.0 - k)))
				rc.a = 1.0 - k
				draw_arc(f["a"], float(f["r"]) * k, 0.0, TAU, 40, rc, 4.0)

	for s in sparks:
		var col: Color = s["col"]
		var sp: Vector2 = s["pos"]
		col.a = clampf(float(s["t"]) * 3.0, 0.0, 1.0)
		draw_rect(Rect2(sp - Vector2(2, 2), Vector2(4, 4)), col)

	for q in _drones():
		draw_circle(q, 8.0, C_PAPER)
		draw_circle(q, 4.0, Color("6C5CE7"))

	_draw_extras()
	_draw_robot()
	if dark_t > 0.0:
		draw_arc(p_pos, 1690.0, 0.0, TAU, 72, Color(0, 0, 0, 0.92 * minf(1.0, dark_t)), 3000.0)


## Una caja con volumen: sombra, cara lateral y cara de arriba (desplazada por su altura).
func _box(c: Vector2, size: Vector2, h: float, top: Color, side: Color) -> Rect2:
	draw_rect(Rect2(c - size / 2.0 + Vector2(5, 7), size), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(Vector2(c.x - size.x / 2.0, c.y + size.y / 2.0 - h), Vector2(size.x, h)), side)
	var r := Rect2(c - size / 2.0 - Vector2(0, h), size)
	draw_rect(r, top)
	return r


## Isla de cobre con su gota de estaño.
func _pad(at: Vector2, r := 7.0, dull := false) -> void:
	draw_circle(at, r + 2.5, C_PAD)
	draw_circle(at, r - 0.5, Color("8C8F96") if dull else Color("C9CED6"))
	if not dull:
		draw_circle(at + Vector2(-1.5, -1.5), r * 0.32, Color.WHITE)


## Componente de montaje superficial: dos extremos de estaño y el cuerpo en medio.
func _smd(at: Vector2, body: Color, ref: String) -> void:
	draw_rect(Rect2(at + Vector2(-9, -3), Vector2(22, 12)), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(at + Vector2(-11, -6), Vector2(22, 12)), Color("C9CED6"))
	draw_rect(Rect2(at + Vector2(-6, -6), Vector2(12, 12)), body)
	if ref != "":
		draw_string(font, at + Vector2(-11, -10), ref, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.55))


func _along(pts: Array, t: float) -> Vector2:
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i + 1] - pts[i]).length()
	var want := total * t
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var l := (b - a).length()
		if want <= l:
			return a.lerp(b, want / maxf(l, 0.001))
		want -= l
	return pts[pts.size() - 1]


func _silk(text: String, at: Vector2, size := 10, alpha := 0.6) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, alpha))


func _task_at(site: int) -> Dictionary:
	for t in tasks:
		if int(t["s"]) == site:
			return t
	return {}


func _draw_hub() -> void:
	var mask := C_BOARD
	# agujeros de montaje y contactos del borde
	for q in [Vector2(46, 46), Vector2(854, 46), Vector2(46, 854), Vector2(854, 854)]:
		draw_circle(q, 20.0, C_PAD)
		draw_circle(q, 11.0, C_EDGE)
	for i in 14:
		draw_rect(Rect2(Vector2(300 + i * 22, 872), Vector2(14, 28)), C_PAD)
	_silk("TOVEL · SOBRECARGA · REV 2", Vector2(86, 862), 11, 0.5)

	# pistas: cobre bajo la máscara; las que ya tienen corriente brillan y llevan un pulso
	for tr in TRACES:
		var pts: Array = tr["p"]
		var id := String(tr["c"])
		var live := id == "" or freed.has(id)
		var col := Color("2FA36F") if live else Color("1A5C45")
		draw_polyline(PackedVector2Array(pts), col, 5.0)
		for i in range(1, pts.size() - 1):
			draw_circle(pts[i], 6.0, C_PAD)
			draw_circle(pts[i], 2.5, C_EDGE)
		if live:
			draw_circle(_along(pts, fmod(clock * 0.45 + float(pts.size()) * 0.13, 1.0)), 3.5, Color("C8FFE0"))

	# piezas pequeñas repartidas por la placa
	for d in DECOR:
		_smd(d["p"], Color(d["col"]), d["r"])

	_draw_flex()
	_draw_sites()

	# cinta de repuestos
	draw_rect(Rect2(TRAY.position + Vector2(4, 6), TRAY.size), Color(0, 0, 0, 0.25))
	draw_rect(TRAY, Color("E8DDC0"))
	for i in 9:
		draw_circle(TRAY.position + Vector2(12 + i * 17, 5), 2.0, Color("8A7F66"))
		if i < 6:
			_smd(TRAY.position + Vector2(22 + i * 24, 19), C_INK, "")
	_silk("REPUESTOS", TRAY.position + Vector2(0, -6), 10)

	# taller: conector de programación
	var sh := _box(SHOP.get_center(), SHOP.size, 10.0, Color("1B1B22"), Color("0C0C10"))
	for i in 5:
		for j in 2:
			draw_rect(Rect2(sh.position + Vector2(9 + i * 18, 6 + j * 16), Vector2(8, 8)), C_PAD)
	_silk("J1 · TALLER", SHOP.position + Vector2(0, -16), 10)

	for c in COMPS:
		_draw_comp(c)


func _draw_flex() -> void:
	var broken := not _task_at(0).is_empty()
	var rib := Rect2(123, 420, 34, 162)
	draw_rect(Rect2(rib.position + Vector2(3, 4), rib.size), Color(0, 0, 0, 0.2))
	draw_rect(rib, Color("D98A2B"))
	for i in 5:
		draw_line(Vector2(128 + i * 6, 420), Vector2(128 + i * 6, 582), Color("A8641A"), 2.0)
	if broken:
		draw_polyline(PackedVector2Array([Vector2(123, 497), Vector2(131, 504), Vector2(139, 496), Vector2(148, 505), Vector2(157, 498)]), C_EDGE, 3.0)
	for y in [410.0, 592.0]:
		var r := _box(Vector2(140, y), Vector2(48, 18), 6.0, Color("D8D2C0"), Color("A8A290"))
		draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(42, 5)), Color("3A3A44"))
	_silk("FLEX1", Vector2(164, 424), 10)


func _draw_sites() -> void:
	# puntos de prueba con sus soldaduras
	var cold := not _task_at(1).is_empty()
	var hdr := _box(Vector2(760, 430), Vector2(18, 62), 10.0, Color("1B1B22"), Color("0C0C10"))
	for i in 4:
		draw_rect(Rect2(hdr.position + Vector2(5, 5 + i * 15), Vector2(8, 8)), C_PAD)
		_pad(Vector2(738, 409 + i * 14), 5.0, cold and i == 1)
	_silk("TP1", Vector2(774, 398), 10)
	# resistencia SMD R7
	var burnt := not _task_at(2).is_empty()
	_smd(SITES[2]["pos"], Color("2A1710") if burnt else C_INK, "R7")
	# condensador C9
	var swollen := not _task_at(3).is_empty()
	var cp: Vector2 = SITES[3]["pos"]
	draw_circle(cp + Vector2(4, 6), 15.0, Color(0, 0, 0, 0.25))
	draw_circle(cp, 15.0, Color("1D3F8F"))
	draw_rect(Rect2(cp + Vector2(-15, -12), Vector2(30, 12)), Color("1D3F8F"))
	draw_circle(cp + Vector2(0, -12), 15.0, Color("8A6B4A") if swollen else Color("C9CED6"))
	draw_circle(cp + Vector2(0, -12 - (3.0 if swollen else 0.0)), 9.0 if swollen else 12.0, Color("A8845C") if swollen else Color("DCE0E6"))
	_silk("C9", cp + Vector2(18, -18), 10)

	for t in tasks:
		var s: Dictionary = SITES[int(t["s"])]
		var at: Vector2 = s["pos"]
		if String(s["t"]) == "ruta":
			var pts: Array = s["pts"]
			var done_n := int(t.get("i", 0))
			for j in pts.size():
				var pt: Vector2 = pts[j]
				draw_circle(pt, 9.0, C_BOARD)
				if j < done_n:
					draw_circle(pt, 7.0, Color("C9CED6"))
				else:
					draw_arc(pt, 10.0 + (3.0 * absf(sin(clock * 5.0)) if j == done_n else 0.0), 0.0, TAU, 20, C_AMBER if j == done_n else Color(1, 0.71, 0.15, 0.4), 2.5)
					draw_string(font, pt + Vector2(-4, 5), str(j + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
			continue
		if String(s["t"]) == "quiz":
			draw_line(at + Vector2(-26, 0), at + Vector2(26, 0), Color("B8B8C0"), 3.0)
			draw_rect(Rect2(at + Vector2(-15, -7), Vector2(30, 14)), Color("D9B98A"))
			draw_string(font, at + Vector2(-4, 5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
		# chispas o humo donde está la avería
		if String(s["t"]) == "soldar":
			if int(clock * 9.0) % 3 == 0:
				draw_circle(at + Vector2(rng.randf_range(-8, 8), rng.randf_range(-8, 8)), 2.5, C_AMBER)
		elif String(s["t"]) == "cambiar":
			for i in 3:
				var k := fmod(clock * 0.6 + i * 0.33, 1.0)
				draw_circle(at + Vector2(sin(clock * 2.0 + i) * 5.0, -8.0 - k * 26.0), 4.0 + k * 5.0, Color(0.8, 0.8, 0.8, 0.35 * (1.0 - k)))
		# aviso y avance de la reparación
		var up := at + Vector2(0, -38.0 + sin(clock * 4.0) * 3.0)
		draw_colored_polygon(PackedVector2Array([up + Vector2(0, -10), up + Vector2(9, 0), up + Vector2(0, 10), up + Vector2(-9, 0)]), C_AMBER)
		draw_rect(Rect2(up + Vector2(-1.5, -6), Vector2(3, 7)), C_INK)
		draw_rect(Rect2(up + Vector2(-1.5, 3), Vector2(3, 3)), C_INK)
		var pr := float(t["p"])
		if pr > 0.0:
			draw_arc(at, 24.0, -PI / 2.0, -PI / 2.0 + TAU * pr, 32, C_OK, 4.0)
			draw_line(p_pos - Vector2(0, p_z), at, C_PAPER, 2.0)
			draw_circle(at, 4.0 + 2.0 * sin(clock * 40.0), Color(1, 0.95, 0.7))


func _draw_comp(c: Dictionary) -> void:
	var pos: Vector2 = c["pos"]
	var id: String = c["id"]
	var sz: Vector2 = c["sz"]
	var h: float = c["h"]
	var on := freed.has(id)
	var locked := id == "mcu" and not _mcu_open()
	var top := Rect2()
	draw_rect(Rect2(pos - sz / 2.0 - Vector2(9, 9), sz + Vector2(18, 18)), Color(1, 1, 1, 0.4), false, 1.5)
	match id:
		"res":
			for sx in [-1.0, 1.0]:
				_pad(pos + Vector2(66 * sx, 0))
				draw_line(pos + Vector2(66 * sx, 0), pos + Vector2(44 * sx, -h * 0.6), Color("B8B8C0"), 4.0)
			top = _box(pos, sz, h, Color("D9B98A"), Color("A98A5E"))
			var bands: Array = [Color("8B4513"), C_INK, Color("D0342C"), C_PAD]
			for j in 4:
				var band: Color = bands[j]
				draw_rect(Rect2(top.position + Vector2(12 + j * 17, 0), Vector2(7, sz.y + h)), band)
		"cap":
			_pad(pos + Vector2(-12, 30), 5.0)
			_pad(pos + Vector2(12, 30), 5.0)
			draw_circle(pos + Vector2(6, 8), 35.0, Color(0, 0, 0, 0.28))
			draw_circle(pos, 34.0, Color("16306E"))
			draw_rect(Rect2(pos + Vector2(-34, -h), Vector2(68, h)), Color("1D3F8F"))
			draw_rect(Rect2(pos + Vector2(14, -h), Vector2(12, h)), Color("B8C8F0"))
			draw_circle(pos - Vector2(0, h), 34.0, Color("C9CED6"))
			draw_circle(pos - Vector2(0, h), 29.0, Color("DCE0E6"))
			draw_line(pos + Vector2(-18, -h), pos + Vector2(18, -h), Color("A8ADB6"), 2.0)
			draw_line(pos + Vector2(0, -h - 18), pos + Vector2(0, -h + 18), Color("A8ADB6"), 2.0)
			top = Rect2(pos - Vector2(34, 34 + h), Vector2(68, 68))
		"dio":
			for sx in [-1.0, 1.0]:
				_pad(pos + Vector2(60 * sx, 0))
				draw_line(pos + Vector2(60 * sx, 0), pos + Vector2(38 * sx, -h * 0.6), Color("B8B8C0"), 4.0)
			top = _box(pos, sz, h, Color("1B1B22"), Color("0C0C10"))
			draw_rect(Rect2(top.position + Vector2(sz.x - 20, 0), Vector2(9, sz.y + h)), Color("C8C8D0"))
		"tra":
			for j in 3:
				_pad(pos + Vector2(-16 + j * 16, 46), 5.0)
				draw_line(pos + Vector2(-16 + j * 16, 46), pos + Vector2(-16 + j * 16, 24), Color("B8B8C0"), 4.0)
			var tab := _box(pos + Vector2(0, -20), Vector2(56, 22), h - 3.0, Color("B8BCC4"), Color("8A8E96"))
			draw_circle(tab.get_center(), 6.0, C_EDGE)
			top = _box(pos + Vector2(0, 11), Vector2(56, 40), h, Color("1B1B22"), Color("0C0C10"))
			_silk("TV220", top.position + Vector2(7, 24), 10, 0.45)
		"mcu":
			for j in 8:
				var o := -45.5 + j * 13.0
				draw_rect(Rect2(pos + Vector2(o - 3, -sz.y / 2.0 - 9), Vector2(6, 12)), Color("C9CED6"))
				draw_rect(Rect2(pos + Vector2(o - 3, sz.y / 2.0 - 3), Vector2(6, 12)), Color("C9CED6"))
				draw_rect(Rect2(pos + Vector2(-sz.x / 2.0 - 9, o - 3), Vector2(12, 6)), Color("C9CED6"))
				draw_rect(Rect2(pos + Vector2(sz.x / 2.0 - 3, o - 3), Vector2(12, 6)), Color("C9CED6"))
			top = _box(pos, sz, h, Color("1B1B22"), Color("0C0C10"))
			draw_circle(top.position + Vector2(14, 14), 5.0, Color("3A3A44"))
			_silk("TOVEL", top.position + Vector2(28, 52), 15, 0.5)
			_silk("ATV-32", top.position + Vector2(30, 70), 11, 0.4)
	# tomado: interferencia roja sobre la pieza
	if not on and not locked:
		for i in 3:
			var yy := top.position.y + rng.randf() * top.size.y
			draw_rect(Rect2(Vector2(top.position.x, yy), Vector2(top.size.x * rng.randf_range(0.3, 1.0), 2.0)), Color(1, 0.25, 0.25, 0.55))
	# LED de estado soldado junto a la pieza
	var led := pos + Vector2(sz.x / 2.0 + 24, -sz.y / 2.0 - 4)
	var lc := C_OK if on else (Color("55555F") if locked else Color(1, 0.25, 0.25, 0.55 + 0.45 * sin(clock * 5.0)))
	_smd(led, lc, "")
	if on or not locked:
		draw_circle(led, 13.0, Color(lc.r, lc.g, lc.b, 0.16))
	var ref := String(c["ref"])
	_silk(ref, pos + Vector2(-sz.x / 2.0 - 9, -sz.y / 2.0 - 14 - (h if id != "tra" else 0.0)), 11, 0.7)
	var title := String(c["n"])
	var sub := "Liberado" if on else ("Bloqueado" if locked else "Tomado")
	var base_y := sz.y / 2.0 + (62.0 if id == "tra" else 26.0)
	var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(font, pos + Vector2(-w / 2.0, base_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	var w2 := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(font, pos + Vector2(-w2 / 2.0, base_y + 15), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_OK if on else Color(1, 1, 1, 0.6))


func _draw_bug(e: Dictionary) -> void:
	var pos: Vector2 = e["pos"]
	var r := float(e["r"])
	var k := int(e["k"])
	var col: Color = KINDS[k]["col"]
	if e.has("gold"):
		col = Color("FFD23F")
		draw_circle(pos, r + 9.0 + 2.0 * sin(clock * 9.0), Color(1, 0.82, 0.25, 0.25))
	if float(e["hit"]) > 0.0:
		col = Color.WHITE
	var step := sin(clock * 14.0 + float(e["ph"])) * 0.35
	if k == 5:
		# el jefe: aura que late y corona de púas
		draw_circle(pos, r + 14.0 + 4.0 * sin(clock * 5.0), Color(col.r, col.g, col.b, 0.18))
		for i in 12:
			var ca := TAU * i / 12.0 - clock * 0.6
			draw_colored_polygon(PackedVector2Array([pos + Vector2.from_angle(ca) * (r + 16.0), pos + Vector2.from_angle(ca + 0.16) * (r - 2.0), pos + Vector2.from_angle(ca - 0.16) * (r - 2.0)]), col.lightened(0.25))
	elif bool(e.get("el", false)):
		draw_arc(pos, r + 5.0, 0.0, TAU, 24, C_AMBER, 3.0)
		draw_circle(pos, r + 9.0, Color(1, 0.71, 0.15, 0.14))
	if comp["id"] == "mcu":
		# dentro del microcontrolador las fallas son virus: púas con bolita
		for i in 8:
			var va := TAU * i / 8.0 + clock * 0.8 + float(e["ph"])
			var tip := pos + Vector2.from_angle(va) * (r + 6.0)
			draw_line(pos, tip, col.darkened(0.3), 2.5)
			draw_circle(tip, 2.6, col)
	else:
		for i in 3:
			var a := -0.9 + i * 0.9 + step * (1.0 if i % 2 == 0 else -1.0)
			draw_line(pos, pos + Vector2(cos(a), sin(a)) * (r + 7.0), col.darkened(0.35), 2.5)
			draw_line(pos, pos + Vector2(-cos(a), sin(a)) * (r + 7.0), col.darkened(0.35), 2.5)
	draw_circle(pos, r, col)
	draw_circle(pos, r * 0.62, col.darkened(0.22))
	if k == 4:
		draw_arc(pos, r + 4.0, 0.0, TAU, 16, col, 2.0)
	if k == 6 and float(e["fuse"]) > 0.0:
		draw_circle(pos, 85.0, Color(1, 0.94, 0.4, 0.1))
		draw_arc(pos, 85.0, 0.0, TAU, 32, Color(1, 0.94, 0.4, 0.5 + 0.5 * sin(clock * 30.0)), 2.5)
		draw_circle(pos, r + 3.0, Color.WHITE if int(clock * 18.0) % 2 == 0 else col)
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
	if world == HUB_RECT:
		pos.y -= p_z
	draw_circle(pos + Vector2(0, 15), 13.0, Color(0, 0, 0, 0.25))
	var bob := sin(clock * 6.0) * 1.5
	if dash_t > 0.0 and state == PLAY:
		for g in 3:
			draw_rect(Rect2(pos - dash_dir * (16.0 + g * 14.0) + Vector2(-13, -13), Vector2(26, 26)), Color(1, 0.33, 0.18, 0.3 - g * 0.08))
	# orugas que se mueven al andar
	var tread := fmod(clock * 10.0, 2.0) if (joy_id != -1 or _keys() != Vector2.ZERO) else 0.0
	draw_rect(Rect2(pos + Vector2(-15, 10 + bob), Vector2(8, 6)), C_INK)
	draw_rect(Rect2(pos + Vector2(7, 10 + bob), Vector2(8, 6)), C_INK)
	draw_rect(Rect2(pos + Vector2(-15 + tread * 2.0, 12 + bob), Vector2(3, 2)), Color("55555F"))
	draw_rect(Rect2(pos + Vector2(7 + tread * 2.0, 12 + bob), Vector2(3, 2)), Color("55555F"))
	var body := Rect2(pos + Vector2(-13, -13 + bob), Vector2(26, 26))
	draw_line(pos + Vector2(0, -13 + bob), pos + Vector2(0, -23 + bob), C_PAPER, 2.5)
	draw_circle(pos + Vector2(0, -24 + bob), 8.0 + 2.0 * sin(clock * 7.0), Color(1, 0.71, 0.15, 0.22))
	draw_circle(pos + Vector2(0, -24 + bob), 4.0, C_AMBER)
	var pc := Color(String(_hero()["col"]))
	draw_rect(body, pc)
	draw_rect(Rect2(body.position + Vector2(-3, 7), Vector2(3, 12)), pc.darkened(0.25))
	draw_rect(Rect2(body.position + Vector2(26, 7), Vector2(3, 12)), pc.darkened(0.25))
	var eye := pos + Vector2(p_face.x * 4.0, -3.0 + bob + p_face.y * 3.0)
	draw_rect(Rect2(eye - Vector2(9, 5), Vector2(18, 10)), C_INK)
	draw_rect(Rect2(eye + Vector2(-6, -2), Vector2(4, 4)), C_PAPER)
	draw_rect(Rect2(eye + Vector2(2, -2), Vector2(4, 4)), C_PAPER)
	if state == PLAY and p_shield > 0:
		draw_arc(pos, 24.0, 0.0, TAU, 28, Color(1, 0.71, 0.15, 0.9), 2.5)
	if world == HUB_RECT and carrying:
		_smd(pos + Vector2(0, -38.0 + bob), C_INK, "")
	if state == CODE:
		# la laptop abierta frente al robot
		var lp := pos + Vector2(0, 20)
		draw_rect(Rect2(lp + Vector2(-15, 0), Vector2(30, 9)), Color("8A8E96"))
		draw_rect(Rect2(lp + Vector2(-14, -18), Vector2(28, 18)), Color("2A2A36"))
		draw_rect(Rect2(lp + Vector2(-12, -16), Vector2(24, 14)), Color("0A2A16"))
		for i in 3:
			draw_rect(Rect2(lp + Vector2(-10, -14 + i * 4), Vector2(8.0 + 8.0 * absf(sin(clock * 3.0 + i)), 2)), Color("9DFFB0"))


## Minimapa (arriba a la derecha) y brújula que apunta a la avería o a la falla más cercana.
func _draw_nav() -> void:
	var vs := hud.size
	var side := 86.0
	var o := Vector2(vs.x - side - 14.0, 80.0)
	var k := side / world.size.x
	hud.draw_rect(Rect2(o - Vector2(4, 4), Vector2(side + 8, side + 8)), Color(0.04, 0.04, 0.06, 0.72))
	hud.draw_rect(Rect2(o, Vector2(side, side)), (C_BOARD if world == HUB_RECT else Color(comp["bg"])).lightened(0.06))
	hud.draw_rect(Rect2(o, Vector2(side, side)), C_PAD, false, 1.5)
	var target := Vector2.INF
	var label := ""
	var tcol := C_AMBER
	if world == HUB_RECT:
		for tr in TRACES:
			var pts: Array = tr["p"]
			var mp := PackedVector2Array()
			for q in pts:
				var qv: Vector2 = q
				mp.append(o + qv * k)
			hud.draw_polyline(mp, Color("2FA36F") if (String(tr["c"]) == "" or freed.has(tr["c"])) else Color("1A5C45"), 1.0)
		for c in COMPS:
			var cp: Vector2 = c["pos"]
			var col := C_OK if freed.has(c["id"]) else (Color("77777F") if (c["id"] == "mcu" and not _mcu_open()) else Color(1, 0.3, 0.3))
			hud.draw_rect(Rect2(o + cp * k - Vector2(4, 4), Vector2(8, 8)), col)
		hud.draw_rect(Rect2(o + SHOP.position * k, SHOP.size * k), C_PAD)
		hud.draw_rect(Rect2(o + TRAY.position * k, TRAY.size * k), Color("E8DDC0"))
		var best := INF
		for t in tasks:
			var s: Dictionary = SITES[int(t["s"])]
			var sp: Vector2 = s["pos"]
			var goal := sp
			var name := String(s["n"])
			if String(s["t"]) == "ruta":
				var rp: Array = s["pts"]
				goal = rp[mini(int(t.get("i", 0)), rp.size() - 1)]
			if String(s["t"]) == "cambiar" and not carrying:
				goal = TRAY.get_center()
				name = "Ir por repuesto"
			if int(clock * 3.0) % 2 == 0:
				hud.draw_circle(o + sp * k, 4.0, C_AMBER)
			hud.draw_arc(o + sp * k, 5.5, 0.0, TAU, 12, C_AMBER, 1.0)
			var d := p_pos.distance_to(goal)
			if d < best:
				best = d
				target = goal
				label = name
	else:
		for d in drops:
			var dp: Vector2 = d["pos"]
			hud.draw_rect(Rect2(o + dp * k - Vector2(0.5, 0.5), Vector2(1.5, 1.5)), C_PAD)
		var best := INF
		for e in enemies:
			var ep: Vector2 = e["pos"]
			var boss := int(e["k"]) == 5
			hud.draw_circle(o + ep * k, 4.5 if boss else 1.8, C_AMBER if boss else Color(1, 0.35, 0.35))
			var d := p_pos.distance_to(ep) - (100000.0 if boss else 0.0)
			if d < best:
				best = d
				target = ep
				label = String(comp["jefe"]) if boss else "Falla más cercana"
				tcol = C_AMBER if boss else Color(1, 0.45, 0.45)
		if comp["id"] == "mcu":
			var nbest := INF
			for i in NODES.size():
				var np: Vector2 = NODES[i]["pos"]
				hud.draw_rect(Rect2(o + np * k - Vector2(4, 3), Vector2(8, 6)), C_OK if node_clean[i] else Color(1, 0.3, 0.3))
				if not node_clean[i] and p_pos.distance_to(np) < nbest:
					nbest = p_pos.distance_to(np)
					target = np
					label = "Núcleo infectado"
					tcol = C_AMBER
	hud.draw_circle(o + p_pos * k, 3.5, C_ORANGE)
	hud.draw_arc(o + p_pos * k, 5.0, 0.0, TAU, 12, Color.WHITE, 1.0)
	if target == Vector2.INF:
		return
	# brújula: aguja y distancia bajo el minimapa
	var cc := Vector2(o.x + 20.0, o.y + side + 30.0)
	var dir := (target - p_pos).normalized()
	hud.draw_circle(cc, 18.0, Color(0.04, 0.04, 0.06, 0.72))
	hud.draw_arc(cc, 18.0, 0.0, TAU, 28, Color(1, 1, 1, 0.5), 1.5)
	var side_v := Vector2(-dir.y, dir.x)
	hud.draw_colored_polygon(PackedVector2Array([cc + dir * 15.0, cc - dir * 6.0 + side_v * 6.0, cc - dir * 6.0 - side_v * 6.0]), tcol)
	hud.draw_circle(cc, 2.5, Color.WHITE)
	var cm := int(p_pos.distance_to(target) / 10.0)
	hud.draw_string(font, Vector2(cc.x + 24.0, cc.y - 2.0), "%d cm" % cm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	hud.draw_string(font, Vector2(o.x - 4.0, cc.y + 34.0), label, HORIZONTAL_ALIGNMENT_LEFT, side + 12.0, 11, Color(1, 1, 1, 0.8))
	# flecha junto al robot cuando el objetivo queda fuera de la pantalla
	var sc := cam.zoom.x
	var on_screen := (target - cam.get_screen_center_position()) * sc + vs / 2.0
	if not Rect2(Vector2(20, 20), vs - Vector2(40, 40)).has_point(on_screen):
		var pp := (p_pos - (Vector2(0, p_z) if world == HUB_RECT else Vector2.ZERO) - cam.get_screen_center_position()) * sc + vs / 2.0
		var tip := pp + dir * 46.0
		hud.draw_colored_polygon(PackedVector2Array([tip + dir * 10.0, tip + side_v * 7.0, tip - side_v * 7.0]), tcol)


func _draw_hud() -> void:
	if flash > 0.0:
		hud.draw_rect(Rect2(Vector2.ZERO, hud.size), Color(1, 1, 1, minf(flash, 0.6)))
	if state == PLAY:
		# borde rojo al recibir daño o con poca vida
		var low := p_hp < p_max * 0.3
		var a := maxf(hurt_t / 0.35 * 0.55, (0.18 + 0.14 * sin(clock * 6.0)) if low else 0.0)
		if a > 0.0:
			for k in 4:
				hud.draw_rect(Rect2(Vector2(k * 7, k * 7), hud.size - Vector2(k * 14, k * 14)), Color(1, 0.15, 0.15, a * (1.0 - k * 0.24)), false, 7.0)
		if banner_t > 0.0:
			var ba := clampf(banner_t, 0.0, 1.0)
			var bw := font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			hud.draw_string(font, Vector2((hud.size.x - bw) / 2.0 + 2.0, hud.size.y * 0.3 + 2.0), banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0, 0, 0, 0.5 * ba))
			hud.draw_string(font, Vector2((hud.size.x - bw) / 2.0, hud.size.y * 0.3), banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1, 1, 1, ba))
	if state == PLAY or state == HUB or state == CODE:
		_draw_nav()
	if state == PLAY:
		_draw_abilities()
	if state == PLAY:
		# experiencia bajo la vida y racha de bajas
		hud.draw_rect(Rect2(Vector2(14, 56), Vector2(150, 4)), Color(0, 0, 0, 0.45))
		hud.draw_rect(Rect2(Vector2(14, 56), Vector2(150.0 * clampf(float(xp) / float(_xp_need()), 0.0, 1.0), 4)), Color(0.55, 0.8, 1))
		hud.draw_string(font, Vector2(170, 62), "Nv %d" % p_lvl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.88, 1))
		if combo >= 3:
			var ctxt := "Racha ×%d%s" % [combo, "  +2 fichas" if combo >= 25 else ("  +1 ficha" if combo >= 10 else "")]
			var cw := font.get_string_size(ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var cx := (hud.size.x - cw) / 2.0
			var cy := hud.size.y - 78.0
			hud.draw_string(font, Vector2(cx + 1.0, cy + 1.0), ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0, 0.6))
			hud.draw_string(font, Vector2(cx, cy), ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, C_AMBER if combo >= 10 else Color.WHITE)
			hud.draw_rect(Rect2(Vector2(cx, cy + 5.0), Vector2(cw * clampf(combo_t / 2.6, 0.0, 1.0), 3)), C_AMBER)
	if state == PLAY:
		# armas que llevas, con su nivel
		var y := 96.0
		for w in wl.keys():
			var lvl := int(wl[w])
			var a: Dictionary = ARMAS[w]
			var txt := String(a["evo"]) if lvl >= 3 else "%s %d" % [a["n"], lvl]
			_icon(hud, w, Vector2(24, y - 4.0), 0.5)
			hud.draw_string(font, Vector2(40, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_AMBER if lvl >= 3 else Color(1, 1, 1, 0.75))
			y += 21.0
	if (state != PLAY and state != HUB) or joy_id == -1:
		return
	hud.draw_circle(joy_o, 46.0, Color(1, 1, 1, 0.1))
	hud.draw_arc(joy_o, 46.0, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
	hud.draw_circle(joy_o + joy_v * 46.0, 20.0, Color(1, 1, 1, 0.5))
