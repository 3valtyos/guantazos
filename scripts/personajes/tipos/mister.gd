class_name EnemigoMister
extends Enemigo
## El Entrenador ([DOC] Futbolero): chándal granate, silbato y gorra. Se
## cubre con una pizarra de tácticas como escudo, con el campo dibujado y sus
## fichas. De frente casi no entra nada: hay que pillarlo de lado.

var pizarra: MeshInstance3D


func _al_crear() -> void:
	pizarra = Materiales.malla_con(ModelosObjetos.futbol("pizarra"), cuerpo.mat)
	pizarra.position = Vector3(0, 0.2, -0.38)
	cuerpo.j.torso.add_child(pizarra)


func _pose_guardia() -> Dictionary:
	return Poses.con_bandeja()


## Pizarrazo de lado, con la pizarra cogida con las dos manos.
func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if lado not in ["derecha", "izquierda"]:
		return super(lado, especial)
	var s := 1.0 if lado == "derecha" else -1.0
	return Poses.mezclar(Poses.con_bandeja(), {"torso": Vector3(4, -45 * s, -6 * s), "cabeza": Vector3(-4, 30 * s, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if lado not in ["derecha", "izquierda"]:
		return super(lado, especial)
	var s := 1.0 if lado == "derecha" else -1.0
	return Poses.mezclar(Poses.con_bandeja(), {"torso": Vector3(8, 50 * s, 8 * s), "cabeza": Vector3(-4, -24 * s, 0)})


func _defensa(cantidad: float, desde: Node3D, tipo_golpe: String) -> float:
	return _defensa_escudo(cantidad, desde, tipo_golpe, Numeros.f("mister", "angulo_pizarra"), Numeros.f("mister", "reduccion_dano_pizarra"), 1.1)


func _al_morir(_t: String) -> void:
	if pizarra:
		Efectos.lanzar_objeto(get_parent(), pizarra.mesh, pizarra.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)), 1.6)
		pizarra.visible = false
