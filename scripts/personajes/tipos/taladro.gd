class_name EnemigoTaladro
extends Enemigo
## El del Taladro ([DOC] Obras): ataca con el taladro. [DOC] propuesta: la
## pantalla tiembla más cuanto más cerca está.

var taladro: MeshInstance3D


func _al_crear() -> void:
	taladro = cuerpo.sostener(ModelosObjetos.herramienta("taladro"), "d", Vector3(0, -0.14, 0), Vector3(-90, 0, 0))


func _elegir_lado() -> String:
	if _lado_proximo != "":
		return super()
	return ["derecha", "derecha", "bajo", "izquierda"].pick_random()


func _proceso_tipo(_delta: float, dist: float) -> bool:
	if estado in ["ko", "volando"] or not en_combate or pelea == null or pelea.fase != "pelea":
		return false
	var lejos := Numeros.f("taladro", "distancia_temblor")
	var k := 1.0 - clampf((dist - 1.0) / maxf(lejos - 1.0, 0.1), 0.0, 1.0)
	if k > 0.0 and not Tiempo.lento:
		jugador.camara.temblor_minimo(k * Numeros.f("taladro", "temblor_maximo"))
	if taladro:
		# La broca gira y la herramienta vibra.
		taladro.position.x = sin(Time.get_ticks_msec() * 0.09) * 0.004
	return false


func _al_morir(_t: String) -> void:
	if taladro:
		Efectos.lanzar_objeto(get_parent(), taladro.mesh, taladro.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)))
		taladro.visible = false
