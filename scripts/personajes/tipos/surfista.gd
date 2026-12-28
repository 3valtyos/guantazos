class_name EnemigoSurfista
extends Enemigo
## El Surfista ([DOC] Playa): se cubre con la tabla de surf y pega tablazos.
## De frente la tabla para casi todo, como la bandeja del Camarero: hay que
## pillarlo de lado o tras esquivarle. Sus golpes son barridos de lado con la
## tabla (A o D).

var tabla: MeshInstance3D


func _al_crear() -> void:
	tabla = Materiales.malla_con(ModelosObjetos.playa("tabla_surf"), cuerpo.mat)
	tabla.position = Vector3(0, 0.22, -0.4)
	cuerpo.j.torso.add_child(tabla)


func _pose_guardia() -> Dictionary:
	return Poses.con_bandeja()


func _elegir_lado() -> String:
	if _lado_proximo != "":
		return super()
	return "derecha" if randf() < 0.5 else "izquierda"


## Tablazo: gira el cuerpo entero con la tabla cogida con las dos manos.
func _pose_aviso(lado: String, _especial: String) -> Dictionary:
	var s := 1.0 if lado == "derecha" else -1.0
	return Poses.mezclar(Poses.con_bandeja(), {"torso": Vector3(6, -55 * s, -8 * s), "cabeza": Vector3(-4, 40 * s, 0),
		"cadera_pos": Vector3(0.04 * s, -0.08, 0.05)})


func _pose_golpe(lado: String, _especial: String) -> Dictionary:
	var s := 1.0 if lado == "derecha" else -1.0
	return Poses.mezclar(Poses.con_bandeja(), {"torso": Vector3(10, 60 * s, 10 * s), "cabeza": Vector3(-4, -30 * s, 0),
		"cadera_pos": Vector3(-0.04 * s, -0.06, -0.05)})


func _al_acertar(_a: Ataque) -> void:
	Sonido.efecto("golpe_objeto", -2.0, 0.85)


func _defensa(cantidad: float, desde: Node3D, tipo_golpe: String) -> float:
	return _defensa_escudo(cantidad, desde, tipo_golpe, Numeros.f("surfista", "angulo_tabla"), Numeros.f("surfista", "reduccion_dano_tabla"), 0.6)


func _al_morir(_t: String) -> void:
	if tabla:
		Efectos.lanzar_objeto(get_parent(), tabla.mesh, tabla.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)), 1.6)
		tabla.visible = false
