class_name EnemigoEngominado
extends Enemigo
## El Engominado ([DOC] Cayetano): pelea con golpes normales, pero si le dan
## en la cabeza se para un momento a peinarse (se le puede pegar a gusto).
## «En la cabeza»: un puñetazo normal, sin mirar hacia abajo. Para que no
## pase con cada golpe, solo a veces y no dos veces seguidas ([engominado]).

var peinados := 0  ## estadísticas (pruebas)
var _peine: MeshInstance3D
var _ultima := -99.0


func _al_crear() -> void:
	_peine = cuerpo.sostener(ModelosObjetos.cayetano("corcho"), "d", Vector3(0, -0.05, 0), Vector3(0, 0, 90), 0.8)
	_peine.visible = false


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	var ok := super(cantidad, desde, tipo_golpe)
	if not ok or not (desde is Jugador) or estado in ["ko", "volando", "peinarse"] or vida <= 0.0:
		return ok
	if EnemigoTapon.mira_abajo(desde as Jugador) or tipo_golpe.begins_with("tecnica_"):
		return ok
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - _ultima < Numeros.f("engominado", "segundos_entre_peinados"):
		return ok
	if randf() < Numeros.f("engominado", "prob_peinarse"):
		_ultima = ahora
		cancelar_ataque()
		if pelea:
			pelea.devolver_turno(self)
		cambiar("peinarse")
		peinados += 1
		_peine.visible = true
		if pelea and pelea.hud:
			pelea.hud.bocadillos.decir(self, tr("ENGOMINADO_PEINA"), 1.2)
	return ok


func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado != "peinarse":
		return false
	_frenar(delta)
	# Se pasa la mano por el pelo, hacia atrás, una y otra vez.
	var k := sin(t_estado * 12.0)
	cuerpo.pose(Poses.mezclar(Poses.reposo(), {"cabeza": Vector3(-14, 0, 0), "torso": Vector3(-4, 0, 0),
		"hombro_d": Vector3(150, 0, 30 + k * 10), "codo_d": Vector3(120 + k * 15, 0, 0), "mano_d": Vector3(-20, 0, 0)}), 0.06)
	if t_estado >= Numeros.f("engominado", "segundos_peinarse"):
		_peine.visible = false
		cambiar("rondar")
		descanso = 0.4
		cuerpo.pose(_pose_guardia(), 0.25)
	return true


func _al_morir(_t: String) -> void:
	_peine.visible = false
