class_name Publico
extends Node3D
## El público que cierra la calle durante una pelea: un corro de vecinos
## que anima, salta y no deja salir a nadie. Con MultiMesh para que
## quepan muchos a 60 imágenes por segundo. No aparecen de golpe: llegan
## andando desde la calle y, al acabar, se van andando.

const VARIANTES := 6

var centro := Vector3.ZERO
var radio := 6.0
var _mm: Array[MultiMeshInstance3D] = []  ## animando en el corro
var _mm_andar: Array[MultiMeshInstance3D] = []  ## los mismos vecinos, andando
var _datos: Array = []  ## [{variante, indice, base: Transform3D, fase, salto}]
var _t := 0.0
var animo := 0.4  ## 0..1, sube al acertar golpes
var _muro: StaticBody3D
var _yendose := false

static var _mallas_cache := {}
const OCULTO := Transform3D(Basis(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001)), Vector3(0, -50, 0))


func montar(c: Vector3, r: float, cantidad: int = 34) -> void:
	centro = c
	radio = r
	global_position = Vector3.ZERO
	var mallas: Array[ArrayMesh] = []
	var mallas_andar: Array[ArrayMesh] = []
	for v in VARIANTES:
		mallas.append(_malla_variante(v))
		mallas_andar.append(_malla_variante(v, true))
	var por_variante := []
	for v in VARIANTES:
		por_variante.append([])
	var salidas := []
	for v in VARIANTES:
		salidas.append([])
	for k in cantidad:
		var fila := 0 if k < cantidad * 0.6 else 1
		var a := TAU * float(k) / (cantidad * (0.6 if fila == 0 else 0.4)) + fila * 0.3
		var rr := radio + 0.7 + fila * 0.9 + randf_range(-0.15, 0.15)
		var pos := centro + Vector3(sin(a), 0, cos(a)) * rr
		var t := Transform3D(Basis(Vector3.UP, atan2(sin(a), cos(a))).scaled(Vector3.ONE * randf_range(0.92, 1.06)), pos)
		var v := k % VARIANTES
		por_variante[v].append(t)
		salidas[v].append(_punto_de_llegada(pos, a))
	for v in VARIANTES:
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mallas[v]
		mm.instance_count = por_variante[v].size()
		for i in mm.instance_count:
			var base: Transform3D = por_variante[v][i]
			var desde: Vector3 = salidas[v][i]
			var vel := randf_range(Numeros.f("publico", "velocidad_min"), Numeros.f("publico", "velocidad_max"))
			var dur := maxf(desde.distance_to(base.origin) / vel, 0.2)
			var d := {"v": v, "i": i, "base": base, "fase": randf() * TAU, "vel": randf_range(7.0, 11.0),
				"desde": desde, "t": -randf_range(0.0, Numeros.f("publico", "retraso_max")), "dur": dur}
			_datos.append(d)
			mm.set_instance_transform(i, OCULTO)
		mmi.multimesh = mm
		mmi.material_override = Materiales.personaje()
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_mm.append(mmi)
		var mma := MultiMeshInstance3D.new()
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = mallas_andar[v]
		mm2.instance_count = mm.instance_count
		mma.multimesh = mm2
		mma.material_override = mmi.material_override
		mma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mma)
		_mm_andar.append(mma)
	_crear_muro()
	scale = Vector3.ONE


func _crear_muro() -> void:
	_muro = StaticBody3D.new()
	_muro.collision_layer = 1
	add_child(_muro)
	var n := 28
	for k in n:
		var a := TAU * k / n
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(2.0 * PI * radio / n + 0.3, 3.0, 0.4)
		f.shape = b
		f.position = centro + Vector3(sin(a), 0, cos(a)) * (radio + 0.25) + Vector3(0, 1.5, 0)
		f.rotation.y = a
		_muro.add_child(f)


## Busca por dónde llega cada uno: hacia fuera del corro, por donde no haya
## edificios (un rayo contra lo que tiene colisión), para que nadie salga
## de una pared.
func _punto_de_llegada(destino: Vector3, ang: float) -> Vector3:
	var espacio := get_world_3d().direct_space_state if is_inside_tree() else null
	var lejos := Numeros.f("publico", "distancia_llegada")
	var mejor := destino + Vector3(sin(ang), 0, cos(ang)) * 1.5
	var mejor_d := 1.5
	for giro in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var a: float = ang + giro + randf_range(-0.15, 0.15)
		var dir := Vector3(sin(a), 0, cos(a))
		var libre := lejos
		if espacio:
			var q := PhysicsRayQueryParameters3D.create(destino + Vector3(0, 1.0, 0), destino + dir * lejos + Vector3(0, 1.0, 0))
			var hit := espacio.intersect_ray(q)
			if not hit.is_empty():
				libre = destino.distance_to(Vector3(hit.position.x, destino.y, hit.position.z)) - 0.6
		if libre > mejor_d:
			mejor_d = libre
			mejor = destino + dir * libre
		if libre >= lejos * 0.9:
			break
	return mejor


## Posición de uno que va andando (llegando o yéndose). p: 0..1 del camino.
func _transformada_andando(d: Dictionary, p: float) -> Transform3D:
	var base: Transform3D = d.base
	var desde: Vector3 = d.desde
	var pos := desde.lerp(base.origin, p)
	var hacia := base.origin - desde if not _yendose else desde - base.origin
	hacia.y = 0
	var esc := base.basis.get_scale()
	var giro := atan2(-hacia.x, -hacia.z) if hacia.length() > 0.01 else 0.0
	# Al llegar se gira hacia el centro (su orientación de corro).
	var b := Basis(Vector3.UP, giro).scaled(esc)
	if not _yendose and p > 0.85:
		b = Basis(Basis(Vector3.UP, giro).get_rotation_quaternion().slerp(base.basis.get_rotation_quaternion(), (p - 0.85) / 0.15)).scaled(esc)
	elif _yendose and p > 0.85:
		b = Basis(base.basis.get_rotation_quaternion().slerp(Basis(Vector3.UP, giro).get_rotation_quaternion(), (1.0 - p) / 0.15)).scaled(esc)
	# Pasos: pequeño bote y balanceo al andar.
	var paso := absf(sin(_t * 9.0 + d.fase)) * 0.06 if p > 0.0 and p < 1.0 else 0.0
	pos.y += paso
	# Lejos todavía no se ven (aparecen o se van creciendo/encogiendo un poco).
	var asomar := clampf(p / 0.12, 0.0, 1.0)
	return Transform3D(b.scaled(Vector3.ONE * maxf(asomar, 0.01)), pos)


## Al acabar la pelea: cada uno se va por donde vino, sin prisa.
func irse() -> void:
	quitar_muro()
	_yendose = true
	for d in _datos:
		var vel := randf_range(Numeros.f("publico", "velocidad_min"), Numeros.f("publico", "velocidad_max")) * 0.85
		d.dur = maxf((d.desde as Vector3).distance_to((d.base as Transform3D).origin) / vel, 0.2)
		d.t = -randf_range(0.0, Numeros.f("publico", "retraso_max") * 1.5)


func quitar_muro() -> void:
	if _muro:
		_muro.queue_free()
		_muro = null


## Celebra un golpe: el público se viene arriba un momento.
func vitorear(fuerza: float = 1.0) -> void:
	animo = minf(animo + 0.35 * fuerza, 1.0)


func _process(delta: float) -> void:
	_t += delta
	animo = move_toward(animo, 0.35, delta * 0.4)
	var quedan := 0
	for d in _datos:
		d.t += delta
		var p := clampf(float(d.t) / float(d.dur), 0.0, 1.0)
		if _yendose:
			# p va de 1 (en el corro) a 0 (ya se ha ido).
			if p < 1.0:
				quedan += 1
			_poner(d, true, _transformada_andando(d, 1.0 - p))
			continue
		if p < 1.0:
			_poner(d, true, _transformada_andando(d, p))
			continue
		var salto := absf(sin(_t * d.vel * (0.5 + animo * 0.7) + d.fase)) * (0.05 + animo * 0.22)
		var giro := sin(_t * 2.0 + d.fase) * 0.12
		var t: Transform3D = d.base
		t = t.rotated_local(Vector3.UP, giro)
		t.origin += Vector3(0, salto, 0)
		_poner(d, false, t)
	if _yendose and quedan == 0:
		queue_free()


## Muestra a uno andando o animando (cada versión es otra malla).
func _poner(d: Dictionary, andando: bool, t: Transform3D) -> void:
	_mm_andar[d.v].multimesh.set_instance_transform(d.i, t if andando else OCULTO)
	_mm[d.v].multimesh.set_instance_transform(d.i, OCULTO if andando else t)


## Une todas las piezas de un vecino en una sola malla (con su pose).
static func _malla_variante(v: int, andando: bool = false) -> ArrayMesh:
	var clave := str(v) + ("_andar" if andando else "")
	if _mallas_cache.has(clave):
		return _mallas_cache[clave]
	var c := Cuerpo.new()
	c.construir(Aspectos.vecino(9000 + v * 31))
	var poses := [Poses.animar_publico(), Poses.reposo(), Poses.mezclar(Poses.reposo(), {"hombro_d": Vector3(150, 0, 30), "codo_d": Vector3(40, 0, 0)}),
		Poses.reirse(), Poses.animar_publico(), Poses.mezclar(Poses.reposo(), {"hombro_i": Vector3(140, 0, -20), "codo_i": Vector3(60, 0, 0)})]
	var andar := Poses.mezclar(Poses.reposo(), {"hombro_d": Vector3(-22, 0, 6), "hombro_i": Vector3(22, 0, -6), "pierna_d": Vector3(18, 0, 0), "pierna_i": Vector3(-18, 0, 0), "rodilla_i": Vector3(-14, 0, 0)})
	c._aplicar_pose_al_instante(andar if andando else poses[v % poses.size()])
	c._aplicar(0.0)
	var m := unir(c)
	c.free()
	_mallas_cache[clave] = m
	return m


static func unir(c: Cuerpo) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	for mi in c.mallas:
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var t := Transform3D()
		var n: Node = mi
		while n != null and n != c:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		t = Transform3D(Basis().scaled(c.scale), Vector3.ZERO) * t
		var arr: Array = mi.mesh.surface_get_arrays(0)
		var base := verts.size()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var u1: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		for k in vs.size():
			verts.append(t * vs[k])
			normales.append((t.basis * ns[k]).normalized())
			colores.append(cs[k])
			var sn := (t.basis * Vector3(u1[k].x, u1[k].y, u2[k].x)).normalized()
			uv.append(Vector2(sn.x, sn.y))
			uv2.append(Vector2(sn.z, 0))
		for i: int in arr[Mesh.ARRAY_INDEX]:
			indices.append(base + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normales
	out[Mesh.ARRAY_COLOR] = colores
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return m
