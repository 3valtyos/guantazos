class_name MartilloVolador
extends Node3D
## El guante martillo en vuelo ([DOC] Superhéroes): sale de la mano hacia
## donde se apunta (o hacia el rival más cercano en el cono), hasta 8 m o
## hasta dar a alguien, y vuelve a la mano. Pega a la ida y a la vuelta (a
## cada rival, una vez en cada sentido). Mientras vuela, esa mano está vacía.
## Siempre vuelve: va a buscar la mano esté donde esté, y si algo lo corta
## (fin de la pelea, se borra), la mano recupera el guante igual.
## Números en [guantes] trueno_*.

static var en_vuelo := 0  ## martillos volando ahora (pruebas)
static var lanzados := 0  ## estadísticas (pruebas)
static var vueltos := 0
static var golpes_ida := 0
static var golpes_vuelta := 0

var jugador: Jugador
var lado := "d"
var id_guante := "trueno"
var dano := 10.0
var _malla: MeshInstance3D
var _dir := Vector3.FORWARD
var _recorrido := 0.0
var _alcance := 8.0
var _volviendo := false
var _vivo := 0.0
var _tocados_ida := {}
var _tocados_vuelta := {}
var _entregado := false


static func lanzar(j: Jugador, mano: String, id: String, dir: Vector3, dano_golpe: float) -> MartilloVolador:
	var m := MartilloVolador.new()
	m.jugador = j
	m.lado = mano
	m.id_guante = id
	m.dano = dano_golpe
	m._dir = dir.normalized()
	m._alcance = Numeros.f("guantes", "trueno_alcance")
	j.get_parent().add_child(m)
	m.global_position = j.punos.mano[mano].global_position
	m._malla = MeshInstance3D.new()
	m._malla.mesh = ModelosObjetos.guante_fp(id, mano == "d")
	m._malla.material_override = j.punos.mat
	m._malla.scale = Vector3.ONE * 1.1
	m.add_child(m._malla)
	m.look_at(m.global_position + m._dir, Vector3.UP)
	en_vuelo += 1
	lanzados += 1
	j.punos.soltar_guante(mano)
	Sonido.efecto("martillo_vuelo", -2.0)
	return m


func _physics_process(delta: float) -> void:
	if not is_instance_valid(jugador):
		queue_free()
		return
	_vivo += delta
	var vel := Numeros.f("guantes", "trueno_velocidad")
	# Gira sobre sí mismo como un martillo lanzado.
	_malla.rotate_x(-delta * 18.0)
	if not _volviendo:
		var paso := vel * delta
		global_position += _dir * paso
		_recorrido += paso
		if _golpear(_tocados_ida, false) or _recorrido >= _alcance or _choca_pared():
			_volver()
	else:
		# Vuelve a la mano, esté donde esté (cada vez más rápido).
		var hacia := jugador.punos.mano[lado].global_position as Vector3
		var off := hacia - global_position
		var paso := vel * (1.2 + _vivo * 0.6) * delta
		_golpear(_tocados_vuelta, true)
		if off.length() <= maxf(paso, 0.35):
			_entregar()
			return
		global_position += off.normalized() * paso
	# Si algo raro pasa, a los 3 s vuelve sí o sí.
	if _vivo > 3.0:
		_entregar()


func _volver() -> void:
	if _volviendo:
		return
	_volviendo = true
	_vivo = minf(_vivo, 1.0)


func _choca_pared() -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position - _dir * 0.3, global_position + _dir * 0.3, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return not r.is_empty()


## Pega a los rivales que estén a su paso (una vez a cada uno en cada sentido).
func _golpear(tocados: Dictionary, vuelta: bool) -> bool:
	var dio := false
	var radio := Numeros.f("guantes", "trueno_radio")
	for n in get_tree().get_nodes_in_group("enemigo"):
		if tocados.has(n) or not n.has_method("se_puede_golpear") or not n.se_puede_golpear():
			continue
		var e := n as Node3D
		var off := e.global_position + Vector3(0, 1.0, 0) - global_position
		off.y *= 0.5
		var r := radio + float(e.get("radio_golpe") if e.get("radio_golpe") != null else 0.3)
		if off.length() > r:
			continue
		tocados[n] = true
		jugador.zona_golpe = "cara"
		var acerto: bool = n.recibir_golpe(dano, jugador, "martillo")
		dio = true
		if acerto:
			jugador.golpe_acertado.emit(n, dano)
			jugador.r.acierto()
			if vuelta:
				golpes_vuelta += 1
			else:
				golpes_ida += 1
			Sonido.efecto("golpe_fuerte", 0.0, 0.9)
			Efectos.impacto(get_parent(), global_position, -_dir, true)
			jugador.camara.temblor(0.25)
			Tiempo.parada(Numeros.f("sensacion", "parada_medio"))
		else:
			Sonido.efecto("bloqueo", -2.0)
	return dio


func _entregar() -> void:
	if _entregado:
		return
	_entregado = true
	en_vuelo -= 1
	vueltos += 1
	if is_instance_valid(jugador):
		jugador.punos.recoger_guante(lado, id_guante)
		Sonido.efecto("agarre", -4.0, 0.8)
	queue_free()


func _exit_tree() -> void:
	# Si lo borran por el camino (fin de la pelea, cambio de escena), la mano
	# recupera su guante igual.
	if not _entregado:
		_entregado = true
		en_vuelo -= 1
		vueltos += 1
		if is_instance_valid(jugador) and jugador.is_inside_tree():
			jugador.punos.recoger_guante(lado, id_guante)
