class_name EnemigoCapa
extends EnemigoCasco
## El de la capa ([DOC] Superhéroes, diseño propio): traje azul liso y capa
## roja, sin emblema. Su ataque es embestir volando: se eleva un poco y se
## lanza en línea recta, con el puño por delante, hacia donde estaba el
## jugador. Como la embestida del Casco, se esquiva apartándose a un lado (A
## o D). Números en [capa].

var vuelos := 0  ## estadísticas (pruebas)


func _aguanta_objetos() -> bool:
	return false


func _embestir(dist: float) -> void:
	super(dist)
	if ataque:
		vuelos += 1


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "embestida":
		return super(lado, especial)
	# Se agacha para despegar, con el puño derecho atrás.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(20, 0, 0), "hombro_d": Vector3(-30, 0, 20), "codo_d": Vector3(80, 0, 0),
		"pierna_d": Vector3(-35, 0, 0), "rodilla_d": Vector3(60, 0, 0), "pierna_i": Vector3(-35, 0, 0), "rodilla_i": Vector3(60, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "embestida":
		return super(lado, especial)
	# En el aire, tumbado hacia delante, con el puño derecho estirado.
	return Poses.mezclar(Poses.reposo(), {"raiz_rot": Vector3(-70, 0, 0), "hombro_d": Vector3(170, 0, 0), "codo_d": Vector3(0, 0, 0),
		"hombro_i": Vector3(-10, 0, -20), "pierna_d": Vector3(10, 0, 0), "pierna_i": Vector3(-10, 0, 0)})


func _proceso_tipo(delta: float, dist: float) -> bool:
	var r := super(delta, dist)
	# Mientras embiste va por el aire; luego vuelve al suelo.
	var volando := estado == "golpe" and ataque != null and ataque.especial == "embestida"
	var alto := Numeros.f("capa", "altura_vuelo") if volando else 0.0
	cuerpo.position.y = lerpf(cuerpo.position.y, alto, 1.0 - exp(-12.0 * delta))
	return r
