extends Node
## Opciones del jugador (no son números de diseño): se guardan aparte
## en user://ajustes.cfg.

signal cambiados

const RUTA := "user://ajustes.cfg"
const ACCIONES := ["mover_adelante", "mover_atras", "mover_izquierda", "mover_derecha",
	"punetazo_izquierdo", "punetazo_derecho", "concentrar", "comer", "interactuar",
	"inventario", "mapa", "menu", "limpiar_arena"]

var filtro := 3
var movimiento_camara := 1.0  ## 0..1: balanceo, temblores y empujones de cámara
var sensibilidad := 1.0
var volumen_general := 0.9
var volumen_musica := 0.7
var volumen_efectos := 0.9
var volumen_voces := 1.0
## Idiomas de los textos (columnas de idiomas/textos.csv).
const IDIOMAS := ["es", "en", "fr", "de"]
const NOMBRE_IDIOMA := {"es": "Español", "en": "English", "fr": "Français", "de": "Deutsch"}

var idioma_subtitulos := "es"
var idioma_voces := "es"
var colores_alternativos := false
var arena_con_tecla := false  ## Playa: limpiar la arena con una tecla en vez de agitar (mareo)
var teclas := {}  ## acción -> keycode o botón de ratón (negativo)
## Se ha visto el final alguna vez: abre el modo Leyenda (documento: «También
## se abre un modo más difícil, opcional»). Va aquí y no en la partida porque
## empezar una partida nueva la borra.
var leyenda_abierta := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	filtro = Numeros.i("render", "filtro_por_defecto")
	_acciones_por_defecto()
	cargar()
	aplicar()


func _acciones_por_defecto() -> void:
	var def := {
		"mover_adelante": KEY_W, "mover_atras": KEY_S, "mover_izquierda": KEY_A, "mover_derecha": KEY_D,
		"punetazo_izquierdo": -MOUSE_BUTTON_LEFT, "punetazo_derecho": -MOUSE_BUTTON_RIGHT,
		"concentrar": KEY_SHIFT, "comer": KEY_Q, "interactuar": KEY_E,
		"inventario": KEY_TAB, "mapa": KEY_M, "menu": KEY_ESCAPE, "limpiar_arena": KEY_R,
	}
	for a in ACCIONES:
		if not teclas.has(a):
			teclas[a] = def[a]


func aplicar() -> void:
	for a: String in ACCIONES:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.2)
		InputMap.action_erase_events(a)
		var t: int = teclas[a]
		if t < 0 and Entrada.tactil:
			continue  # en el móvil pega el botón de la pantalla, no el dedo
		if t < 0:
			var ev := InputEventMouseButton.new()
			ev.button_index = -t as MouseButton
			InputMap.action_add_event(a, ev)
		else:
			var ev := InputEventKey.new()
			ev.physical_keycode = t as Key
			InputMap.action_add_event(a, ev)
	TranslationServer.set_locale(idioma_subtitulos)
	_volumen("Master", volumen_general)
	_volumen("Musica", volumen_musica)
	_volumen("Efectos", volumen_efectos)
	_volumen("Voces", volumen_voces)
	cambiados.emit()


func _volumen(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))


func nombre_tecla(accion: String) -> String:
	if Entrada.tactil:
		return tr(ControlesTactiles.NOMBRES.get(accion, "TACTIL_JOYSTICK"))
	var t: int = teclas.get(accion, 0)
	if t < 0:
		return {MOUSE_BUTTON_LEFT: tr("TECLA_CLIC_IZQ"), MOUSE_BUTTON_RIGHT: tr("TECLA_CLIC_DER")}.get(-t, tr("TECLA_RATON") % -t)
	return OS.get_keycode_string(t as Key)


func guardar() -> void:
	var c := ConfigFile.new()
	for k in ["filtro", "movimiento_camara", "sensibilidad", "volumen_general", "volumen_musica",
			"volumen_efectos", "volumen_voces", "idioma_subtitulos", "idioma_voces", "colores_alternativos", "arena_con_tecla", "leyenda_abierta"]:
		c.set_value("ajustes", k, get(k))
	c.set_value("ajustes", "teclas", teclas)
	c.save(RUTA)


func cargar() -> void:
	var c := ConfigFile.new()
	if c.load(RUTA) != OK:
		# La primera vez, el idioma del sistema si el juego lo tiene.
		var sis := OS.get_locale_language()
		if sis in IDIOMAS:
			idioma_subtitulos = sis
			idioma_voces = sis
		_idioma_pedido()
		return
	for k in c.get_section_keys("ajustes"):
		if k == "teclas":
			var t: Dictionary = c.get_value("ajustes", k)
			for a in t:
				teclas[a] = t[a]
		else:
			set(k, c.get_value("ajustes", k))
	if not idioma_subtitulos in IDIOMAS:
		idioma_subtitulos = "es"
	_idioma_pedido()


## Para las pruebas: --idioma=fr arranca en ese idioma.
func _idioma_pedido() -> void:
	if not OS.is_debug_build():
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--idioma=") and a.substr(9) in IDIOMAS:
			idioma_subtitulos = a.substr(9)
