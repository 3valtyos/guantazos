class_name EnemigoTorero
extends Enemigo
## Borja Mari, «el Niño del Polo», jefe de Cayetano ([DOC] capítulo 6
## provisional): un torero con su toro. Pelea con golpes normales y, cada
## poco, saca la capa a un lado del jugador: el toro embiste siempre por ese
## lado (lo lleva ToroJefe). Mientras torea no pega y se le puede pegar.

var capa: MeshInstance3D
var capotazos := 0  ## estadísticas (pruebas)
var _lado_capa := ""
var _segundos_capa := 0.0


func _al_crear() -> void:
	capa = cuerpo.sostener(ModelosObjetos.cayetano("capa"), "i", Vector3(0, -0.06, 0), Vector3.ZERO)


## La capa siempre cuelga hacia abajo, mire donde mire la mano.
func _process(_delta: float) -> void:
	if capa and capa.visible:
		capa.global_rotation = Vector3(0, global_rotation.y + (PI * 0.5 if estado == "capa" else 0.0), 0)


func _proceso_tipo(delta: float, _dist: float) -> bool:
	if estado != "capa":
		return false
	_frenar(delta)
	if t_estado >= _segundos_capa:
		_lado_capa = ""
		cambiar("rondar")
		descanso = 0.6
		cuerpo.pose(_pose_guardia(), 0.3)
	return true


## ¿Puede sacar la capa ahora? (no en mitad de un golpe ni caído)
func puede_torear() -> bool:
	return estado in ["rondar", "acercarse"] and vida > 0.0 and atado <= 0.0


## Saca la capa al lado del jugador ("derecha" o "izquierda", vistos por el
## jugador) durante unos segundos: por ahí viene el toro.
func sacar_capa(lado: String, segundos: float) -> void:
	cancelar_ataque()
	if pelea:
		pelea.devolver_turno(self)
	_lado_capa = lado
	_segundos_capa = segundos
	capotazos += 1
	cambiar("capa")
	# La derecha del jugador es la izquierda del torero (lo tiene enfrente).
	var a_su_izquierda := lado == "derecha"
	var p := Poses.mezclar(Poses.reposo(), {
		"torso": Vector3(-6, 25 if a_su_izquierda else -25, 0), "cabeza": Vector3(-6, -20 if a_su_izquierda else 20, 0),
		"hombro_i": Vector3(80, 0, -70) if a_su_izquierda else Vector3(80, 0, 35), "codo_i": Vector3(10, 0, 0),
		"hombro_d": Vector3(-30, 0, 20), "codo_d": Vector3(90, 0, 0),
		"pierna_d": Vector3(-10, 0, 6), "pierna_i": Vector3(10, 0, -6)})
	cuerpo.pose(p, 0.2, Tween.TRANS_BACK, Tween.EASE_OUT)
	cuerpo.aplastar(-2.0)
	if pelea and pelea.hud:
		pelea.hud.bocadillos.decir(self, tr("TORERO_EH_TORO"), 1.1)


func _al_morir(_t: String) -> void:
	if capa:
		Efectos.lanzar_objeto(get_parent(), capa.mesh, capa.global_position, Vector3(randf_range(-1, 1), 3, randf_range(-1, 1)), 1.6)
		capa.visible = false
