class_name Barrios
extends RefCounted
## Lee los archivos de datos de los barrios (datos/barrios/<id>.cfg).

const CARPETA := "res://datos/barrios/"

static var regla_actual := ""
static var _cache := {}


static func cargar(id: String) -> ConfigFile:
	if _cache.has(id):
		return _cache[id]
	var c := ConfigFile.new()
	var err := c.load(CARPETA + id + ".cfg")
	if err != OK:
		push_error("No se pudo leer el barrio %s" % id)
	_mezclar_plano(id, c)
	_cache[id] = c
	return c


## Las posiciones (inicio, peleas, jefe, maestro, puesto) salen del plano
## del barrio, datos/mapas/<id>.json: el mismo que dibuja el plano desde arriba.
static func _mezclar_plano(id: String, c: ConfigFile) -> void:
	var m := ConstructorBarrio.datos_mapa(id)
	if m.is_empty():
		return
	for k in ["inicio", "jefe", "maestro", "puesto"]:
		if m.has(k):
			c.set_value("mapa", k, ConstructorBarrio.v3(m[k]))
	# En el plano: grados de brújula (0 norte = -Z, 90 este = +X); en Godot, el giro y.
	c.set_value("mapa", "mirada_inicio", -float(m.get("mirada_inicio", 0.0)))
	var lista: Array = []
	for p in m.get("peleas", []):
		var pt := {"id": str(p.id), "pos": ConstructorBarrio.v3(p.pos), "lugar": str(p.get("lugar", ""))}
		if p.has("reto"):
			pt["reto"] = str(p.reto)
		lista.append(pt)
	c.set_value("puntos", "lista", lista)


## Barrios construidos, en el orden en que se abren.
static func lista() -> Array:
	var r: Array = []
	var id := "borrachos"
	while id != "" and not id in r:
		r.append(id)
		id = str(cargar(id).get_value("barrio", "siguiente", ""))
	return r


static func valor(id: String, seccion: String, clave: String, defecto: Variant = null) -> Variant:
	return cargar(id).get_value(seccion, clave, defecto)


static func nombre_personaje(tipo: String) -> String:
	return "PERSONAJE_" + tipo.to_upper()


## Total de matones del barrio (de numeros.cfg).
static func total_matones(id: String) -> int:
	return Numeros.i("barrio_" + id, "matones")


static func reparto(id: String) -> Dictionary:
	var puntos: Array = valor(id, "puntos", "lista", [])
	var n := mini(Numeros.i("barrio_" + id, "puntos_pelea"), puntos.size())
	puntos = puntos.slice(0, n)
	return RepartoBarrio.repartir(total_matones(id), puntos, valor(id, "personajes", "matones", []), str(Partida.d.skin), valor(id, "mapa", "inicio", Vector3.ZERO))


static func matones_restantes(id: String) -> Array[String]:
	var b := Partida.barrio(id)
	if b.jefe_vencido:
		return []
	return RepartoBarrio.restantes(reparto(id), b.peleas_ganadas)
