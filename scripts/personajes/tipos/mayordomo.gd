class_name EnemigoMayordomo
extends Enemigo
## El Mayordomo, maestro de Cayetano ([DOC] capítulo 6 provisional): pelea
## impecable, siempre con una mano a la espalda. Solo pega con la derecha
## (de su lado derecho, de arriba o abajo) y se recupera antes que nadie.
## Enseña La Bandeja si pierde.

const ESPALDA := {"hombro_i": Vector3(-58, 0, -26), "codo_i": Vector3(96, 0, 0), "mano_i": Vector3(0, 0, 0)}


func _pose_guardia() -> Dictionary:
	return Poses.mezclar(Poses.mezclar(Poses.guardia(), {"torso": Vector3(-2, 4, 0), "cabeza": Vector3(-8, 0, 0)}), ESPALDA)


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	return Poses.mezclar(super(lado, especial), ESPALDA)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	return Poses.mezclar(super(lado, especial), ESPALDA)


func _elegir_lado() -> String:
	if _lado_proximo != "":
		var l := super()
		return l if l != "izquierda" else "derecha"
	return ["derecha", "derecha", "alto", "bajo"].pick_random()


func _duracion_recuperar() -> float:
	return super() * Numeros.f("mayordomo", "factor_recuperar")


func _al_acertar(_a: Ataque) -> void:
	Sonido.efecto("golpe", -2.0, 1.2)
