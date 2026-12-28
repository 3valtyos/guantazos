class_name ArenaOjos
extends Node
## Regla de Playa ([DOC] capítulo 3 provisional): arena en los ojos. Cae de
## golpe, con una ráfaga de viento o porque un matón la levanta, y tapa un
## 70 % de la pantalla. Se limpia agitando la cámara (0,7 s) o, si en opciones
## está activado, con una tecla. Si no se limpia, se va sola a los 6 s.
## Nunca cae en cámara lenta. Números en numeros.cfg, sección [arena].
## La boina de Jubilados ([DOC] «ciega igual que la arena») es esto mismo con
## la sección [boina]: no cae sola (automatica = false), la lanza un matón.

var pelea: Pelea
var seccion := "arena"
var automatica := true
var capa: ColorRect
var en_pantalla := false
## Estadísticas (pruebas)
var caidas := 0
var limpiadas_agitando := 0
var limpiadas_tecla := 0
var solas := 0
var caidas_en_lento := 0

var _siguiente := 0.0
var _t_pantalla := 0.0  ## tiempo real con arena puesta
var _agitado := 0.0  ## segundos agitando la cámara
var _cobertura := 0.0  ## lo que tapa ahora (0..cobertura)
var _saliendo := 0.0  ## > 0: se está yendo
var _giro_ant := Vector2.ZERO
var _signo_ant := 0.0
var _t_desde_cambio := 99.0
var _pendiente := 0.0  ## > 0: un matón la está levantando; cae al llegar a 0
var _mat: ShaderMaterial

const SHADER := """
shader_type canvas_item;
uniform float umbral = 0.417;
uniform float semilla = 0.0;
uniform float bajar = 0.0;
uniform vec2 aspecto = vec2(1.7778, 1.0);
uniform int modo = 0; // 0 arena, 1 boina
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV;
	uv.y -= bajar;
	vec2 p = uv * aspecto * 2.6 + vec2(semilla * 7.3, semilla * 3.1);
	float n = vn(p) * 0.55 + vn(p * 2.1) * 0.3 + vn(p * 4.3) * 0.15;
	float a = smoothstep(umbral, umbral + 0.03, n);
	// Grano de arena: motas por bloques de 3 píxeles, en tonos de arena.
	vec2 g = floor(FRAGCOORD.xy / 3.0);
	float r = h(g + semilla);
	vec3 col = mix(vec3(0.93, 0.8, 0.55), vec3(0.78, 0.62, 0.38), r);
	col = mix(col, vec3(1.0, 0.95, 0.8), step(0.93, r));
	if (modo == 1) {
		// Boina: paño oscuro con espiga de tweed.
		vec2 q = floor(FRAGCOORD.xy / 4.0);
		float espiga = step(0.5, fract((q.x + abs(mod(q.y, 8.0) - 4.0)) / 4.0));
		col = mix(vec3(0.16, 0.15, 0.18), vec3(0.26, 0.24, 0.27), espiga) * (0.9 + 0.2 * r);
	}
	// Más oscura en el borde de cada mancha, como arena húmeda pegada.
	col *= 0.82 + 0.18 * smoothstep(umbral, umbral + 0.12, n);
	COLOR = vec4(col, a * 0.97);
}
"""


func montar(p: Pelea) -> void:
	pelea = p
	_siguiente = Numeros.f(seccion, "primera_tras") if automatica else 1e9
	if pelea.hud:
		capa = ColorRect.new()
		capa.set_anchors_preset(Control.PRESET_FULL_RECT)
		capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = SHADER
		_mat.shader = sh
		_mat.set_shader_parameter("modo", 1 if seccion == "boina" else 0)
		capa.material = _mat
		capa.visible = false
		# Debajo de todo el HUD: los avisos de esquiva y las barras se siguen viendo.
		pelea.hud.raiz.add_child(capa)
		pelea.hud.raiz.move_child(capa, 0)


func _exit_tree() -> void:
	if capa and is_instance_valid(capa):
		capa.queue_free()


func _process(_delta: float) -> void:
	if pelea == null or not is_instance_valid(pelea):
		return
	var dt := Tiempo.real_delta
	if pelea.fase != "pelea":
		if en_pantalla:
			_quitar("")
		_dibujar()
		return
	# Un matón la levanta: cae al terminar el gesto (si no hay cámara lenta).
	if _pendiente > 0.0:
		_pendiente -= dt
		if _pendiente <= 0.0:
			_caer()
	if not en_pantalla and _pendiente <= 0.0:
		# El reloj no corre en cámara lenta: allí nunca cae.
		if not Tiempo.lento and automatica:
			_siguiente -= dt
			if _siguiente <= 0.0:
				_lanzar()
	elif en_pantalla:
		_t_pantalla += dt
		_limpiar(dt)
		if en_pantalla and _t_pantalla >= Numeros.f(seccion, "segundos_sola"):
			solas += 1
			_quitar("sola")
	_dibujar()


## Elige de dónde viene: un matón cerca y delante la levanta; si no, el viento.
func _lanzar() -> void:
	_siguiente = randf_range(Numeros.f(seccion, "entre_min"), Numeros.f(seccion, "entre_max"))
	var j := pelea.jugador
	var maton: Enemigo = null
	var mejor := Numeros.f(seccion, "distancia_maton")
	for e in pelea.enemigos_activos():
		if e.es_jefe or e.estado in ["golpe", "aviso", "aturdido", "ko"]:
			continue
		var d := e.global_position.distance_to(j.global_position)
		if d < mejor:
			mejor = d
			maton = e
	if maton and randf() < Numeros.f(seccion, "prob_maton"):
		_maton_levanta(maton)
	else:
		_rafaga()


func _rafaga() -> void:
	var j := pelea.jugador
	Sonido.efecto("viento", 2.0)
	var lado := j.global_basis.x * (1.0 if randf() < 0.5 else -1.0)
	var cara := j.global_position + Vector3(0, 1.5, 0) - j.global_basis.z * 0.6
	Efectos.arena(pelea, cara + lado * 3.0, -lado, 40)
	_pendiente = 0.25


func _maton_levanta(e: Enemigo) -> void:
	e.cuerpo.pose(Poses.mezclar(Poses.lanzar(), {"torso": Vector3(30, 0, 0)}), 0.12)
	e.cuerpo.aplastar(2.0)
	var j := pelea.jugador
	var hacia := (j.global_position + Vector3(0, 1.5, 0)) - (e.global_position + Vector3(0, 0.3, 0))
	Efectos.arena(pelea, e.global_position + Vector3(0, 0.3, 0) - e.global_basis.z * 0.4, hacia.normalized(), 30)
	Sonido.efecto("zas", -4.0, 0.8)
	_pendiente = 0.3


func _caer(forzar: bool = false) -> void:
	if Tiempo.lento and not forzar:
		# [DOC] nunca cae en cámara lenta: se queda en el aire y no llega.
		caidas_en_lento += 1
		return
	caidas += 1
	en_pantalla = true
	_t_pantalla = 0.0
	_agitado = 0.0
	_saliendo = 0.0
	_cobertura = Numeros.f(seccion, "cobertura")
	if _mat:
		_mat.set_shader_parameter("semilla", randf() * 10.0)
	pelea.jugador.camara.temblor(0.25)
	Sonido.efecto("caida", -10.0, 1.6)
	var tut := seccion.to_upper()
	if pelea.hud and not Partida.d.tutoriales.has(seccion):
		Partida.d.tutoriales[seccion] = true
		if Ajustes.arena_con_tecla:
			pelea.hud.mostrar_tutorial(tr("TUTORIAL_%s_TECLA" % tut) % Ajustes.nombre_tecla("limpiar_arena"), 5.0)
		else:
			pelea.hud.mostrar_tutorial(tr("TUTORIAL_" + tut), 5.0)


## Agitar: girar la cámara rápido cambiando de sentido. Se mide el giro del
## jugador, así vale con ratón o con lo que mueva la cámara.
func _limpiar(dt: float) -> void:
	if Ajustes.arena_con_tecla and Input.is_action_just_pressed("limpiar_arena"):
		limpiadas_tecla += 1
		_quitar("tecla")
		return
	var j := pelea.jugador
	var giro := Vector2(j.rotation.y, j.cabeza.rotation.x)
	var d := giro - _giro_ant
	d.x = wrapf(d.x, -PI, PI)
	_giro_ant = giro
	if dt <= 0.0:
		return
	var vel := d.length() / dt
	_t_desde_cambio += dt
	var s := signf(d.x if absf(d.x) >= absf(d.y) else d.y)
	if vel > Numeros.f(seccion, "velocidad_agitar") and s != 0.0:
		if _signo_ant != 0.0 and s != _signo_ant:
			_t_desde_cambio = 0.0
		_signo_ant = s
		if _t_desde_cambio < Numeros.f(seccion, "ventana_cambio"):
			_agitado += dt
	var falta := Numeros.f(seccion, "segundos_agitar")
	_cobertura = Numeros.f(seccion, "cobertura") * (1.0 - clampf(_agitado / falta, 0.0, 1.0) * 0.6)
	if _agitado >= falta:
		limpiadas_agitando += 1
		_quitar("agitar")


func _quitar(_como: String) -> void:
	en_pantalla = false
	_saliendo = 1.0
	_agitado = 0.0
	_t_pantalla = 0.0


func _dibujar() -> void:
	if capa == null:
		return
	if _saliendo > 0.0:
		_saliendo = maxf(_saliendo - Tiempo.real_delta * 3.0, 0.0)
	var c := _cobertura if en_pantalla else _cobertura * _saliendo
	capa.visible = c > 0.01
	if not capa.visible:
		return
	# Umbral del ruido para tapar la fracción c de la pantalla (aprox. normal).
	var q := clampf(1.0 - c, 0.01, 0.99)
	var z := log(q / (1.0 - q)) / 1.702
	_mat.set_shader_parameter("umbral", 0.485 + 0.132 * z)
	_mat.set_shader_parameter("bajar", (1.0 - _saliendo) * 0.25 if not en_pantalla else 0.0)
	var tam := capa.size
	if tam.y > 0.0:
		_mat.set_shader_parameter("aspecto", Vector2(tam.x / tam.y, 1.0))


## La boina: le da en la cara al jugador (aunque sea en cámara lenta: el
## golpe ya ha llegado).
func cegar() -> void:
	if not en_pantalla:
		_caer(true)


## Pruebas: F6 lanza la arena ya.
func provocar(cosa: String) -> void:
	if cosa == "regla" and not en_pantalla and automatica:
		_siguiente = 0.0
		_lanzar()
