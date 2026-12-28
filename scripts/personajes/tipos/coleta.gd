class_name EnemigoColeta
extends EnemigoSenal
## La de la Coleta ([DOC] Cayetano): usa la coleta de caballo como un látigo,
## girando la cabeza. Llega más lejos que los demás (3 m, [coleta]). Pelea
## como el de la Señal (de lado o de arriba), sin nada en las manos.

var _latigo: Linea3D


func _al_crear() -> void:
	seccion = "coleta"
	senal = null
	_latigo = Linea3D.new(0.05, Aspectos.de("coleta").pelo)
	add_child(_latigo)
	_latigo.visible = false


func _pose_aviso(lado: String, _especial: String) -> Dictionary:
	# Gira la cabeza hacia el otro lado para coger impulso.
	var s := 1.0 if lado != "izquierda" else -1.0
	if lado == "alto":
		return Poses.mezclar(Poses.guardia(), {"torso": Vector3(18, 0, 0), "cabeza": Vector3(30, 0, 0)})
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(0, -40 * s, 0), "cabeza": Vector3(0, -50 * s, 10 * s)})


func _pose_golpe(lado: String, _especial: String) -> Dictionary:
	var s := 1.0 if lado != "izquierda" else -1.0
	if lado == "alto":
		return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-25, 0, 0), "cabeza": Vector3(-40, 0, 0)})
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(0, 45 * s, 0), "cabeza": Vector3(0, 60 * s, -10 * s)})


func _lanzar_golpe() -> void:
	super()
	if ataque == null:
		return
	# El latigazo: la coleta se estira hasta el jugador un instante.
	var a := ataque
	var tw := create_tween()
	_latigo.visible = true
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(jugador):
			return
		var desde: Vector3 = cuerpo.j.cabeza.global_position + global_basis.z * 0.12
		var hasta: Vector3 = jugador.global_position + Vector3(0, 1.4 if a.lado == "alto" else 1.1, 0)
		if a.resuelto == "esquivado":
			hasta = a.pos_jugador_inicio + Vector3(0, 1.2, 0)
		_latigo.tender(desde, desde.lerp(hasta, sin(t * PI))), 0.0, 1.0, maxf(a.t_impacto - pelea.reloj, 0.05) + 0.15)
	tw.tween_callback(func() -> void: _latigo.visible = false)
	Sonido.efecto("zas", -4.0, 1.3)


func _al_acertar(_a: Ataque) -> void:
	Sonido.efecto("zas", 0.0, 0.9)
	jugador.camara.temblor(0.15)


func _al_morir(_t: String) -> void:
	_latigo.visible = false
