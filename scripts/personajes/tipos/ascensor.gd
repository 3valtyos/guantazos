class_name EnemigoAscensor
extends Enemigo
## El del Ascensor ([DOC] Fantasma): se hunde en el suelo, sale por
## cualquier sitio cerca del jugador, pega y se vuelve a hundir. Avisa 1 s
## antes con un «ding» y una luz en el suelo donde va a salir. Nunca sale
## dentro de una pared: el sitio se comprueba contra lo que choca y queda
## dentro del corro y delante del jugador (a la vista). Números en [ascensor].

var apariciones := 0  ## estadísticas (pruebas)
var en_pared := 0  ## veces que salió dentro de algo (debe ser 0)
var descartados := 0  ## sitios probados y descartados por chocar con algo
var _bajo_tierra := false
var _subiendo := false
var _luz: MeshInstance3D
const HONDO := -2.3


func se_puede_golpear() -> bool:
	return super() and not _bajo_tierra


func _acercarse(delta: float, dist: float) -> void:
	if not tiene_turno:
		cambiar("rondar")
		return
	if detras_del_jugador() or dist < 1.2:
		_acercarse_cuerpo(delta, dist)
		return
	# Su turno: se hunde para salir cerca del jugador.
	combo_restante = 0
	cambiar("bajando")
	Sonido.efecto("ding", -12.0, 0.7)


func _proceso_tipo(delta: float, _dist: float) -> bool:
	match estado:
		"bajando":
			_frenar(delta)
			if fantasma:
				fantasma.flotar = false
			cuerpo.position.y = lerpf(0.0, HONDO, minf(t_estado / Numeros.f("ascensor", "segundos_hundirse"), 1.0))
			if t_estado >= Numeros.f("ascensor", "segundos_hundirse"):
				_bajo_tierra = true
				cuerpo.visible = false
				cambiar("abajo")
			return true
		"abajo":
			_frenar(delta)
			if t_estado >= Numeros.f("ascensor", "segundos_abajo"):
				_salir()
			return true
		"golpe":
			if _subiendo:
				var dur := Numeros.f("enemigos", "duracion_golpe")
				cuerpo.position.y = lerpf(HONDO, 0.0, clampf(t_estado / (dur * 0.7), 0.0, 1.0))
	if estado in ["recuperar", "rondar", "aturdido"] and _subiendo:
		_subiendo = false
		cuerpo.position.y = 0.0
		if fantasma:
			fantasma.flotar = true
	return false


## Elige dónde salir: delante del jugador, dentro del corro, sin pared ni
## otro enemigo encima. Si no encuentra sitio, sale donde se hundió.
func _salir() -> void:
	var sitio := global_position
	var adelante := -jugador.global_basis.z
	adelante.y = 0
	adelante = adelante.normalized()
	var encontrado := false
	for k in 16:
		var ang := deg_to_rad(randf_range(-1.0, 1.0) * Numeros.f("ascensor", "angulo_aparecer"))
		var p := jugador.global_position + adelante.rotated(Vector3.UP, ang) * randf_range(Numeros.f("ascensor", "distancia_min"), Numeros.f("ascensor", "distancia_max"))
		p.y = global_position.y
		if _sitio_libre(p):
			sitio = p
			encontrado = true
			break
		descartados += 1
	if not encontrado and not _sitio_libre(sitio):
		en_pared += 1
	global_position = sitio
	var mira := Vector3(jugador.global_position.x, global_position.y, jugador.global_position.z)
	if mira.distance_to(global_position) > 0.1:
		look_at(mira, Vector3.UP)
	apariciones += 1
	_poner_luz()
	Sonido.efecto("ding", 0.0)
	_subiendo = true
	cambiar("rondar")
	_preparar_golpe("izquierda" if randf() < 0.5 else "derecha", "ascensor")
	if ataque:
		ataque.dano = Dificultad.dano_recibido(Numeros.f("ascensor", "dano"))


## ¿Cabe aquí? Dentro del corro, sin chocar con paredes ni objetos y sin
## otro enemigo encima.
func _sitio_libre(p: Vector3) -> bool:
	if pelea:
		var off := p - pelea.centro
		off.y = 0
		if off.length() > pelea.radio - 0.9:
			return false
		for o in pelea.enemigos_activos():
			if o != self and Vector2(o.global_position.x - p.x, o.global_position.z - p.z).length() < 1.1:
				return false
	var q := PhysicsShapeQueryParameters3D.new()
	var forma := CapsuleShape3D.new()
	forma.radius = 0.45
	forma.height = 1.7
	q.shape = forma
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _duracion_aviso() -> float:
	if _subiendo:
		return Numeros.f("ascensor", "segundos_aviso")
	return super()


## La luz del suelo donde va a salir: un recuadro claro como el del suelo
## de un ascensor, que parpadea mientras suena el «ding».
func _poner_luz() -> void:
	_quitar_luz()
	_luz = MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(1.3, 1.3)
	_luz.mesh = pl
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(1.0, 0.92, 0.55)
	_luz.material_override = mt
	_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(_luz)
	_luz.global_position = Vector3(global_position.x, pelea.centro.y + 0.04 if pelea else 0.04, global_position.z)
	var marco := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.6, 1.6)
	marco.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(0.15, 0.12, 0.1)
	marco.material_override = mm
	marco.position.y = -0.01
	_luz.add_child(marco)
	var tw := _luz.create_tween().set_loops(5)
	tw.tween_property(mt, "albedo_color", Color(1.0, 0.98, 0.85), 0.1)
	tw.tween_property(mt, "albedo_color", Color(0.95, 0.75, 0.3), 0.1)


func _quitar_luz() -> void:
	if _luz and is_instance_valid(_luz):
		_luz.queue_free()
	_luz = null


func _lanzar_golpe() -> void:
	if _subiendo:
		_bajo_tierra = false
		cuerpo.visible = true
		cuerpo.position.y = HONDO
		cuerpo.aplastar(-3.0)
		_quitar_luz()
		Efectos.polvo(get_parent(), global_position, 16)
	super()


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "ascensor":
		return super(lado, especial)
	# Sube con un gancho de abajo arriba.
	return Poses.mezclar(Poses.golpe(lado), {"torso": Vector3(10, 0, 0)})


func cancelar_ataque() -> void:
	super()
	_salir_ya()


func _salir_ya() -> void:
	_quitar_luz()
	_bajo_tierra = false
	_subiendo = false
	cuerpo.visible = true
	cuerpo.position.y = 0.0
	if fantasma:
		fantasma.flotar = true


func morir(dir: Vector3, tipo_golpe: String) -> void:
	_salir_ya()
	super(dir, tipo_golpe)


func _exit_tree() -> void:
	_quitar_luz()
