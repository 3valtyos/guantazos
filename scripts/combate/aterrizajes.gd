class_name Aterrizajes
extends Node3D
## Regla de Superhéroes ([DOC] capítulo 8 provisional): a veces uno de los
## matones que quedan llega volando desde las azoteas.
## Aviso: un silbido y una sombra que crece en el suelo durante 1,5 s (da
## tiempo de sobra a salir andando: la sombra mide 1,6 m de radio y se anda a
## 3 m/s). Al caer hace 20 de daño a quien pille debajo y se queda 1 s con la
## rodilla en el suelo: un golpe en ese tiempo lo tumba.
## Uno por pelea y dos contra el jefe. Los que caen son matones de la propia
## pelea (Pelea los aparta al empezar), así que el contador cuadra.
## Números en [aterrizaje].

var pelea: Pelea
var pendientes: Array[String] = []  ## los que aún tienen que caer
var cayendo := {}  ## el que está en el aire: {tipo, pos, t, sombra, figura, desde, extra}
var _espera := 0.0
## Estadísticas (pruebas)
var caidos := 0
var aciertos_jugador := 0
var esquivados := 0
var avisos: Array[Dictionary] = []  ## {pos, distancia_al_empezar, distancia_al_caer, control}


func montar(p: Pelea, tipos: Array[String]) -> void:
	pelea = p
	pendientes = tipos
	_espera = randf_range(Numeros.f("aterrizaje", "primera_tras_min"), Numeros.f("aterrizaje", "primera_tras_max"))


## Cuántos faltan por caer (contando el que está en el aire).
func faltan() -> int:
	return pendientes.size() + (0 if cayendo.is_empty() else 1)


## Contra el jefe caen cuando ya está él; en la calle, en cualquier momento.
func _se_puede() -> bool:
	if pelea.fase != "pelea":
		return false
	if pelea.opciones.has("jefe") and (pelea.jefe == null or not is_instance_valid(pelea.jefe)):
		return false
	return not pelea.jugador.agarrado()


func _physics_process(delta: float) -> void:
	if pelea == null or not is_instance_valid(pelea):
		return
	if pelea.fase == "fin":
		_limpiar()
		return
	if not cayendo.is_empty():
		_avanzar(delta)
		return
	if pendientes.is_empty() or not _se_puede():
		return
	_espera -= delta
	# Si ya no queda nadie más en pie, cae enseguida: la pelea espera por él.
	if _espera <= 0.0 or pelea.enemigos_activos().is_empty():
		soltar()


## Pruebas (F6): cae uno ahora. Si ya no queda ninguno por caer, cae uno de
## más (no cuenta en el barrio), para poder probarlo cuando se quiera.
func provocar(cosa: String) -> void:
	if cosa != "regla" or not cayendo.is_empty():
		return
	if pendientes.is_empty():
		var tipos: Array = Barrios.valor(str(Partida.d.barrio_actual), "personajes", "matones", ["capa"])
		_empezar(str(tipos.pick_random()), true)
	else:
		soltar()


func soltar() -> void:
	if pendientes.is_empty() or not cayendo.is_empty():
		return
	_empezar(pendientes.pop_front(), false)
	_espera = randf_range(Numeros.f("aterrizaje", "entre_min"), Numeros.f("aterrizaje", "entre_max"))


func _empezar(tipo: String, extra: bool) -> void:
	var j := pelea.jugador
	var a := randf() * TAU
	var pos := j.global_position + Vector3(sin(a), 0, cos(a)) * randf() * Numeros.f("aterrizaje", "desvio")
	var off := pos - pelea.centro
	off.y = 0
	var r := Numeros.f("aterrizaje", "radio")
	if off.length() > pelea.radio - 1.0:
		pos = pelea.centro + off.normalized() * (pelea.radio - 1.0)
	pos.y = pelea.centro.y
	var sombra := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(2, 2)
	sombra.mesh = plano
	sombra.material_override = CaidaObjetos._material()
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sombra)
	sombra.global_position = pos + Vector3(0, 0.13, 0)
	sombra.scale = Vector3.ONE * 0.01
	# Salta desde una azotea: llega en diagonal desde fuera del círculo.
	var b := randf() * TAU
	var desde := pos + Vector3(sin(b), 0, cos(b)) * 14.0 + Vector3(0, Numeros.f("aterrizaje", "altura"), 0)
	var figura := Cuerpo.new()
	add_child(figura)
	figura.construir(Aspectos.de(tipo))
	figura.visible = false
	figura.pose(Poses.mezclar(Poses.reposo(), {
		"hombro_d": Vector3(170, 0, 10), "codo_d": Vector3(10, 0, 0), "hombro_i": Vector3(-30, 0, -40),
		"pierna_d": Vector3(30, 0, 0), "rodilla_d": Vector3(-60, 0, 0), "pierna_i": Vector3(-10, 0, 0)}), 0.0)
	cayendo = {"tipo": tipo, "pos": pos, "t": 0.0, "sombra": sombra, "figura": figura, "desde": desde, "extra": extra}
	avisos.append({"pos": pos, "distancia_al_empezar": _plana(j.global_position, pos), "distancia_al_caer": -1.0, "control": j.control})
	Sonido.efecto("silbido_caida", -2.0, 1.0, 0.0)
	if pelea.hud and not Partida.d.tutoriales.has("aterrizaje"):
		Partida.d.tutoriales["aterrizaje"] = true
		pelea.hud.mostrar_tutorial(tr("TUTORIAL_ATERRIZAJE"), 5.0)


func _avanzar(delta: float) -> void:
	var total := Numeros.f("aterrizaje", "segundos_aviso")
	var caida := Numeros.f("aterrizaje", "segundos_caida")
	cayendo.t += delta
	var k := clampf(cayendo.t / total, 0.0, 1.0)
	var r := Numeros.f("aterrizaje", "radio") * lerpf(0.35, 1.0, 1.0 - pow(1.0 - k, 2.0))
	var sombra: MeshInstance3D = cayendo.sombra
	sombra.scale = Vector3(r, 1, r)
	(sombra.material_override as ShaderMaterial).set_shader_parameter("progreso", k)
	var figura: Cuerpo = cayendo.figura
	if cayendo.t >= total - caida:
		figura.visible = true
		var kc := clampf((cayendo.t - (total - caida)) / caida, 0.0, 1.0)
		var pos: Vector3 = cayendo.pos
		var p: Vector3 = (cayendo.desde as Vector3).lerp(pos, kc * kc)
		figura.global_position = p
		var hacia := pos - (cayendo.desde as Vector3)
		figura.rotation.y = atan2(-hacia.x, -hacia.z)
	if cayendo.t >= total:
		_aterriza()


func _aterriza() -> void:
	var c := cayendo
	cayendo = {}
	caidos += 1
	(c.sombra as Node).queue_free()
	(c.figura as Node).queue_free()
	var pos: Vector3 = c.pos
	var r := Numeros.f("aterrizaje", "radio")
	var j := pelea.jugador
	avisos[avisos.size() - 1]["distancia_al_caer"] = _plana(j.global_position, pos)
	if _plana(j.global_position, pos) < r:
		aciertos_jugador += 1
		j.recibir_golpe(Numeros.f("aterrizaje", "dano"), null, "")
	else:
		esquivados += 1
	var e: Enemigo
	if c.extra:
		e = pelea.crear_extra(str(c.tipo), pos)
	else:
		e = pelea._crear_enemigo(str(c.tipo), true)
	e.global_position = Vector3(pos.x, pelea.centro.y, pos.z)
	var mira := Vector3(j.global_position.x, e.global_position.y, j.global_position.z)
	if mira.distance_to(e.global_position) > 0.1:
		e.look_at(mira, Vector3.UP)
	e.en_combate = true
	e.aterrizar(Numeros.f("aterrizaje", "segundos_rodilla"))
	# Los que estén debajo también se lo llevan.
	for o in pelea.enemigos_activos():
		if o != e and o != pelea.jefe and _plana(o.global_position, pos) < r:
			o.recibir_golpe(Numeros.f("aterrizaje", "dano_matones"), e, "objeto")
	Efectos.polvo(self, pos + Vector3(0, 0.1, 0), 34)
	Sonido.efecto("caida", 3.0, 0.7)
	Sonido.efecto("golpe_fuerte", 0.0, 0.6)
	j.camara.temblor(clampf(0.7 - _plana(j.global_position, pos) * 0.08, 0.15, 0.7))
	for k in 8:
		Efectos.lanzar_objeto(self, ModelosObjetos.cubito(Color(0.5, 0.48, 0.46)), pos + Vector3(0, 0.2, 0),
			Vector3(randf_range(-3, 3), randf_range(2, 4.5), randf_range(-3, 3)) * 0.8, 0.8)
	if pelea.publico:
		pelea.publico.vitorear(1.0)


func _limpiar() -> void:
	if not cayendo.is_empty():
		(cayendo.sombra as Node).queue_free()
		(cayendo.figura as Node).queue_free()
		cayendo = {}


static func _plana(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
