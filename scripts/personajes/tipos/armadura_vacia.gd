class_name EnemigoArmaduraVacia
extends Enemigo
## La Armadura Vacía ([DOC] Fantasma): pega muy fuerte (14). Cada golpe que
## recibe le hace saltar una pieza: primero el casco (y se ve que no hay
## nadie dentro), luego los guanteletes y los brazales; sigue peleando con
## lo que le queda. Números en [armadura_vacia].

const ORDEN := ["cabeza", "mano_i", "mano_d", "codo_i", "codo_d"]
var piezas_caidas := 0  ## estadísticas (pruebas)


func _duracion_aviso() -> float:
	return super() * Numeros.f("armadura_vacia", "factor_aviso")


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	var ok := super(cantidad, desde, tipo_golpe)
	if ok and piezas_caidas < ORDEN.size():
		_soltar_pieza(ORDEN[piezas_caidas], desde)
	return ok


func _soltar_pieza(art: String, desde: Node3D) -> void:
	piezas_caidas += 1
	var nodo: Node3D = cuerpo.j[art]
	var dir := global_position - desde.global_position
	dir.y = 0
	dir = dir.normalized()
	for c in nodo.get_children():
		if c is MeshInstance3D and c in cuerpo.mallas and c.visible:
			c.visible = false
			Efectos.lanzar_objeto(get_parent(), (c as MeshInstance3D).mesh, (c as MeshInstance3D).global_position, dir * 2.5 + Vector3(randf_range(-1, 1), 4.0, randf_range(-1, 1)))
	if art == "cabeza":
		# Sin casco se ve el hueco del cuello: dentro no hay nadie.
		var hueco := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(0.36, 0.04, 0.28)
		hueco.mesh = caja
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.02, 0.02, 0.03)
		hueco.material_override = mt
		hueco.position = Vector3(0, 10.05 * Voxel.TAM, 0)
		cuerpo.j.torso.add_child(hueco)
		if pelea and pelea.hud:
			pelea.hud.bocadillos.decir(self, tr("ARMADURA_NADIE"), 1.4, 1.9)
	Sonido.efecto("armadura_rota", -3.0, randf_range(0.9, 1.15))
