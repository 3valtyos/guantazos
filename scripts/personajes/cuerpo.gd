class_name Cuerpo
extends Node3D
## Esqueleto de un personaje vóxel por piezas, con poses animadas y capas
## procedurales: respiración, andar, rebote de guardia, latigazo al recibir,
## aplastamiento elástico y balanceo de borracho.

const T := Voxel.TAM

var aspecto: Dictionary
var mat: ShaderMaterial
var j := {}  ## articulaciones (Node3D) por nombre
var mallas: Array[MeshInstance3D] = []

# Pose base animada
var _pose := {}
var _desde := {}
var _hacia := {}
var _t := 1.0
var _dur := 0.0
var _trans := Tween.TRANS_CUBIC
var _ease := Tween.EASE_OUT

# Capas procedurales
var velocidad_andar := 0.0  ## m/s, la pone quien mueve el cuerpo
## Articulaciones que no cambian con ninguna pose (el maestro de Superhéroes
## va siempre sentado en su silla de ruedas).
var pose_fija := {}
var en_guardia := false
var borracho := 0.0  ## 0..1 cuánto se tambalea
var respirar := 1.0
var risa := 0.0
var _fase_andar := 0.0
var _reloj := 0.0
var _reaccion := Vector3.ZERO  ## latigazo de cabeza y torso (grados)
var _reaccion_giro := 0.0
var _reaccion_tronco := Vector3.ZERO  ## golpe al cuerpo: se dobla
var _aplastar := 0.0
var _vel_aplastar := 0.0
var _destello := 0.0
var _brillo := 0.0


func construir(asp: Dictionary) -> void:
	aspecto = asp
	mat = Materiales.personaje()
	var p := ModelosPersonajes.piezas(asp)
	var w := ModelosPersonajes.ancho_torso(asp)
	var raiz := _art("raiz", self, Vector3.ZERO)
	var cadera := _art("cadera", raiz, Vector3(0, 11, 0) * T)
	_pieza(cadera, p.pelvis, "pelvis")
	var torso := _art("torso", cadera, Vector3(0, 2, 0) * T)
	_pieza(torso, p.torso, "torso")
	var cabeza := _art("cabeza", torso, Vector3(0, 10, 0) * T)
	_pieza(cabeza, p.cabeza, "cabeza")
	for lado in ["d", "i"]:
		var s := 1.0 if lado == "d" else -1.0
		var gr := 0.5 if int(asp.get("ancho", 0)) >= 2 else 0.0
		var hombro := _art("hombro_" + lado, torso, Vector3(s * (w + 1.3 + gr), 8.6, 0) * T)
		_pieza(hombro, p["brazo_" + lado], "brazo_" + lado)
		var codo := _art("codo_" + lado, hombro, Vector3(0, -5, 0) * T)
		_pieza(codo, p["antebrazo_" + lado], "antebrazo_" + lado)
		var mano := _art("mano_" + lado, codo, Vector3(0, -4, 0) * T)
		_pieza(mano, p["mano_" + lado], "mano_" + lado)
		var pierna := _art("pierna_" + lado, cadera, Vector3(s * (1.6 + gr), 0, 0) * T)
		_pieza(pierna, p.muslo, "muslo")
		var rodilla := _art("rodilla_" + lado, pierna, Vector3(0, -5, 0) * T)
		_pieza(rodilla, p.get("espinilla_" + lado, p.espinilla), "espinilla_" + lado if p.has("espinilla_" + lado) else "espinilla")
	if asp.get("bajo_el_brazo", "") == "cojin":
		# El cojín de palco, siempre bajo el brazo izquierdo (Don Palco).
		var cojin := Materiales.malla_con(ModelosObjetos.futbol("cojin"), mat)
		cojin.position = Vector3(-(w + 1.5), 3.5, 0) * T
		cojin.rotation_degrees = Vector3(0, 0, 80)
		j.torso.add_child(cojin)
	scale = Vector3.ONE * float(asp.get("escala", 1.0))
	for k in Poses.ARTICULACIONES:
		_pose[k] = Vector3.ZERO
	_aplicar_pose_al_instante(Poses.reposo())


func _art(nombre: String, padre: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nombre
	n.position = pos
	padre.add_child(n)
	j[nombre] = n
	return n


func _pieza(padre: Node3D, mesh: Mesh, clave: String = "") -> void:
	var mi := Materiales.malla_con(mesh, mat)
	mi.set_meta("pieza", clave)
	padre.add_child(mi)
	mallas.append(mi)


## Cambia el modelo sin rehacer el esqueleto (la pose y lo que lleva en las
## manos se quedan): los maestros, más magullados en cada fase.
func cambiar_aspecto(asp: Dictionary) -> void:
	aspecto = asp
	var p := ModelosPersonajes.piezas(asp)
	for mi in mallas:
		var k := str(mi.get_meta("pieza", ""))
		if p.has(k):
			mi.mesh = p[k]


## Une un objeto (botella, bandeja...) a una mano. lado: "d" o "i".
func agarrar(objeto: Node3D, lado: String) -> void:
	if objeto.get_parent():
		objeto.get_parent().remove_child(objeto)
	j["mano_" + lado].add_child(objeto)


## Pone un objeto (herramienta, arma) en una mano. pos y rot (grados) en el
## espacio de la mano: el puño cuelga hacia -Y y los nudillos miran a -Z.
func sostener(mesh: Mesh, lado: String, pos: Vector3, rot: Vector3, escala: float = 1.0) -> MeshInstance3D:
	var m := Materiales.malla_con(mesh, mat)
	m.position = pos
	m.rotation_degrees = rot
	m.scale = Vector3.ONE * escala
	j["mano_" + lado].add_child(m)
	return m


## Cambia la pieza de una articulación (mano, rodilla...) por otra malla:
## el garfio del pirata en vez de la mano, la pata de palo en vez de la pierna.
func cambiar_pieza(articulacion: String, mesh: Mesh, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var nodo: Node3D = j[articulacion]
	for c in nodo.get_children():
		if c is MeshInstance3D and c in mallas:
			c.visible = false
	var m := Materiales.malla_con(mesh, mat)
	m.position = pos
	m.rotation_degrees = rot
	nodo.add_child(m)
	return m


# ---------------------------------------------------------------------
#  Poses
# ---------------------------------------------------------------------

## Pasa a una pose en «dur» segundos (tiempo de juego: se frena en cámara lenta).
func pose(p: Dictionary, dur: float, trans: int = Tween.TRANS_CUBIC, ease: int = Tween.EASE_OUT) -> void:
	if not pose_fija.is_empty():
		p = Poses.mezclar(p, pose_fija)
	if dur <= 0.0:
		_aplicar_pose_al_instante(p)
		return
	_desde = _pose.duplicate()
	_hacia = {}
	for k in Poses.ARTICULACIONES:
		_hacia[k] = p.get(k, Vector3.ZERO)
	_t = 0.0
	_dur = dur
	_trans = trans
	_ease = ease


func _aplicar_pose_al_instante(p: Dictionary) -> void:
	for k in Poses.ARTICULACIONES:
		_pose[k] = p.get(k, Vector3.ZERO)
	_t = 1.0


## Latigazo al recibir un golpe. dir_local: de dónde viene (x: lado, y: altura).
## Reacción al golpe. «zona»: "cara" (la cabeza se va atrás y el cuerpo se
## estira) o "cuerpo" (se dobla hacia delante y se aplasta).
func golpeado(fuerza: float = 1.0, lado: float = 0.0, zona: String = "cara") -> void:
	var a := Numeros.f("sensacion", "aplastar_golpe")
	if zona == "cuerpo":
		_reaccion_tronco += Vector3(-34.0, 0.0, -lado * 8.0) * fuerza
		_reaccion += Vector3(-10.0, 0.0, -lado * 8.0) * fuerza
		_vel_aplastar += a * fuerza
	else:
		_reaccion += Vector3(28.0, 0.0, -lado * 18.0) * fuerza
		_reaccion_giro += -lado * 20.0 * fuerza
		_vel_aplastar -= a * 0.6 * fuerza
	_destello = 1.0


func aplastar(cantidad: float) -> void:
	_vel_aplastar += cantidad


func destellar(valor: float = 1.0) -> void:
	_destello = valor


func brillo(valor: float, col: Color = Color(1, 0.8, 0.2)) -> void:
	_brillo = valor
	mat.set_shader_parameter("color_brillo", col)


func _process(delta: float) -> void:
	_reloj += delta
	if _t < 1.0:
		_t = minf(_t + delta / _dur, 1.0)
		for k in Poses.ARTICULACIONES:
			_pose[k] = Tween.interpolate_value(_desde[k], _hacia[k] - _desde[k], _t, 1.0, _trans, _ease)
	# Muelles: latigazo y aplastamiento elástico
	_reaccion = _reaccion.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
	_reaccion_giro = lerpf(_reaccion_giro, 0.0, 1.0 - exp(-10.0 * delta))
	_reaccion_tronco = _reaccion_tronco.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
	_vel_aplastar += (-170.0 * _aplastar - 11.0 * _vel_aplastar) * delta
	_aplastar += _vel_aplastar * delta
	_aplastar = clampf(_aplastar, -0.35, 0.35)
	if _destello > 0.0:
		_destello = maxf(_destello - delta / maxf(Numeros.f("efectos", "destello_enemigo"), 0.01), 0.0)
		mat.set_shader_parameter("destello", _destello)
	mat.set_shader_parameter("brillo_extra", _brillo)
	_aplicar(delta)


func _aplicar(delta: float) -> void:
	var r := {}
	for k in Poses.ARTICULACIONES:
		r[k] = _pose[k]
	# Andar
	var vel := velocidad_andar
	if vel > 0.05:
		_fase_andar += delta * (4.0 + vel * 2.2)
		var amp := clampf(vel / 3.0, 0.0, 1.0)
		var s := sin(_fase_andar)
		r["pierna_d"] += Vector3(s * 34.0 * amp, 0, 0)
		r["pierna_i"] += Vector3(-s * 34.0 * amp, 0, 0)
		r["rodilla_d"] += Vector3(-maxf(0.0, -cos(_fase_andar)) * 48.0 * amp, 0, 0)
		r["rodilla_i"] += Vector3(-maxf(0.0, cos(_fase_andar)) * 48.0 * amp, 0, 0)
		r["cadera_pos"] += Vector3(0, absf(s) * 0.035 * amp, 0)
		r["torso"] += Vector3(0, s * 6.0 * amp, 0)
		if not en_guardia:
			r["hombro_d"] += Vector3(-s * 26.0 * amp, 0, 0)
			r["hombro_i"] += Vector3(s * 26.0 * amp, 0, 0)
	elif en_guardia:
		# Rebote de boxeador
		var b := sin(_reloj * 6.2)
		r["cadera_pos"] += Vector3(0, b * 0.014, 0)
		r["hombro_d"] += Vector3(b * 3.0, 0, 0)
		r["hombro_i"] += Vector3(-b * 3.0, 0, 0)
	# Respiración
	r["torso"] += Vector3(sin(_reloj * 2.1) * 1.6 * respirar, 0, 0)
	r["cabeza"] += Vector3(sin(_reloj * 2.1 + 0.6) * 1.2 * respirar, 0, 0)
	# Borracho: el cuerpo entero se balancea
	if borracho > 0.0:
		r["raiz_rot"] += Vector3(sin(_reloj * 1.1) * 4.0, 0, sin(_reloj * 1.7) * 7.0) * borracho
		r["cabeza"] += Vector3(0, 0, sin(_reloj * 1.3 + 1.0) * 10.0) * borracho
	if risa > 0.0:
		r["torso"] += Vector3(sin(_reloj * 22.0) * 4.0, 0, 0) * risa
		r["cadera_pos"] += Vector3(0, absf(sin(_reloj * 11.0)) * 0.03, 0) * risa
	# Latigazo
	r["cabeza"] += _reaccion * 1.2 + Vector3(0, _reaccion_giro, 0)
	r["torso"] += _reaccion * 0.5 + _reaccion_tronco
	r["cadera_pos"] += Vector3(0, _reaccion_tronco.x * 0.002, 0)
	for k in r:
		var n: Node3D = j.get(k)
		if k == "cadera_pos":
			j.cadera.position = Vector3(0, 11, 0) * T + r[k]
		elif k == "raiz_pos":
			j.raiz.position = r[k]
		elif k == "raiz_rot":
			j.raiz.rotation_degrees = r[k]
		elif n:
			n.rotation_degrees = r[k]
	var s2 := _aplastar
	j.raiz.scale = Vector3(1.0 + s2 * 0.5, 1.0 - s2, 1.0 + s2 * 0.5)


## Posición en el mundo de la cabeza (para bocadillos y chiribitas).
func pos_cabeza() -> Vector3:
	return (j.cabeza as Node3D).global_position + Vector3(0, 8 * T * scale.y, 0)
