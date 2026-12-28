extends Node3D
## Visor de un enemigo desde fuera en varias poses (para revisar modelos).
## Uso: -- --tipo=camarero --captura=ruta --fotogramas=60


func _ready() -> void:
	Ambiente.crear(self)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	suelo.mesh = pm
	add_child(suelo)
	var tipo := Captura.argumento("tipo", "camarero")
	var ej: Array[Enemigo] = []
	for k in 3:
		var e := FabricaEnemigos.crear(tipo)
		e.en_combate = false
		add_child(e)
		e.global_position = Vector3(-1.6 + k * 1.6, 0, 0)
		e.rotation.y = deg_to_rad(-25)
		ej.append(e)
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = Vector3(0.3, 1.6, -4.2)
	cam.look_at(Vector3(0, 1.0, 0))
	cam.current = true
	await get_tree().create_timer(0.3).timeout
	ej[0].cuerpo.pose(ej[0]._pose_guardia(), 0.0)
	var lado := Captura.argumento("lado", "derecha")
	var esp := Captura.argumento("especial", "vaso")
	ej[1].cuerpo.pose(ej[1]._pose_aviso(lado, esp), 0.0)
	ej[2].cuerpo.pose(ej[2]._pose_golpe(lado, esp), 0.0)
