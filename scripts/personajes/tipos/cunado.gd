class_name EnemigoCunado
extends Enemigo
## El Cuñado: habla sin parar y se cubre. Baja la guardia al terminar la
## frase, cuando pega o si le esquivan el golpe (propuesta del documento).
## Enseña a esperar a que baje la guardia.

var hablando := true
var _t_habla := 0.0


func _al_crear() -> void:
	_t_habla = randf() * 1.5


func _pose_guardia() -> Dictionary:
	return Poses.cubierto() if hablando else Poses.guardia()


func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado in ["rondar", "acercarse"]:
		_t_habla += delta
		var limite := Numeros.f("cunado", "segundos_hablando") if hablando else Numeros.f("cunado", "segundos_guardia_baja")
		if _t_habla >= limite:
			_t_habla = 0.0
			hablando = not hablando
			cuerpo.pose(_pose_guardia(), 0.25, Tween.TRANS_BACK, Tween.EASE_OUT)
			if hablando and pelea and pelea.hud:
				pelea.hud.bocadillos.decir(self, tr("CUNADO_BLA"), Numeros.f("cunado", "segundos_hablando") * 0.8)
	return false


func empezar_ataque() -> void:
	hablando = false
	_t_habla = 0.0
	super()


func _al_fallar(a: Ataque) -> void:
	super(a)
	hablando = false
	_t_habla = 0.0


func _defensa(cantidad: float, _desde: Node3D, tipo_golpe: String) -> float:
	if hablando and estado in ["rondar", "acercarse"] and not tipo_golpe.begins_with("tecnica_"):
		Sonido.efecto("bloqueo", -4.0)
		return cantidad * (1.0 - Numeros.f("cunado", "reduccion_dano_cubierto"))
	return cantidad
