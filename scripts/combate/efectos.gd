class_name Efectos
extends RefCounted
## Partículas y detalles de «sensación de juego»: sudor y saliva al pegar,
## polvo al caer, cristales, monedas que vuelan hacia el jugador...

static var _mat_part: StandardMaterial3D


static func _material() -> StandardMaterial3D:
	if _mat_part == null:
		_mat_part = StandardMaterial3D.new()
		_mat_part.vertex_color_use_as_albedo = true
		_mat_part.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _mat_part


static func _rafaga(padre: Node, pos: Vector3, cantidad: int, colores: Gradient, vel: float, tam: float, vida: float, gravedad: float = -12.0, dir: Vector3 = Vector3.UP, dispersion: float = 60.0) -> CPUParticles3D:
	if padre == null or not padre.is_inside_tree():
		return null
	var p := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * tam
	bm.material = _material()
	p.mesh = bm
	p.amount = cantidad
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = vida
	p.direction = dir
	p.spread = dispersion
	p.initial_velocity_min = vel * 0.5
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, gravedad, 0)
	p.angular_velocity_min = -400
	p.angular_velocity_max = 400
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(0.7, 0.8))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	p.color_initial_ramp = colores
	padre.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


static func _grad(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


## Al acertar un golpe: gotas de sudor y saliva hacia donde va el puño.
static func impacto(padre: Node, pos: Vector3, dir: Vector3, fuerte: bool) -> void:
	_rafaga(padre, pos, 14 if fuerte else 7, _grad(Color(1, 1, 1), Color(0.7, 0.85, 1.0)), 4.5 if fuerte else 3.0, 0.045, 0.45, -9.0, dir, 45.0)
	if fuerte:
		_rafaga(padre, pos, 6, _grad(Color(1, 0.95, 0.6), Color(1, 0.6, 0.2)), 6.0, 0.06, 0.25, 0.0, dir, 70.0)


## Estrellitas sobre la cabeza de un aturdido (La Ovación).
static func estrellas(padre: Node, pos: Vector3) -> void:
	_rafaga(padre, pos, 12, _grad(Color(1, 0.95, 0.4), Color(1, 0.75, 0.2)), 1.6, 0.07, 0.9, -1.0, Vector3.UP, 90.0)


static func polvo(padre: Node, pos: Vector3, cantidad: int = 14) -> void:
	_rafaga(padre, pos + Vector3(0, 0.1, 0), cantidad, _grad(Color(0.8, 0.72, 0.62), Color(0.6, 0.55, 0.5)), 2.2, 0.09, 0.7, -1.5, Vector3.UP, 85.0)


## Nube de arena lanzada hacia "dir" (Playa: arena en los ojos).
static func arena(padre: Node, pos: Vector3, dir: Vector3, cantidad: int = 26) -> void:
	_rafaga(padre, pos, cantidad, _grad(Color(0.96, 0.86, 0.6), Color(0.82, 0.68, 0.42)), 6.0, 0.05, 0.6, -4.0, dir, 25.0)


## Salpicón de agua hacia "dir" (La Ola, la orilla).
static func agua(padre: Node, pos: Vector3, dir: Vector3, cantidad: int = 24) -> void:
	_rafaga(padre, pos, cantidad, _grad(Color(0.85, 0.95, 1.0), Color(0.3, 0.6, 0.95)), 5.5, 0.11, 0.8, -10.0, dir, 45.0)


## Unas gotas que caen (puños cargados de La Ola).
static func gotas(padre: Node, pos: Vector3, cantidad: int = 3) -> void:
	_rafaga(padre, pos, cantidad, _grad(Color(0.8, 0.92, 1.0), Color(0.3, 0.6, 0.95)), 0.6, 0.025, 0.6, -9.0, Vector3.DOWN, 30.0)


static func cristales(padre: Node, pos: Vector3) -> void:
	_rafaga(padre, pos, 22, _grad(Color(0.7, 1.0, 0.8), Color(0.3, 0.6, 0.4)), 4.0, 0.035, 0.8, -12.0, Vector3.UP, 120.0)


static func basura(padre: Node, pos: Vector3) -> void:
	_rafaga(padre, pos, 16, _grad(Color(0.45, 0.4, 0.3), Color(0.7, 0.68, 0.6)), 3.5, 0.07, 0.9, -12.0, Vector3.UP, 70.0)


static func migas(padre: Node, pos: Vector3) -> void:
	_rafaga(padre, pos, 6, _grad(Color(0.95, 0.8, 0.45), Color(0.8, 0.55, 0.3)), 1.5, 0.02, 0.5, -8.0, Vector3.DOWN, 60.0)


## Monedas que saltan y vuelan hacia el jugador.
static func monedas(padre: Node, desde: Vector3, objetivo: Node3D, cantidad: int) -> void:
	if padre == null or objetivo == null:
		return
	var n := clampi(cantidad / 5, 3, 14)
	for k in n:
		var m := MeshInstance3D.new()
		m.mesh = ModelosObjetos.moneda()
		m.material_override = Materiales.escenario()
		padre.add_child(m)
		m.global_position = desde + Vector3(randf_range(-0.3, 0.3), 0.4, randf_range(-0.3, 0.3))
		var arriba := m.global_position + Vector3(randf_range(-0.8, 0.8), randf_range(0.6, 1.3), randf_range(-0.8, 0.8))
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", arriba, 0.3 + k * 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "rotation:y", TAU * 2, 0.6)
		tw.tween_method(func(t: float) -> void:
			if is_instance_valid(objetivo):
				m.global_position = arriba.lerp(objetivo.global_position + Vector3(0, 1.0, 0), t)
			, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			Sonido.efecto("moneda", -10.0, 1.0 + k * 0.03, 0.02)
			m.queue_free())


## Imán: si el jugador está cerca, acerca «nodo» a él cada vez más rápido.
## Devuelve la velocidad nueva (hay que guardarla), 0 si está lejos o -1 si
## ya ha llegado (entonces se recoge).
static func atraer(nodo: Node3D, vel: float, delta: float) -> float:
	var j := nodo.get_tree().get_first_node_in_group("jugador") as Node3D
	if j == null:
		return 0.0
	var d := j.global_position + Vector3(0, 0.4, 0) - nodo.global_position
	var dist := d.length()
	if dist < 0.45:
		return -1.0
	if dist > Numeros.f("sensacion", "radio_iman") and vel <= 0.0:
		return 0.0
	var v := minf(vel + delta * 22.0, Numeros.f("sensacion", "velocidad_iman"))
	nodo.global_position += d / dist * minf(v * delta, dist)
	return v


## Un objeto que salta y se desvanece (bandeja que cae, botella rota...).
static func lanzar_objeto(padre: Node, mesh: Mesh, pos: Vector3, vel: Vector3, vida: float = 1.2) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Materiales.escenario()
	padre.add_child(m)
	m.global_position = pos
	var t0 := 0.0
	var tw := m.create_tween()
	tw.tween_method(func(t: float) -> void:
		var tt := t * vida
		m.global_position = pos + vel * tt + Vector3(0, -6.0 * tt * tt, 0)
		m.global_position.y = maxf(m.global_position.y, 0.03)
		m.rotation = Vector3(tt * 9.0, tt * 5.0, 0)
		, t0, 1.0, vida)
	tw.tween_callback(m.queue_free)


## Hebras de lana (muñecos que se deshacen, manos atadas, Doña Puntada tejiendo).
## Jirones de ropa que salen volando (un maestro cambia de fase).
static func jirones(padre: Node, pos: Vector3, col: Color, cantidad: int = 16) -> void:
	_rafaga(padre, pos, cantidad, _grad(col.lightened(0.1), col.darkened(0.3)), 3.4, 0.1, 1.0, -7.0, Vector3.UP, 85.0)


static func lana(padre: Node, pos: Vector3, cantidad: int = 12) -> void:
	_rafaga(padre, pos, cantidad, _grad(Color(0.92, 0.4, 0.5), Color(0.45, 0.6, 0.95)), 2.4, 0.06, 0.8, -6.0, Vector3.UP, 80.0)


## Caramelos de colores que saltan (Doña Paca, Lluvia de caramelos).
static func caramelos(padre: Node, pos: Vector3, cantidad: int = 14) -> void:
	_rafaga(padre, pos, cantidad, _grad(Color(1.0, 0.3, 0.35), Color(0.4, 0.85, 0.45)), 3.2, 0.07, 0.9, -12.0, Vector3.UP, 70.0)
