class_name CaidaObjetos
extends Node3D
## Regla de Obras ([DOC] capítulo 2 provisional): caen objetos desde arriba.
## Una sombra roja crece en el suelo durante 2 s y después cae el objeto.
## Daña a todos los que estén dentro (jugador y matones) menos a El del
## Casco. Nunca hay más de 2 sombras, y siempre queda sitio para salir:
## los centros se separan lo bastante para que dos sombras no cierren el paso.
## Pelea la crea cuando opciones.objetos_caen es true.

const OBJETOS := ["ladrillos", "cubo", "saco", "tablon"]

var pelea: Pelea
var sombras: Array[Dictionary] = []  ## {nodo, pos, t, objeto}
var activa := true  ## false en la fase de la grúa ([DOC] allí no hay sombras)
var _siguiente := 0.0
var caidas := 0  ## objetos que han caído (para las pruebas)
var aciertos_matones := 0
var aciertos_jugador := 0

static var _shader: Shader


func _ready() -> void:
	_siguiente = Numeros.f("caida", "primera_tras")


func _physics_process(delta: float) -> void:
	if pelea == null or not is_instance_valid(pelea):
		return
	if pelea.fase == "fin":
		_limpiar()
		return
	var dentro := false
	if pelea.fase == "pelea":
		if activa:
			_siguiente -= delta
			if _siguiente <= 0.0:
				_siguiente = randf_range(Numeros.f("caida", "entre_objetos_min"), Numeros.f("caida", "entre_objetos_max"))
				soltar()
		for s in sombras.duplicate():
			_avanzar(s, delta)
		dentro = jugador_dentro()
	if pelea.hud and pelea.hud.casco:
		pelea.hud.casco.activo = dentro


## Pruebas (F6): una sombra ahora mismo, si cabe.
func provocar(cosa: String) -> void:
	if cosa == "regla":
		soltar()


func jugador_dentro() -> bool:
	var r := Numeros.f("caida", "radio_sombra")
	for s in sombras:
		if _dist_plana(pelea.jugador.global_position, s.pos) < r * _escala(s):
			return true
	return false


## Pone una sombra nueva (sobre el jugador casi siempre). Devuelve false si no cabe.
func soltar(en: Variant = null) -> bool:
	if sombras.size() >= Numeros.i("caida", "maximo_sombras"):
		return false
	var r := Numeros.f("caida", "radio_sombra")
	var pos := Vector3.ZERO
	var valida := false
	for intento in 10:
		if en is Vector3:
			pos = en
		elif randf() < Numeros.f("caida", "prob_sobre_jugador"):
			var a := randf() * TAU
			pos = pelea.jugador.global_position + Vector3(sin(a), 0, cos(a)) * randf() * Numeros.f("caida", "desvio_sobre_jugador")
		else:
			var a := randf() * TAU
			pos = pelea.centro + Vector3(sin(a), 0, cos(a)) * randf() * maxf(pelea.radio - r - 0.3, 0.5)
		var off := pos - pelea.centro
		off.y = 0
		if off.length() > pelea.radio - 0.6:
			pos = pelea.centro + off.normalized() * (pelea.radio - 0.6)
		pos.y = pelea.centro.y
		valida = true
		for s in sombras:
			if _dist_plana(pos, s.pos) < Numeros.f("caida", "separacion_sombras"):
				valida = false
				break
		if valida:
			break
		en = null
	if not valida:
		return false
	var nodo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(2, 2)
	nodo.mesh = plano
	nodo.material_override = _material()
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	nodo.global_position = pos + Vector3(0, 0.13, 0)
	nodo.scale = Vector3.ONE * 0.01
	sombras.append({"nodo": nodo, "pos": pos, "t": 0.0, "objeto": null, "tipo": OBJETOS.pick_random()})
	Sonido.efecto("aviso", -10.0, 0.7)
	if pelea.hud and not Partida.d.tutoriales.has("caen_objetos"):
		Partida.d.tutoriales["caen_objetos"] = true
		pelea.hud.mostrar_tutorial(tr("TUTORIAL_CAEN_OBJETOS"), 5.0)
	return true


func _escala(s: Dictionary) -> float:
	var k := clampf(s.t / Numeros.f("caida", "segundos_sombra"), 0.0, 1.0)
	return lerpf(0.35, 1.0, 1.0 - pow(1.0 - k, 2.0))


func _avanzar(s: Dictionary, delta: float) -> void:
	var total := Numeros.f("caida", "segundos_sombra")
	var caida := Numeros.f("caida", "segundos_caida")
	s.t += delta
	var r := Numeros.f("caida", "radio_sombra") * _escala(s)
	var nodo: MeshInstance3D = s.nodo
	nodo.scale = Vector3(r, 1, r)
	(nodo.material_override as ShaderMaterial).set_shader_parameter("progreso", clampf(s.t / total, 0.0, 1.0))
	if s.objeto == null and s.t >= total - caida:
		var o := MeshInstance3D.new()
		o.mesh = ModelosObjetos.objeto_obra(s.tipo)
		o.material_override = Materiales.escenario()
		add_child(o)
		o.rotation = Vector3(randf() * 0.6, randf() * TAU, randf() * 0.6)
		s.objeto = o
	if s.objeto:
		var k := clampf((s.t - (total - caida)) / caida, 0.0, 1.0)
		var o: MeshInstance3D = s.objeto
		o.global_position = s.pos + Vector3(0, Numeros.f("caida", "altura_caida") * (1.0 - k * k) + 0.05, 0)
		o.rotation.x += delta * 4.0
	if s.t >= total:
		_impacto(s)


func _impacto(s: Dictionary) -> void:
	sombras.erase(s)
	caidas += 1
	var r := Numeros.f("caida", "radio_sombra")
	var pos: Vector3 = s.pos
	var o: MeshInstance3D = s.objeto
	# Quien esté dentro se lo lleva.
	if _dist_plana(pelea.jugador.global_position, pos) < r:
		aciertos_jugador += 1
		pelea.jugador.recibir_golpe(Numeros.f("caida", "dano_jugador"), null, "")
	for e in pelea.enemigos_activos():
		if _dist_plana(e.global_position, pos) < r:
			if e.recibir_golpe(Numeros.f("caida", "dano_maton"), o, "objeto"):
				aciertos_matones += 1
	# Golpe, polvo y pedazos.
	Efectos.polvo(self, pos + Vector3(0, 0.1, 0), 26)
	Sonido.efecto("caida", 2.0, 0.8)
	Sonido.efecto("romper", -2.0, 0.9)
	var cerca := _dist_plana(pelea.jugador.global_position, pos)
	pelea.jugador.camara.temblor(clampf(0.6 - cerca * 0.08, 0.1, 0.6))
	var col := Color(0.72, 0.32, 0.22)
	match s.tipo:
		"cubo":
			col = Color(0.3, 0.55, 0.85)
		"saco":
			col = Color(0.85, 0.83, 0.78)
		"tablon":
			col = Color(0.7, 0.52, 0.3)
	for k in 6:
		Efectos.lanzar_objeto(self, ModelosObjetos.cubito(col), pos + Vector3(0, 0.2, 0),
			Vector3(randf_range(-3, 3), randf_range(2, 4.5), randf_range(-3, 3)) * 0.8, 0.8)
	(s.nodo as Node).queue_free()
	if o:
		o.global_position = pos + Vector3(0, 0.05, 0)
		var tw := o.create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(o, "scale", Vector3(1, 0.01, 1), 0.3)
		tw.tween_callback(o.queue_free)


func _limpiar() -> void:
	for s in sombras:
		(s.nodo as Node).queue_free()
		if s.objeto:
			(s.objeto as Node).queue_free()
	sombras.clear()
	if pelea and pelea.hud and pelea.hud.casco:
		pelea.hud.casco.activo = false


func _exit_tree() -> void:
	if pelea and is_instance_valid(pelea) and pelea.hud and pelea.hud.casco:
		pelea.hud.casco.activo = false


static func _dist_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float progreso = 0.0;
void fragment() {
	float d = distance(UV, vec2(0.5)) * 2.0;
	if (d > 1.0) discard;
	float borde = smoothstep(0.82, 0.96, d) * (1.0 - smoothstep(0.96, 1.0, d));
	float pulso = 0.5 + 0.5 * sin(TIME * (8.0 + progreso * 18.0));
	float relleno = 0.28 + 0.32 * progreso + 0.1 * pulso;
	ALBEDO = mix(vec3(0.9, 0.05, 0.03), vec3(1.0, 0.25, 0.15), borde);
	ALPHA = max(relleno * (1.0 - d * 0.35), borde * 0.95);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shader
	return m
