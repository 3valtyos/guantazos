class_name EnemigoPortero
extends Enemigo
## El Portero ([DOC] Futbolero): altísimo, con rodilleras gigantes. Intenta
## dar rodillazos en la cabeza: le agarra a uno la cabeza, la baja y sube la
## rodilla. Viene de arriba a la cara, y se esquiva hacia atrás.


func _elegir_lado() -> String:
	if _lado_proximo == "" and randf() < Numeros.f("portero", "prob_rodillazo"):
		return "alto"
	return super()


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, "rodillazo" if lado == "alto" and especial == "" else especial, factor_aviso, amago)


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "rodillazo":
		return super(lado, especial)
	# Brazos estirados para agarrar la cabeza y la rodilla cargada atrás.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-14, 0, 0), "cabeza": Vector3(-14, 0, 0),
		"hombro_d": Vector3(95, 0, -8), "codo_d": Vector3(20, 0, 0), "hombro_i": Vector3(95, 0, 8), "codo_i": Vector3(20, 0, 0),
		"pierna_d": Vector3(-28, 0, 0), "rodilla_d": Vector3(-70, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "rodillazo":
		return super(lado, especial)
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-20, 0, 0), "cabeza": Vector3(-20, 0, 0),
		"hombro_d": Vector3(60, 0, -8), "codo_d": Vector3(70, 0, 0), "hombro_i": Vector3(60, 0, 8), "codo_i": Vector3(70, 0, 0),
		"pierna_d": Vector3(115, 0, 0), "rodilla_d": Vector3(-110, 0, 0), "cadera_pos": Vector3(0, 0.04, -0.06)})


func _al_acertar(a: Ataque) -> void:
	if a.especial == "rodillazo":
		Sonido.efecto("golpe_fuerte", -3.0, 0.9)
		jugador.camara.temblor(0.3)
