class_name EnemigoTacataca
extends Enemigo
## El del Taca-taca ([DOC] Jubilados, propuesta): se cubre con el andador (de
## frente para casi todo, como la tabla del Surfista) y empuja con él. El
## empujón se esquiva de lado; si te da, te echa hacia atrás.

var andador: MeshInstance3D


func _al_crear() -> void:
	andador = Materiales.malla_con(ModelosObjetos.jubilados("andador"), cuerpo.mat)
	andador.position = Vector3(0, -0.05, -0.18)
	cuerpo.j.cadera.add_child(andador)


func _pose_guardia() -> Dictionary:
	# Las dos manos en los puños del andador.
	return Poses.mezclar(Poses.reposo(), {"torso": Vector3(-14, 0, 0), "cabeza": Vector3(8, 0, 0),
		"hombro_d": Vector3(40, 0, -6), "codo_d": Vector3(30, 0, 0), "hombro_i": Vector3(40, 0, 6), "codo_i": Vector3(30, 0, 0)})


func _elegir_lado() -> String:
	return "derecha" if randf() < 0.5 else "izquierda"


func empezar_ataque() -> void:
	combo_restante = 0
	_preparar_golpe(_elegir_lado(), "andador")


func _pose_aviso(lado: String, _especial: String) -> Dictionary:
	var s := 1.0 if lado == "derecha" else -1.0
	return Poses.mezclar(_pose_guardia(), {"torso": Vector3(-4, -18 * s, 0), "cadera_pos": Vector3(0, -0.04, 0.12)})


func _pose_golpe(lado: String, _especial: String) -> Dictionary:
	var s := 1.0 if lado == "derecha" else -1.0
	return Poses.mezclar(_pose_guardia(), {"torso": Vector3(-24, 14 * s, 0), "cadera_pos": Vector3(0, -0.02, -0.3),
		"hombro_d": Vector3(70, 0, -6), "codo_d": Vector3(5, 0, 0), "hombro_i": Vector3(70, 0, 6), "codo_i": Vector3(5, 0, 0)})


func _defensa(cantidad: float, desde: Node3D, tipo_golpe: String) -> float:
	return _defensa_escudo(cantidad, desde, tipo_golpe, Numeros.f("tacataca", "angulo_andador"), Numeros.f("tacataca", "reduccion_dano_andador"), 0.7)


func _al_acertar(_a: Ataque) -> void:
	# Te echa hacia atrás y te deja mirándole.
	jugador.empujado(global_position)


func _al_morir(_t: String) -> void:
	if andador:
		Efectos.lanzar_objeto(get_parent(), andador.mesh, andador.global_position, Vector3(randf_range(-2, 2), 3, randf_range(-2, 2)))
		andador.visible = false
