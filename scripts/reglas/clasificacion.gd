class_name Clasificacion
extends Node
## Clasificación mundial (documento: «Estadísticas y clasificación mundial»):
## quién se ha pasado el juego más rápido. Una tabla por dificultad y versión.
##
## Servicio: una hoja de Google con un programa de Apps Script publicado como
## aplicación web (herramientas/clasificacion_google.gs). Su dirección está en
## datos/clasificacion.cfg; no hay ninguna clave. El programa solo deja leer y
## añadir marcas, y rechaza los tiempos imposibles.
##
## Sin conexión (o sin servicio configurado) el juego funciona igual: la marca
## se guarda en user:// y se envía la próxima vez que haya conexión. Siempre
## hay además una clasificación local con las marcas de este ordenador.

signal lista(filas: Array, puesto: int, en_linea: bool, peticion: int)
signal enviada(ok: bool)

const RUTA_CFG := "res://datos/clasificacion.cfg"
const RUTA_INSULTOS := "res://datos/apodos_prohibidos.txt"
const RUTA_LOCAL := "user://clasificacion_local.json"
const RUTA_PENDIENTES := "user://clasificacion_pendientes.json"

static var _prohibidas: PackedStringArray = []
## Para las pruebas: filas falsas en vez de pedirlas a internet.
static var filas_falsas: Array = []


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "1.0"))


static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(RUTA_CFG)
	return c


static func configurada() -> bool:
	var c := _cfg()
	return str(c.get_value("servicio", "url", "")) != ""


# ---------------------------------------------------------------------
#  Apodo
# ---------------------------------------------------------------------

static func _normalizar(t: String) -> String:
	t = t.to_lower()
	var cambios := {"á": "a", "à": "a", "ä": "a", "é": "e", "è": "e", "ë": "e", "í": "i", "ï": "i",
		"ó": "o", "ö": "o", "ú": "u", "ü": "u", "ñ": "n", "0": "o", "1": "i", "3": "e", "4": "a",
		"5": "s", "7": "t", "@": "a", "$": "s", "!": "i", "|": "i"}
	var r := ""
	for ch in t:
		ch = cambios.get(ch, ch)
		if (ch >= "a" and ch <= "z"):
			r += ch
	return r


## "" si vale; si no, la clave del texto con el motivo.
static func problema_apodo(apodo: String) -> String:
	var a := apodo.strip_edges()
	if a.length() < 1:
		return "CLASIF_APODO_VACIO"
	if a.length() > Numeros.i("clasificacion", "apodo_maximo"):
		return "CLASIF_APODO_LARGO"
	var re := RegEx.create_from_string("^[A-Za-z0-9 _\\-ÁÉÍÓÚÜÑáéíóúüñ]+$")
	if re.search(a) == null:
		return "CLASIF_APODO_LETRAS"
	if _prohibidas.is_empty():
		var f := FileAccess.open(RUTA_INSULTOS, FileAccess.READ)
		if f:
			for l in f.get_as_text().split("\n"):
				l = l.strip_edges()
				if l != "" and not l.begins_with("#"):
					_prohibidas.append(l)
	var n := _normalizar(a)
	for p in _prohibidas:
		if n.contains(p):
			return "CLASIF_APODO_FEO"
	return ""


# ---------------------------------------------------------------------
#  Local y pendientes
# ---------------------------------------------------------------------

static func _leer(ruta: String) -> Array:
	if not FileAccess.file_exists(ruta):
		return []
	var texto := FileAccess.open(ruta, FileAccess.READ).get_as_text()
	if texto.strip_edges() == "":
		return []
	var j: Variant = JSON.parse_string(texto)
	return j if typeof(j) == TYPE_ARRAY else []


static func _escribir(ruta: String, a: Array) -> void:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(a))


static func marca(apodo: String, tiempo: float, dificultad: String) -> Dictionary:
	return {"apodo": apodo.strip_edges(), "tiempo": int(round(tiempo)), "dificultad": dificultad, "version": version()}


static func guardar_local(m: Dictionary) -> void:
	var a := _leer(RUTA_LOCAL)
	a.append(m)
	_escribir(RUTA_LOCAL, a)


static func filas_locales(dificultad: String) -> Array:
	var r: Array = []
	for m in _leer(RUTA_LOCAL):
		if str(m.get("dificultad", "")) == dificultad and str(m.get("version", "")) == version():
			r.append(m)
	r.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.tiempo) < int(y.tiempo))
	return r


static func pendientes() -> Array:
	return _leer(RUTA_PENDIENTES)


static func anadir_pendiente(m: Dictionary) -> void:
	var a := pendientes()
	a.append(m)
	_escribir(RUTA_PENDIENTES, a)


# ---------------------------------------------------------------------
#  En línea (aplicación web de la hoja de Google)
# ---------------------------------------------------------------------

## Todo va por GET sin cabeceras: así el navegador no pide permiso previo
## (CORS) y la redirección de Google se sigue sin problemas.
func _url(parametros: Dictionary) -> String:
	var partes: PackedStringArray = []
	for k: String in parametros:
		partes.append("%s=%s" % [k, str(parametros[k]).uri_encode()])
	return str(_cfg().get_value("servicio", "url", "")).strip_edges() + "?" + "&".join(partes)


## Devuelve la respuesta en JSON o null si no hubo conexión o vino mal.
func _peticion(parametros: Dictionary) -> Variant:
	var h := HTTPRequest.new()
	h.timeout = Numeros.f("clasificacion", "segundos_espera")
	h.max_redirects = 5
	add_child(h)
	var err := h.request(_url(parametros))
	if err != OK:
		h.queue_free()
		return null
	var r: Array = await h.request_completed
	h.queue_free()
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS or int(r[1]) != 200:
		return null
	var j: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	return j if typeof(j) == TYPE_DICTIONARY else null


## Pide los mejores tiempos de esa dificultad y el puesto de "tiempo" (si >= 0).
## Sin conexión: emite las filas locales y en_linea = false.
func pedir(dificultad: String, tiempo: float = -1.0, peticion: int = 0) -> void:
	var n := Numeros.i("clasificacion", "filas")
	if not filas_falsas.is_empty():
		var ff: Array = filas_falsas.filter(func(m: Dictionary) -> bool: return m.dificultad == dificultad)
		ff.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.tiempo) < int(y.tiempo))
		lista.emit(ff.slice(0, n), _puesto_en(ff, tiempo), true, peticion)
		return
	if not configurada():
		var loc := filas_locales(dificultad)
		lista.emit(loc.slice(0, n), _puesto_en(loc, tiempo), false, peticion)
		return
	var par := {"dificultad": dificultad, "version": version(), "n": n}
	if tiempo >= 0.0:
		par["tiempo"] = int(round(tiempo))
	var j: Variant = await _peticion(par)
	if j == null or not j.get("ok", false):
		var loc := filas_locales(dificultad)
		lista.emit(loc.slice(0, n), _puesto_en(loc, tiempo), false, peticion)
		return
	var filas: Variant = j.get("filas", [])
	if typeof(filas) != TYPE_ARRAY:
		filas = []
	lista.emit(filas, int(j.get("puesto", -1)), true, peticion)


static func _puesto_en(filas: Array, tiempo: float) -> int:
	if tiempo < 0.0:
		return -1
	var p := 1
	for m in filas:
		if int(m.tiempo) < int(round(tiempo)):
			p += 1
	return p


## Envía una marca. Si no se puede, queda pendiente.
func enviar(m: Dictionary) -> void:
	if not configurada():
		anadir_pendiente(m)
		enviada.emit(false)
		return
	var ok := await _enviar_una(m)
	if not ok:
		anadir_pendiente(m)
	enviada.emit(ok)


## true si ya no hay que reintentarla (apuntada, o rechazada por no valer).
func _enviar_una(m: Dictionary) -> bool:
	var par := m.duplicate()
	par["accion"] = "anadir"
	var j: Variant = await _peticion(par)
	if j == null:
		return false
	if j.get("ok", false):
		return true
	if j.get("rechazada", false):
		push_warning("Clasificación: marca rechazada")
		return true  # no se reintenta
	return false  # freno o error: se reintenta más tarde


## Al abrir el juego: manda las marcas que se quedaron sin enviar.
func enviar_pendientes() -> void:
	if not configurada():
		return
	var quedan: Array = []
	for m in pendientes():
		if not await _enviar_una(m):
			quedan.append(m)
	_escribir(RUTA_PENDIENTES, quedan)
