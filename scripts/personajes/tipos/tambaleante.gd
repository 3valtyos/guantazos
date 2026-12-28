class_name EnemigoTambaleante
extends Enemigo
## El Tambaleante: se balancea, pega sin ritmo y a veces se cae solo.
## Enseña a esperar el momento.

func _al_crear() -> void:
	cuerpo.borracho = 1.0


func _duracion_aviso() -> float:
	return super() + randf() * Numeros.f("tambaleante", "retraso_extra_maximo")


func _fin_ataque() -> void:
	if estado != "caido_solo" and randf() < Numeros.f("tambaleante", "probabilidad_caerse_solo"):
		pelea.devolver_turno(self)
		cambiar("caido_solo")
		cuerpo.pose(Poses.mezclar(Poses.ko(), {"raiz_rot": Vector3(80, 0, 10)}), 0.5, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
		get_tree().create_timer(0.5, false).timeout.connect(func() -> void:
			if is_inside_tree():
				Efectos.polvo(get_parent(), global_position, 10)
				Sonido.efecto("caida", -4.0))
		return
	super()


func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado != "caido_solo":
		return false
	_frenar(delta)
	if t_estado >= Numeros.f("tambaleante", "segundos_caido"):
		cambiar("rondar")
		descanso = 1.0
		cuerpo.pose(_pose_guardia(), 0.6, Tween.TRANS_BACK, Tween.EASE_OUT)
		cuerpo.aplastar(-3.0)
	return true
