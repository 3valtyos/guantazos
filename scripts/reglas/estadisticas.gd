class_name Estadisticas
extends RefCounted
## Estadísticas de la partida (documento: «Estadísticas y clasificación
## mundial»). Se cuentan desde que empieza la partida y se guardan con ella
## en Partida.d.estadisticas. El tiempo es solo el jugado: sin pausas ni menús.

## Orden en que salen en la pantalla final (clave de texto = "EST_" + clave).
const ORDEN := [
	"tiempo", "punetazos_dados", "punetazos_acertados", "golpes_recibidos",
	"esquivas", "esquivas_falladas", "comida_usada", "tecnicas_lanzadas",
	"matones_vencidos", "maestros_vencidos", "jefes_vencidos", "peleas_ganadas",
	"derrotas", "dinero_robado", "guantes_dorados",
]


static func vacias() -> Dictionary:
	var e := {}
	for k: String in ORDEN:
		e[k] = 0
	e.tiempo = 0.0
	return e


static func _d() -> Dictionary:
	if not Partida.d.has("estadisticas") or typeof(Partida.d.estadisticas) != TYPE_DICTIONARY:
		Partida.d.estadisticas = vacias()
	return Partida.d.estadisticas


static func sumar(clave: String, n: float = 1.0) -> void:
	if Partida.d.is_empty() or bool(Partida.d.get("juego_terminado", false)) and clave == "tiempo":
		return  # el tiempo de la clasificación se para al acabar el juego
	var e := _d()
	e[clave] = float(e.get(clave, 0)) + n


static func valor(clave: String) -> float:
	match clave:
		"guantes_dorados":
			var n := 0
			for g in (Partida.d.get("coleccion", {}) as Dictionary).values():
				if bool((g as Dictionary).get("dorado", false)):
					n += 1
			return n
		"peleas_ganadas":
			return float(Partida.d.get("peleas_ganadas", 0))
	return float(_d().get(clave, 0))


## Todas, ya calculadas, en el orden de la pantalla.
static func todas() -> Dictionary:
	var r := {}
	for k: String in ORDEN:
		r[k] = valor(k)
	return r


## 1 h 02 min 05 s  /  12:05
static func formato_tiempo(s: float) -> String:
	var t := int(round(s))
	var h := t / 3600
	var m := (t / 60) % 60
	var sg := t % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, sg]
	return "%d:%02d" % [m, sg]


static func texto(clave: String, v: float) -> String:
	if clave == "tiempo":
		return formato_tiempo(v)
	return str(int(v))
