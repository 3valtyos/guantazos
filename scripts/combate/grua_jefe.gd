class_name GruaJefe
extends Node3D
## Fase 1 del jefe de Obras ([DOC] capítulo 2 provisional): el capataz está
## dentro de la grúa y el jugador golpea la puerta hasta romperla. La bola de
## demolición va y viene: una pasada cada 6 s con 1 s de aviso, daño 25. Se
## esquiva siempre agachándose (S). Si llega por detrás, le toca la espalda y
## el jugador se gira solo, como con el empujón ([DOC]: mismo giro).

signal puerta_rota

var pelea: Pelea
var puerta: PuertaGrua
var bola: MeshInstance3D
var cable: Linea3D
var punta := Vector3.ZERO  ## de donde cuelga el cable
var rect_grua := Rect2()  ## planta de la grúa: la bola no la atraviesa
var normal := Vector3.BACK
var ataque: Ataque = null
var activa := true
var pasadas := 0
var esquivadas := 0
var aciertos := 0
var por_detras := 0

var _estado := "parada"  ## parada, subiendo, pasando, volviendo
var _t := 0.0
var _siguiente := 0.0
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _impacto := Vector3.ZERO
var _reposo := Vector3.ZERO
var _resuelto := false


func montar(p: Pelea, pos_puerta: Vector3, n: Vector3, punta_grua: Vector3, rect: Rect2 = Rect2()) -> void:
	pelea = p
	punta = punta_grua
	normal = n
	rect_grua = rect.grow(1.5) if rect.has_area() else Rect2()
	puerta = PuertaGrua.new()
	p.add_child(puerta)
	puerta.montar(pos_puerta, n)
	puerta.rota.connect(func() -> void:
		activa = false
		_cancelar()
		puerta_rota.emit())
	bola = MeshInstance3D.new()
	bola.mesh = ModelosObjetos.bola_demolicion()
	bola.material_override = Materiales.escenario()
	add_child(bola)
	cable = Linea3D.new(0.06, Color(0.12, 0.12, 0.13))
	add_child(cable)
	# En reposo cuelga a un lado del corro, alta.
	var lado := Vector3(n.z, 0, -n.x)
	_reposo = Vector3(punta.x, 0, punta.z) + lado * 4.0 + Vector3(0, 5.0, 0)
	bola.global_position = _reposo
	_siguiente = Numeros.f("grua", "primera_pasada")


func _physics_process(delta: float) -> void:
	if pelea == null or not is_instance_valid(pelea):
		return
	if pelea.fase == "fin":
		_cancelar()
		return
	if pelea.fase != "pelea":
		_cable()
		return
	_t += delta
	match _estado:
		"parada":
			bola.global_position = _reposo + Vector3(sin(pelea.reloj * 0.9) * 0.6, 0, cos(pelea.reloj * 0.7) * 0.4)
			if activa:
				_siguiente -= delta
				if _siguiente <= 0.0:
					_preparar_pasada()
		"subiendo":
			var k := clampf(_t / Numeros.f("grua", "segundos_subir"), 0.0, 1.0)
			bola.global_position = _reposo.lerp(_desde, k * k * (3.0 - 2.0 * k))
			if k >= 1.0:
				_empezar_pasada()
		"pasando":
			var aviso := Numeros.f("grua", "aviso_bola")
			var u := _t / aviso  # 0 → 1 hasta el jugador, 1 → 2 hasta el otro lado
			var p: Vector3
			if u <= 1.0:
				var e := u * u  # cae acelerando, como un péndulo
				p = _desde.lerp(_impacto, e)
			else:
				var e2 := 1.0 - (2.0 - minf(u, 2.0)) * (2.0 - minf(u, 2.0))
				p = _impacto.lerp(_hasta, e2)
			bola.global_position = p
			bola.rotation.x += delta * 3.0
			if not _resuelto and ataque and pelea.reloj >= ataque.t_impacto:
				_resolver()
			if u >= 2.0:
				_estado = "volviendo"
				_t = 0.0
				_desde = bola.global_position
		"volviendo":
			var k := clampf(_t / Numeros.f("grua", "segundos_volver"), 0.0, 1.0)
			bola.global_position = _desde.lerp(_reposo, k * k * (3.0 - 2.0 * k))
			if k >= 1.0:
				_estado = "parada"
				_siguiente = Numeros.f("grua", "entre_pasadas") - Numeros.f("grua", "segundos_subir") - Numeros.f("grua", "aviso_bola") * 2.0 - Numeros.f("grua", "segundos_volver")
	_cable()


## La bola sube al punto de salida: delante, a un lado o detrás del jugador.
func _preparar_pasada() -> void:
	var j := pelea.jugador
	var adelante := -j.global_basis.z
	adelante.y = 0
	adelante = adelante.normalized()
	var r := randf()
	var dir := adelante
	if r < Numeros.f("grua", "prob_por_detras"):
		dir = -adelante
	elif r < Numeros.f("grua", "prob_por_detras") + Numeros.f("grua", "prob_de_lado"):
		dir = Vector3(adelante.z, 0, -adelante.x) * (1.0 if randf() < 0.5 else -1.0)
	var largo := Numeros.f("grua", "largo_pasada")
	# La bola no sale de dentro de la grúa: si vendría de ella, viene de un lado.
	if _largo_libre(j.global_position, dir, largo) < largo:
		dir = Vector3(normal.z, 0, -normal.x) * (1.0 if randf() < 0.5 else -1.0)
		if _largo_libre(j.global_position, dir, largo) < largo:
			dir = -dir
	# Y al otro lado sube antes de llegar a la grúa.
	var salida := _largo_libre(j.global_position, -dir, largo)
	# A la altura de la cabeza de pie; agachado (S) pasa por encima.
	_impacto = j.global_position + Vector3(0, Numeros.f("grua", "altura_bola"), 0)
	_desde = _impacto + dir * largo + Vector3(0, Numeros.f("grua", "altura_salida"), 0)
	_hasta = _impacto - dir * salida + Vector3(0, Numeros.f("grua", "altura_salida") * salida / largo + 1.0, 0)
	_estado = "subiendo"
	_t = 0.0


## Metros libres desde "desde" en la dirección "dir" antes de tocar la grúa.
func _largo_libre(desde: Vector3, dir: Vector3, largo: float) -> float:
	if not rect_grua.has_area():
		return largo
	for k in range(1, 21):
		var t := largo * k / 20.0
		var q := desde + dir * t
		if rect_grua.has_point(Vector2(q.x, q.z)):
			return maxf(t - largo / 20.0, 0.5)
	return largo


func _empezar_pasada() -> void:
	var j := pelea.jugador
	pasadas += 1
	_estado = "pasando"
	_t = 0.0
	_resuelto = false
	var aviso := Numeros.f("grua", "aviso_bola")
	ataque = Ataque.new(bola, "alto", pelea.reloj + aviso, Dificultad.dano_recibido(Numeros.f("grua", "dano_bola")))
	ataque.especial = "bola"
	ataque.pos_jugador_inicio = j.global_position
	pelea.registrar_ataque(ataque)
	Sonido.efecto("aviso", -6.0, 0.6, 0.0)
	Sonido.efecto("zas", -2.0, 0.45, 0.0)
	# Si viene por detrás, le toca la espalda y se gira solo (el giro del empujón).
	var hacia := _desde - j.global_position
	hacia.y = 0
	var adelante := -j.global_basis.z
	adelante.y = 0
	if rad_to_deg(adelante.normalized().angle_to(hacia.normalized())) > Numeros.f("enemigos", "cono_frontal_grados"):
		por_detras += 1
		j.empujado(_desde)


func _resolver() -> void:
	_resuelto = true
	var a := ataque
	pelea.quitar_ataque(a)
	ataque = null
	var j := pelea.jugador
	var esquivada := a.resuelto == "esquivado" or (a.resuelto == "" and j.agachado())
	if esquivada:
		esquivadas += 1
		Sonido.efecto("zas", 0.0, 0.5)
		j.camara.temblor(0.15)
	elif j.r.vida > 0.0:
		aciertos += 1
		# Rebota en el jugador hacia arriba en vez de atravesarle.
		_impacto = bola.global_position
		_hasta = _impacto + (_hasta - _impacto).normalized() * 2.0 + Vector3(0, 4.0, 0)
		j.recibir_golpe(a.dano, null, "alto")
		j.camara.temblor(0.6)
		Sonido.efecto("golpe_fuerte", 2.0, 0.6)


func _cancelar() -> void:
	if ataque and pelea and is_instance_valid(pelea):
		pelea.quitar_ataque(ataque)
	ataque = null
	if _estado != "parada":
		_estado = "volviendo"
		_t = 0.0
		_desde = bola.global_position if bola else _reposo


func _cable() -> void:
	if bola == null:
		return
	cable.tender(bola.global_position + Vector3(0, 0.75, 0), punta)


## Pruebas (F6/F7 no aplican aquí): fuerza una pasada ya.
func provocar(cosa: String) -> void:
	if cosa == "bola" and _estado == "parada":
		_preparar_pasada()
