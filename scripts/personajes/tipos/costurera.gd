class_name EnemigoCosturera
extends Enemigo
## Doña Puntada, jefa de Jubilados ([DOC] capítulo 5 provisional): una abuela
## costurera que teje personajes de lana. No va a por el jugador: se queda
## tejiendo y sus muñecos pelean por ella. Empieza con 2 ya cosidos y teje uno
## cada 6 s (3 a la vez como máximo). Mientras teje no se defiende, pero si el
## jugador se acerca a menos de 2,5 m le pincha con las agujas (0,8 s de
## aviso). Si esquiva el pinchazo, la aguja se queda clavada 1,5 s y se le
## puede pegar a gusto. Al caer ella, sus muñecos se deshacen.

var munecos: Array[Enemigo] = []
var tejidos := 0  ## estadísticas (pruebas)
var pinchazos := 0
var clavadas := 0
var agujas: Array[MeshInstance3D] = []
var _t_tejer := 0.0
var _t := 0.0
var _empezado := false
var _tutorial := false


func _al_crear() -> void:
	for lado in ["d", "i"]:
		agujas.append(cuerpo.sostener(ModelosObjetos.jubilados("aguja"), lado, Vector3(0, -0.06, 0), Vector3(-60, 0, 0)))
	var ov := Materiales.malla_con(ModelosObjetos.jubilados("ovillo"), cuerpo.mat)
	ov.position = Vector3(0.0, 0.05, -0.32)
	cuerpo.j.torso.add_child(ov)


func _pose_guardia() -> Dictionary:
	return _pose_tejer(0.0)


## Tejiendo: las manos juntas delante del pecho, la cabeza baja.
static func _pose_tejer(k: float) -> Dictionary:
	return Poses.mezclar(Poses.reposo(), {
		"torso": Vector3(-8, 0, 0), "cabeza": Vector3(-22, 0, 0),
		"hombro_d": Vector3(38 + k * 6, -8, -18), "codo_d": Vector3(95 - k * 10, 0, 0), "mano_d": Vector3(-10, 0, 0),
		"hombro_i": Vector3(38 - k * 6, 8, 18), "codo_i": Vector3(95 + k * 10, 0, 0), "mano_i": Vector3(-10, 0, 0),
	})


func _alcance() -> float:
	return Numeros.f("costurera", "alcance_pinchazo")


func _munecos_vivos() -> int:
	var n := 0
	for m in munecos:
		if is_instance_valid(m) and m.se_puede_golpear():
			n += 1
	return n


func _proceso_tipo(delta: float, dist: float) -> bool:
	_t += delta
	if estado in ["ko", "volando", "clavado", "barrido"]:
		return false
	if not _empezado and pelea and pelea.fase == "pelea":
		_empezado = true
		for k in Numeros.i("costurera", "munecos_iniciales"):
			_tejer_muneco(true)
		if pelea.hud and not Partida.d.tutoriales.has("costurera"):
			Partida.d.tutoriales["costurera"] = true
			pelea.hud.mostrar_tutorial(tr("TUTORIAL_COSTURERA"), 6.0)
	if estado == "rondar":
		cambiar("tejer")
	if estado != "tejer":
		return false
	# Nunca coge turno: no ocupa el hueco de los que sí van a por el jugador.
	if tiene_turno:
		pelea.devolver_turno(self)
	_frenar(delta)
	cuerpo.pose(_pose_tejer(sin(_t * 9.0)), 0.08)
	_t_tejer += delta
	if _t_tejer >= Numeros.f("costurera", "segundos_tejer"):
		_t_tejer = 0.0
		if _munecos_vivos() < Numeros.i("costurera", "maximo_munecos"):
			_tejer_muneco(false)
	if dist <= Numeros.f("costurera", "alcance_pinchazo") and descanso <= 0.0 and not detras_del_jugador():
		_pinchar()
	return true


## Teje un muñeco de lana que copia a un matón de un barrio anterior.
func _tejer_muneco(al_empezar: bool) -> Enemigo:
	if pelea == null:
		return null
	var copias: Array = []
	for id in Barrios.lista():
		if id == Partida.d.barrio_actual:
			break
		for t in Barrios.valor(id, "personajes", "matones", []):
			copias.append(str(t))
	if copias.is_empty():
		copias = ["tambaleante"]
	var copia: String = copias.pick_random()
	var lado := global_basis.x * (1.0 if tejidos % 2 == 0 else -1.0)
	var pos := global_position + lado * 1.4 - global_basis.z * (1.0 if not al_empezar else 2.0)
	var m := pelea.crear_extra("muneco", pos, func(e: Enemigo) -> void: e.set("copia", copia))
	munecos.append(m)
	tejidos += 1
	Efectos.lana(get_parent(), pos + Vector3(0, 0.8, 0), 20)
	if not al_empezar:
		cuerpo.aplastar(2.0)
		Sonido.efecto("tecnica", -8.0, 1.6)
		if pelea.hud:
			pelea.hud.bocadillos.decir(self, tr("COSTURERA_TEJE"), 1.2)
	return m


## Pinchazo con las agujas: de frente, se esquiva hacia un lado.
func _pinchar() -> void:
	pinchazos += 1
	combo_restante = 0
	var lado := "derecha" if randf() < 0.5 else "izquierda"
	_preparar_golpe(lado, "pinchazo", Numeros.f("costurera", "aviso_pinchazo") / maxf(_duracion_aviso(), 0.05))


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "pinchazo":
		return super(lado, especial)
	var s := 1.0 if lado == "derecha" else -1.0
	# Levanta las agujas como un estoque, apuntando al jugador.
	return Poses.mezclar(Poses.reposo(), {"torso": Vector3(4, -20 * s, 0), "cabeza": Vector3(-4, 15 * s, 0),
		"hombro_d": Vector3(80, 0, 20), "codo_d": Vector3(60, 0, 0), "mano_d": Vector3(-40, 0, 0),
		"hombro_i": Vector3(80, 0, -20), "codo_i": Vector3(60, 0, 0), "mano_i": Vector3(-40, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "pinchazo":
		return super(lado, especial)
	var s := 1.0 if lado == "derecha" else -1.0
	return Poses.mezclar(Poses.reposo(), {"torso": Vector3(-16, 14 * s, 0), "cabeza": Vector3(-4, -6 * s, 0),
		"hombro_d": Vector3(95, 0, -6), "codo_d": Vector3(5, 0, 0), "mano_d": Vector3(-60, 0, 0),
		"hombro_i": Vector3(95, 0, 6), "codo_i": Vector3(5, 0, 0), "mano_i": Vector3(-60, 0, 0),
		"cadera_pos": Vector3(0, -0.05, -0.15)})


func _al_acertar(a: Ataque) -> void:
	if a.especial == "pinchazo":
		Sonido.efecto("golpe_objeto", -2.0, 1.8)
		jugador.camara.temblor(0.3)


## Si el jugador esquiva el pinchazo, la aguja se queda clavada: 1,5 s sin
## poder hacer nada (tira de ella para sacarla).
func _al_fallar(a: Ataque) -> void:
	if a.especial != "pinchazo" or a.resuelto != "esquivado":
		super(a)
		return
	clavadas += 1
	_recuperar_extra = Numeros.f("costurera", "segundos_clavada") - Numeros.f("enemigos", "recuperacion_si_lo_esquivan")
	cuerpo.pose(Poses.mezclar(Poses.tirar(true), {"cabeza": Vector3(-30, 0, 0), "torso": Vector3(-30, 0, 0)}), 0.15)
	Efectos.polvo(get_parent(), global_position - global_basis.z * 1.6, 10)
	Sonido.efecto("golpe_objeto", -4.0, 2.0)
	if pelea.hud:
		pelea.hud.bocadillos.decir(self, tr("AGUJA_CLAVADA"), 1.4)


func _fin_ataque() -> void:
	super()
	if estado == "rondar":
		cambiar("tejer")
		descanso = 0.6


## Al caer, sus muñecos se deshacen.
func _al_morir(_t2: String) -> void:
	for m in munecos:
		if is_instance_valid(m) and m.se_puede_golpear():
			m.vida = 0.0
			m.morir(Vector3.UP * 0.1, "normal")
	for ag in agujas:
		ag.visible = false


## Pruebas: teje un muñeco ya (F7).
func provocar(cosa: String) -> void:
	if cosa == "muneco" and se_puede_golpear():
		_t_tejer = 0.0
		_tejer_muneco(false)
