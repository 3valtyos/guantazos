class_name Dificultad
extends RefCounted
## Combina la dificultad del barrio (apartado 7), el nivel elegido al
## empezar (fácil, normal, difícil) y la ayuda oculta tras varias derrotas.

static var nivel_barrio := "primeros"
## Barrio en curso: si tiene su propia fila [curva_<barrio>] en numeros.cfg,
## la dificultad sube paso a paso de un capítulo al siguiente (y no a saltos
## de tres filas). Si no la tiene, se usa la fila del documento.
static var barrio := ""


static func _seccion(clave: String) -> String:
	if barrio != "" and Numeros.tiene("curva_" + barrio, clave):
		return "curva_" + barrio
	return "nivel_barrio_" + nivel_barrio


## Multiplicador del descanso de los enemigos entre ataques (ritmo).
static func ritmo() -> float:
	if barrio != "" and Numeros.tiene("curva_" + barrio, "descanso"):
		return Numeros.f("curva_" + barrio, "descanso")
	return 1.0


static func _ayuda() -> bool:
	if str(Partida.d.get("dificultad", "")) == "leyenda":
		return false
	return int(Partida.d.derrotas_seguidas) >= Numeros.i("ayuda_oculta", "derrotas_seguidas")


## Segundos de aviso (el gesto del enemigo antes de pegar).
static func aviso() -> float:
	var a := Numeros.f(_seccion("aviso"), "aviso")
	a *= Numeros.f("nivel_" + str(Partida.d.dificultad), "aviso")
	if _ayuda():
		a *= Numeros.f("ayuda_oculta", "aviso")
	return a


static func dano_recibido(dano: float) -> float:
	var m := Numeros.f("nivel_" + str(Partida.d.dificultad), "dano_recibido")
	if _ayuda():
		m *= Numeros.f("ayuda_oculta", "dano_recibido")
	return dano * m


static func golpes_seguidos() -> int:
	return Numeros.i(_seccion("golpes_seguidos"), "golpes_seguidos")


static func atacan_por_turnos() -> int:
	return Numeros.i(_seccion("atacan_por_turnos"), "atacan_por_turnos")


static func tecnicas_jefe() -> int:
	return Numeros.i(_seccion("tecnicas_jefe"), "tecnicas_jefe")


## Tecla para esquivar cada tipo de golpe (apartado 4).
## Ante una mano derecha, el jugador se aparta hacia su izquierda (A).
static func tecla_para(lado: String) -> String:
	match lado:
		"derecha":
			return "A"
		"izquierda":
			return "D"
		"alto":
			return "S"
	return "W"
