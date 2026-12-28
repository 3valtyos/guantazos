class_name EnemigoGolf
extends EnemigoMartillo
## El del Golf ([DOC] Cayetano): pega con el palo de golf. A veces lo
## balancea a ras de suelo, como un golpe de salida, a los tobillos (se
## esquiva con W). Números en [golf].


func _al_crear() -> void:
	seccion = "golf"
	martillo = cuerpo.sostener(ModelosObjetos.cayetano("palo_golf"), "d", Vector3(0, -0.06, -0.02), Vector3(-90, 0, 0))


func _elegir_lado() -> String:
	if _lado_proximo == "" and randf() < Numeros.f("golf", "prob_palazo"):
		return "bajo"
	return super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if lado != "bajo":
		return super(lado, especial)
	# Coge el palo con las dos manos, atrás, como antes de un golpe de salida.
	return Poses.mezclar(Poses.aviso("bajo"), {"hombro_d": Vector3(-20, -30, 60), "codo_d": Vector3(20, 0, 0),
		"hombro_i": Vector3(-10, 30, 40), "codo_i": Vector3(30, 0, 0), "torso": Vector3(-20, -50, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if lado != "bajo":
		return super(lado, especial)
	return Poses.mezclar(Poses.golpe("bajo"), {"hombro_d": Vector3(40, 30, -40), "codo_d": Vector3(5, 0, 0),
		"hombro_i": Vector3(40, 30, -10), "codo_i": Vector3(10, 0, 0), "torso": Vector3(-10, 50, 0)})


func _al_acertar(a: Ataque) -> void:
	Sonido.efecto("golpe_objeto", -3.0, 1.1)
	if a.lado == "bajo":
		jugador.camara.temblor(0.15)
