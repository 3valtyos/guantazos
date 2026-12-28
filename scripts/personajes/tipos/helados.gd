class_name EnemigoHelados
extends EnemigoCamarero
## El de los Helados ([DOC] Playa): lanza bolas de helado desde lejos (daño 8).
## Pelea como el Camarero (se esquivan igual), sin bandeja: lleva la nevera
## colgada y se le puede pegar de frente.

var nevera: MeshInstance3D


func _al_crear() -> void:
	usa_bandeja = false
	seccion_lanzar = "helados"
	nevera = Materiales.malla_con(ModelosObjetos.playa("nevera"), cuerpo.mat)
	nevera.position = Vector3(-0.36, 0.05, 0.02)
	nevera.rotation_degrees = Vector3(0, 90, 0)
	cuerpo.j.torso.add_child(nevera)


func _pose_guardia() -> Dictionary:
	return Poses.guardia()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.aviso(lado)
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(6, -20, 0), "hombro_d": Vector3(160, 0, 26), "codo_d": Vector3(90, 0, 0), "cabeza": Vector3(-4, 20, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "vaso":
		return Poses.golpe(lado)
	return Poses.mezclar(Poses.lanzar(), {"torso": Vector3(-8, 18, 0)})


func _malla_proyectil() -> Mesh:
	return ModelosObjetos.playa("bola_helado")


func _al_llegar_proyectil(v: Node3D) -> void:
	# Se espachurra: salpicón rosa y blanco.
	Efectos._rafaga(v.get_parent(), v.global_position, 16, Efectos._grad(Color(1.0, 0.75, 0.82), Color(1.0, 0.97, 0.92)), 3.0, 0.05, 0.5, -9.0, Vector3.UP, 90.0)
	Sonido.efecto("mordisco", -4.0, 0.7)


func _al_morir(_t: String) -> void:
	if nevera:
		Efectos.lanzar_objeto(get_parent(), nevera.mesh, nevera.global_position, Vector3(randf_range(-2, 2), 3, randf_range(-2, 2)))
		nevera.visible = false
