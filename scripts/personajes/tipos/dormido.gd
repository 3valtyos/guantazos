class_name EnemigoDormido
extends Enemigo
## El Dormido: parece dormido en un banco y se levanta al pasar cerca.
## Enseña a vigilar el entorno.

var _zzz := 0.0


func _al_crear() -> void:
	estado = "dormido"
	cuerpo.respirar = 2.5


func _pose_guardia() -> Dictionary:
	return Poses.sentado_dormido() if estado == "dormido" else Poses.guardia()


func _proceso_tipo(delta: float, dist: float) -> bool:
	if estado == "despertando":
		_frenar(delta)
		if t_estado >= 0.8:
			cambiar("rondar")
		return true
	if estado != "dormido":
		return false
	_frenar(delta)
	_zzz -= delta
	if _zzz <= 0.0 and pelea and pelea.hud:
		_zzz = 3.5
		pelea.hud.bocadillos.decir(self, "Zzz...", 2.0, 1.6)
	if dist < Numeros.f("dormido", "distancia_para_despertar"):
		despertar()
	return true


func despertar() -> void:
	if estado != "dormido":
		return
	cambiar("despertando")
	cuerpo.respirar = 1.0
	cuerpo.pose(Poses.guardia(), 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)
	cuerpo.aplastar(-4.0)
	Sonido.efecto("despertar", 0.0)
	if pelea and pelea.hud:
		pelea.hud.bocadillos.decir(self, tr("DORMIDO_DESPIERTA"), 1.5)


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	var r := super(cantidad, desde, tipo_golpe)
	if estado == "dormido":
		despertar()
	return r
