class_name Billetes
extends Node3D
## Regla de Cayetano ([DOC] capítulo 6 provisional): «todo se paga». A veces
## alguien del público le tira un billete a un matón caído (1 de cada 4) y se
## levanta con media vida. El billete tarda 1,2 s en llegar: si el jugador lo
## golpea en el aire, el matón se queda en el suelo. Cada matón se levanta una
## sola vez, nunca con el jefe ya en la pelea (sus últimos 5) y solo cuenta en
## el contador cuando cae del todo (lo cuenta la pelea, una vez).

var pelea: Pelea
var lanzados := 0  ## estadísticas (pruebas)
var golpeados := 0
var levantados := 0
var forzar := false  ## pruebas: el siguiente caído recibe billete seguro
var _en_el_aire: Array = []


func montar(p: Pelea) -> void:
	pelea = p


func pendientes() -> int:
	return _en_el_aire.size()


## Un enemigo acaba de caer: ¿le tiran un billete? Si es que sí, la pelea no
## lo cuenta todavía (lo cuenta esto cuando se resuelve).
func intentar(e: Enemigo) -> bool:
	if pelea == null or pelea.fase != "pelea":
		return false
	if e.extra or e == pelea.jefe or e.es_maestro or e.es_jefe or e.levantado_con_billete:
		return false
	if pelea.jefe != null:
		return false  # los últimos 5, con el jefe: nunca
	if not forzar and randf() >= Numeros.f("billete", "probabilidad"):
		return false
	forzar = false
	_lanzar(e)
	return true


func _lanzar(e: Enemigo) -> void:
	lanzados += 1
	var b := BilleteVolando.new()
	b.billetes = self
	b.enemigo = e
	add_child(b)
	_en_el_aire.append(b)
	# Sale del público, por detrás del caído si se puede.
	var fuera := e.global_position - pelea.centro
	fuera.y = 0
	if fuera.length() < 0.5:
		fuera = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var desde := pelea.centro + fuera.normalized() * (pelea.radio + 1.5) + Vector3(0, 2.4, 0)
	b.volar(desde, e.global_position + Vector3(0, 0.5, 0), Numeros.f("billete", "segundos_aire"))
	Sonido.efecto("moneda", -2.0, 0.8)
	if pelea.hud:
		pelea.hud.bocadillos.decir(e, tr("BILLETE_AVISO"), 1.2)
		if not Partida.d.tutoriales.has("billete"):
			Partida.d.tutoriales["billete"] = true
			pelea.hud.mostrar_tutorial(tr("TUTORIAL_BILLETE"), 6.0)


## El jugador le ha dado al billete en el aire: el matón se queda en el suelo.
func golpeado(b: BilleteVolando) -> void:
	golpeados += 1
	_en_el_aire.erase(b)
	if pelea and is_instance_valid(b.enemigo):
		pelea.contar_vencido(b.enemigo)


## El billete ha llegado: el matón se levanta con media vida (una vez).
func llegado(b: BilleteVolando) -> void:
	_en_el_aire.erase(b)
	var e := b.enemigo
	if pelea == null or not is_instance_valid(e):
		return
	if e.caido_del_todo or pelea.fase != "pelea":
		pelea.contar_vencido(e)
		return
	levantados += 1
	e.revivir(Numeros.f("billete", "vida_levantarse"))
	e.levantado_con_billete = true
	Sonido.efecto("moneda", 0.0, 1.2)
	if pelea.hud:
		pelea.hud.bocadillos.decir(e, tr("BILLETE_LEVANTA"), 1.4)


## Pruebas (F6): tumba al matón libre más cercano y le tiran un billete.
func provocar(cosa: String) -> void:
	if cosa != "billete" or pelea == null:
		return
	var mejor: Enemigo = null
	for e in pelea.enemigos_activos():
		if e.extra or e == pelea.jefe or e.levantado_con_billete:
			continue
		if mejor == null or e.global_position.distance_to(pelea.jugador.global_position) < mejor.global_position.distance_to(pelea.jugador.global_position):
			mejor = e
	if mejor == null:
		return
	if pelea.jefe != null:
		# Con el jefe en la pelea no hay billetes: se dice y no pasa nada.
		if pelea.hud:
			pelea.hud.bocadillos.decir(mejor, tr("BILLETE_NO_CON_JEFE"), 1.4)
		return
	forzar = true
	mejor.vida = 0.0
	mejor.morir(Vector3.FORWARD, "normal")


## El billete que vuela del público al caído. Se le puede pegar.
class BilleteVolando:
	extends Node3D

	var billetes: Billetes
	var enemigo: Enemigo
	var radio_golpe := 0.5
	var _malla: MeshInstance3D
	var _activo := true

	func _ready() -> void:
		add_to_group("golpeable")
		add_to_group("objetivo_pelea")
		_malla = Materiales.malla_con(ModelosObjetos.cayetano("billete"), Materiales.personaje(), false)
		_malla.scale = Vector3.ONE * 2.2
		add_child(_malla)

	func volar(desde: Vector3, hasta: Vector3, segundos: float) -> void:
		global_position = desde
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			if not _activo:
				return
			var p := desde.lerp(hasta, t)
			p.y += sin(t * PI) * 1.4
			global_position = p
			_malla.rotation = Vector3(sin(t * 9.0) * 0.6, t * 8.0, cos(t * 7.0) * 0.4)
			, 0.0, 1.0, segundos)
		tw.tween_callback(func() -> void:
			if _activo:
				_activo = false
				billetes.llegado(self)
				queue_free())

	func se_puede_golpear() -> bool:
		return _activo

	func recibir_golpe(_cantidad: float, _desde: Node3D, _tipo: String = "normal") -> bool:
		if not _activo:
			return false
		_activo = false
		billetes.golpeado(self)
		Efectos.lanzar_objeto(get_parent(), _malla.mesh, global_position, Vector3(randf_range(-2, 2), 5, randf_range(-2, 2)), 1.0)
		Sonido.efecto("zas", 0.0, 1.4)
		queue_free()
		return true
