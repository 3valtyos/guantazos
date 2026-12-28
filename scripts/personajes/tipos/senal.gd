class_name EnemigoSenal
extends Enemigo
## El de la Señal ([DOC] Obras): pega con una señal de obra. Llega más lejos
## que los demás y barre de lado; a veces la deja caer de arriba (S).

var senal: MeshInstance3D
## Los que heredan (El Pescador) leen sus números de su sección.
var seccion := "senal"


func _al_crear() -> void:
	senal = cuerpo.sostener(ModelosObjetos.herramienta("senal"), "d", Vector3(0, -0.17, 0), Vector3(-90, 0, 0))


func _alcance() -> float:
	return Numeros.f(seccion, "alcance")


func _elegir_lado() -> String:
	if _lado_proximo != "":
		return super()
	return ["derecha", "derecha", "izquierda", "alto"].pick_random()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	return Poses.mazazo(true) if lado == "alto" else super(lado, especial)


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	return Poses.mazazo(false) if lado == "alto" else super(lado, especial)


func _al_acertar(_a: Ataque) -> void:
	Sonido.efecto("golpe_objeto", -3.0, 1.2)


func _al_morir(_t: String) -> void:
	if senal:
		Efectos.lanzar_objeto(get_parent(), senal.mesh, senal.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)))
		senal.visible = false
