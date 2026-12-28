class_name EnemigoPasamontanasRojo
extends Enemigo
## El del pasamontañas rojo ([DOC] Superhéroes, diseño propio): el mismo que
## el del pasamontañas gris, pero en azul y rojo. Su ataque es el empujón con
## el cuerpo: baja el hombro, da dos pasos rápidos y empuja al jugador hacia
## atrás. Viene de frente y algo de lado: se esquiva apartándose a un lado (A
## o D). Números en [pasamontanas_rojo].

var empujones := 0  ## estadísticas (pruebas)


func empezar_ataque() -> void:
	if randf() < Numeros.f("pasamontanas_rojo", "prob_empujon"):
		combo_restante = 0
		_preparar_golpe(["derecha", "izquierda"].pick_random(), "empujon", Numeros.f("pasamontanas_rojo", "factor_aviso_empujon"))
		if ataque:
			ataque.dano *= Numeros.f("pasamontanas_rojo", "dano_empujon")
			empujones += 1
		return
	super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "empujon":
		return super(lado, especial)
	var p := Poses.embestida(true)
	p["torso"] = (p["torso"] as Vector3) + Vector3(0, 30 if lado == "derecha" else -30, 0)
	return p


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "empujon":
		return super(lado, especial)
	return Poses.mezclar(Poses.empujar(), {"torso": Vector3(10, 25 if lado == "derecha" else -25, 0)})


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "empujon":
		# Dos pasos rápidos hacia el jugador.
		var hacia := jugador.global_position - global_position
		hacia.y = 0
		velocity += hacia.normalized() * minf(hacia.length() * 5.0, 9.0)


func _al_acertar(a: Ataque) -> void:
	if a.especial == "empujon":
		Sonido.efecto("empujon", 0.0)
		jugador.empujado(global_position)
		jugador.camara.temblor(0.3)


func _al_fallar(a: Ataque) -> void:
	super(a)
	if a.especial == "empujon":
		# Se pasa de largo, desequilibrado.
		velocity += -global_basis.z * 2.5
		cuerpo.aplastar(1.5)
