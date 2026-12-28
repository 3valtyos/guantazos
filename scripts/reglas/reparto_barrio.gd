class_name RepartoBarrio
extends RefCounted
## Reparte los matones de un barrio entre sus puntos de pelea.
## Al cambiar el número de matones en numeros.cfg se ajustan solos
## el contador, las peleas y los relevos.

## Cuántos matones hay en cada punto. «orden» son los índices de los puntos
## de más cerca a más lejos del gimnasio: los lejanos (cerca del jefe) se
## llevan los que sobran.
static func cantidades(total: int, n_puntos: int, orden: Array) -> Array[int]:
	var r: Array[int] = []
	r.resize(n_puntos)
	if n_puntos == 0:
		return r
	var base := total / n_puntos
	var sobra := total % n_puntos
	for k in n_puntos:
		r[k] = base
	for k in sobra:
		r[orden[n_puntos - 1 - k]] += 1
	return r


## Lista de tipos de los matones del barrio. El de la skin no sale, y los
## demás tipos salen más veces para llegar al mismo total.
static func tipos(total: int, disponibles: Array, skin: String) -> Array[String]:
	var lista: Array[String] = []
	var validos: Array = disponibles.filter(func(t: String) -> bool: return t != skin)
	if validos.is_empty():
		validos = disponibles
	for k in total:
		lista.append(validos[k % validos.size()])
	return lista


## {id_punto: [tipos]} para todos los puntos.
static func repartir(total: int, puntos: Array, disponibles: Array, skin: String, inicio: Vector3) -> Dictionary:
	var orden := range(puntos.size())
	orden.sort_custom(func(a: int, b: int) -> bool:
		return (puntos[a].pos as Vector3).distance_to(inicio) < (puntos[b].pos as Vector3).distance_to(inicio))
	var cant := cantidades(total, puntos.size(), orden)
	var t := tipos(total, disponibles, skin)
	var r := {}
	var idx := 0
	for k in puntos.size():
		var grupo: Array[String] = []
		for m in cant[k]:
			grupo.append(t[idx])
			idx += 1
		r[puntos[k].id] = grupo
	return r


## Matones que quedan (los de las peleas que aún no se han ganado).
static func restantes(reparto: Dictionary, ganadas: Array) -> Array[String]:
	var r: Array[String] = []
	for id in reparto:
		if id in ganadas:
			continue
		r.append_array(reparto[id])
	return r
