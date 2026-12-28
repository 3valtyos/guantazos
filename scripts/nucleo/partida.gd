extends Node
## Estado de la partida y guardado en un único archivo que se sobrescribe.
## Al empezar una pelea se marca «en curso»: si el juego se cierra a la
## fuerza, al volver cuenta como derrota.

signal cambiada

const RUTA := "user://partida.json"

var d := {}  ## todos los datos guardables


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	nueva("", "tambaleante", "normal")


func nueva(nombre: String, skin: String, dificultad: String) -> void:
	d = {
		"version": 1,
		"nombre": nombre,
		"skin": skin,
		"dificultad": dificultad,
		"dinero": 0,
		"comida": [],
		"guantes": {"d": "campeon", "i": "campeon"},
		"coleccion": {"campeon": {"mejor": -1, "dorado": false}},
		"tecnicas": [],
		"tecnicas_equipadas": ["", "", ""],
		"barrios": {},
		"barrio_actual": "borrachos",
		"derrotas_seguidas": 0,
		"peleas_ganadas": 0,
		"pelea_en_curso": {},
		"despertar_en_el_suelo": false,
		"posicion": [],
		"yaw": 0.0,
		"vida": Numeros.f("jugador", "vida_maxima"),
		"tutoriales": {},
		"prologo_hecho": false,
		"final_visto": false,
		"corona": "",  # el final: quedar, tirar o devolver
		"juego_terminado": false,
		"guantes_puestos": false,
		"estadisticas": Estadisticas.vacias(),
		"tiempo_final": -1.0,  # tiempo jugado al vencer al campeón (clasificación)
		"marca_enviada": false,
		"marca_guardada": false,
		"apodo": "",
		"de_prueba": false,  # con atajos de prueba: no se envía el tiempo
	}


func existe() -> bool:
	return FileAccess.file_exists(RUTA)


func guardar() -> void:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f == null:
		push_error("No se pudo guardar la partida")
		return
	f.store_string(JSON.stringify(d, "\t"))
	cambiada.emit()


func cargar() -> bool:
	if not existe():
		return false
	var f := FileAccess.open(RUTA, FileAccess.READ)
	var j: Variant = JSON.parse_string(f.get_as_text())
	if typeof(j) != TYPE_DICTIONARY:
		return false
	var base := d.duplicate(true)
	nueva("", "tambaleante", "normal")
	for k in j:
		d[k] = j[k]
	# Cerrado a la fuerza en plena pelea: cuenta como derrota.
	if not (d.pelea_en_curso as Dictionary).is_empty():
		d.despertar_en_el_suelo = true
	base.clear()
	cambiada.emit()
	return true


func borrar() -> void:
	if existe():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))


# ---------------------------------------------------------------------
#  Barrios
# ---------------------------------------------------------------------

func barrio(id: String) -> Dictionary:
	if not d.barrios.has(id):
		d.barrios[id] = {
			"peleas_ganadas": [],
			"matones_vencidos": 0,
			"jefe_vencido": false,
			"maestro_vencido": false,
			"maestro_encontrado": false,
			"explorado": [],
			"objetos_rotos": [],
			"visitado": false,
		}
	return d.barrios[id]


# ---------------------------------------------------------------------
#  Comida y dinero
# ---------------------------------------------------------------------

func anadir_comida(tipo: String) -> bool:
	if d.comida.size() >= Numeros.i("comida", "limite_inventario"):
		return false
	d.comida.append(tipo)
	cambiada.emit()
	return true


func quitar_comida(tipo: String) -> void:
	d.comida.erase(tipo)
	cambiada.emit()


func anadir_dinero(n: int) -> void:
	d.dinero = int(d.dinero) + n
	cambiada.emit()


func tecnica_equipada(id: String) -> bool:
	return id in d.tecnicas_equipadas


func aprender_tecnica(id: String) -> void:
	if id in d.tecnicas:
		return
	d.tecnicas.append(id)
	for k in (d.tecnicas_equipadas as Array).size():
		if d.tecnicas_equipadas[k] == "":
			d.tecnicas_equipadas[k] = id
			break
	cambiada.emit()


## Guarda un par de guantes en la colección con el mejor resultado.
func anadir_guantes(id: String, matones_que_acompanaban: int, dorado: bool) -> void:
	var c: Dictionary = d.coleccion.get(id, {"mejor": -1, "dorado": false})
	c.mejor = maxi(int(c.mejor), matones_que_acompanaban)
	c.dorado = bool(c.dorado) or dorado
	d.coleccion[id] = c
	cambiada.emit()


## Estilo del guante de una mano para dibujarlo (campeon, cristal, dorado_cristal).
func estilo_guante(lado: String) -> String:
	return d.guantes[lado]


func fase_protagonista() -> String:
	var g := int(d.peleas_ganadas)
	if g >= Numeros.i("fama", "peleas_para_final"):
		return "final"
	if g >= Numeros.i("fama", "peleas_para_mitad"):
		return "mitad"
	return "inicio"
