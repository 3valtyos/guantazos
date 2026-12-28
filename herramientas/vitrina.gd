extends Node
## Vitrina de pruebas: todos los personajes en fila para revisar modelos y poses.
## godot --path . res://herramientas/vitrina.tscn -- --captura=ruta --fotogramas=40 [--pose=guardia]

func _ready() -> void:
	var marco := MarcoMundo.new()
	add_child(marco)
	var mundo := Node3D.new()
	marco.vista.add_child(mundo)
	Ambiente.crear(mundo)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	suelo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.45, 0.42, 0.42)
	suelo.material_override = sm
	mundo.add_child(suelo)
	var tipos := ["tambaleante", "cunado", "abrazafarolas", "camarero", "dormido", "abstemio", "borracho", "peor_que_tu", "entrenador", "vecino1", "vecino2"]
	if Captura.argumento("tipos", "") != "":
		tipos.assign(Captura.argumento("tipos", "").split(","))
	var pose_nombre := Captura.argumento("pose", "variado")
	for i in tipos.size():
		if Captura.argumento("enemigos", "0") == "1":
			# Enemigos de verdad (con lo que llevan: silla, andador, bolso...),
			# quietos en su guardia.
			# muneco:copia → muñeco de lana de ese matón.
			var trozos: PackedStringArray = tipos[i].split(":")
			var e := FabricaEnemigos.crear(trozos[0])
			if trozos.size() > 1:
				e.set("copia", trozos[1])
			e.en_combate = false
			mundo.add_child(e)
			e.position = Vector3((i - tipos.size() / 2.0) * 1.3, 0, 0)
			e.rotation_degrees.y = (0 if Captura.argumento("espalda", "0") == "1" else 180) + (i - 5) * 4
			continue
		var c := Cuerpo.new()
		mundo.add_child(c)
		# tipo@N → con los daños de la fase N+1 de un maestro (0, 1 o 2).
		var tr_: PackedStringArray = tipos[i].split("@")
		var asp := Aspectos.de(tr_[0]).duplicate()
		if tr_.size() > 1:
			asp["danos"] = int(tr_[1])
		c.construir(asp)
		c.position = Vector3((i - tipos.size() / 2.0) * 1.15, 0, 0)
		c.rotation_degrees.y = (0 if Captura.argumento("espalda", "0") == "1" else 180) + (i - 5) * 4
		var p: Dictionary
		match pose_nombre:
			"guardia":
				p = Poses.guardia()
			"aviso":
				p = Poses.aviso(["derecha", "izquierda", "alto", "bajo"][i % 4])
			"golpe":
				p = Poses.golpe(["derecha", "izquierda", "alto", "bajo"][i % 4])
			"rodilla":
				p = Poses.rodilla()
			_:
				p = [Poses.guardia(), Poses.aviso("derecha"), Poses.reposo(), Poses.cubierto(), Poses.aturdido(), Poses.reirse(), Poses.guardia(), Poses.brazos_abiertos(), Poses.reposo(), Poses.animar_publico(), Poses.reposo()][i % 11]
		c.pose(p, 0.0)
		c.en_guardia = pose_nombre == "guardia"
	var cam := Camera3D.new()
	mundo.add_child(cam)
	var zoom := Captura.argumento("zoom", "0")
	if zoom == "1":
		cam.position = Vector3(-2.3, 1.5, 2.2)
		cam.look_at(Vector3(-2.3, 1.2, 0))
	elif zoom == "2":  # el primero, de tres cuartos (poses)
		var x0 := -tipos.size() / 2.0 * 1.15
		cam.position = Vector3(x0 + 2.0, 1.3, 2.0)
		cam.look_at(Vector3(x0, 0.8, 0))
	else:
		cam.position = Vector3(0, 1.6, 7.5)
		cam.look_at(Vector3(0, 1.0, 0))
	cam.fov = 50
