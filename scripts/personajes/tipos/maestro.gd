class_name EnemigoMaestro
extends Enemigo
## El Abstemio, maestro del capítulo 1: pelea usando su técnica, el
## Gancho al cielo (un golpe bajo que se esquiva saltando atrás, W),
## y la enseña si pierde.

func empezar_ataque() -> void:
	if randf() < 0.4:
		combo_restante = Numeros.i("maestro", "golpes_seguidos_tecnica") - 1
		_preparar_golpe("bajo", "gancho")
	else:
		super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial == "gancho":
		return Poses.mezclar(Poses.aviso("bajo"), {"cadera_pos": Vector3(0, -0.28, 0.08), "hombro_d": Vector3(-45, 0, 25), "codo_d": Vector3(40, 0, 0)})
	return super(lado, especial)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial == "gancho":
		return Poses.mezclar(Poses.guardia(), {"cadera_pos": Vector3(0, 0.08, -0.1), "torso": Vector3(12, 25, 0), "hombro_d": Vector3(150, 0, -10), "codo_d": Vector3(40, 0, 0), "cabeza": Vector3(20, 0, 0)})
	return super(lado, especial)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "gancho":
		jugador.camara.golpeada(0.0)
		jugador.camara.temblor(0.4)
