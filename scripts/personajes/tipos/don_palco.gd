class_name EnemigoDonPalco
extends Enemigo
## Don Palco, maestro del Futbolero ([DOC] capítulo 4 provisional): el
## presidente de un club inventado, con bigote enorme, bufanda y su cojín de
## palco bajo el brazo. Pelea con su técnica, La Ovación: un aplauso con las
## dos manos en la cabeza, que se ve venir con los brazos abiertos y se
## esquiva hacia atrás (S). Enseña La Ovación si pierde.


func empezar_ataque() -> void:
	if randf() < Numeros.f("don_palco", "prob_ovacion"):
		combo_restante = 0
		_preparar_golpe("alto", "ovacion")
	else:
		super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "ovacion":
		return super(lado, especial)
	# Brazos abiertos en alto, como quien va a aplaudir un gol.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(6, 0, 0), "cabeza": Vector3(6, 0, 0),
		"hombro_d": Vector3(110, 0, 60), "codo_d": Vector3(20, 0, 0), "hombro_i": Vector3(110, 0, -60), "codo_i": Vector3(20, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "ovacion":
		return super(lado, especial)
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-18, 0, 0), "cabeza": Vector3(-8, 0, 0),
		"hombro_d": Vector3(120, 0, -6), "codo_d": Vector3(10, 0, 0), "hombro_i": Vector3(120, 0, 6), "codo_i": Vector3(10, 0, 0)})


func _al_acertar(a: Ataque) -> void:
	if a.especial == "ovacion":
		Sonido.efecto("golpe_fuerte", -2.0, 1.2)
		jugador.camara.temblor(0.4)
		Efectos.estrellas(get_parent(), jugador.global_position + Vector3(0, 1.9, 0) - jugador.global_basis.z * 0.3)
