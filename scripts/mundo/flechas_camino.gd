class_name FlechasCamino
extends Node3D
## Flechas pintadas en el suelo que marcan el camino de "desde" a "hasta"
## por las calles (camino más corto en la rejilla del plano). Las que ya
## has pasado se apagan; una onda de brillo recorre las demás hacia el
## destino. Se usa para volver a casa al empezar (prólogo) y para llevar a
## los primeros matones del barrio.

signal llegado

const SEPARACION := 3.0
const RADIO_LLEGADA := 3.0

var jugador: Node3D
var puntos: PackedVector3Array = []  ## el camino, ya suavizado
var flechas: Array[MeshInstance3D] = []
var _llegado := false
var _t := 0.0
static var _malla: ArrayMesh


## Calcula el camino y pone las flechas. Devuelve false si no hay camino.
## largo_max: corta el camino a esos metros (el destino pasa a ser ese punto).
func trazar(plano: Dictionary, desde: Vector3, hasta: Vector3, largo_max: float = INF) -> bool:
	puntos = camino(plano, desde, hasta)
	if puntos.size() < 2:
		return false
	if largo_max < INF:
		var corto := PackedVector3Array([puntos[0]])
		var andado := 0.0
		for k in range(1, puntos.size()):
			var tramo := puntos[k - 1].distance_to(puntos[k])
			if andado + tramo >= largo_max:
				corto.append(puntos[k - 1].lerp(puntos[k], (largo_max - andado) / tramo))
				break
			corto.append(puntos[k])
			andado += tramo
		puntos = corto
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.85, 0.2, 0.85)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var largo := 0.0
	var siguiente := 2.0  # la primera, a 2 m de donde empiezas
	for k in range(1, puntos.size()):
		var a := puntos[k - 1]
		var b := puntos[k]
		var tramo := a.distance_to(b)
		while siguiente <= largo + tramo:
			var p := a.lerp(b, (siguiente - largo) / tramo)
			var d := (b - a).normalized()
			var f := MeshInstance3D.new()
			f.mesh = _malla_flecha()
			f.material_override = mat.duplicate()
			f.top_level = true
			add_child(f)
			f.global_position = Vector3(p.x, 0.04, p.z)
			f.rotation.y = atan2(-d.x, -d.z)
			flechas.append(f)
			siguiente += SEPARACION
		largo += tramo
	return not flechas.is_empty()


func destino() -> Vector3:
	return puntos[puntos.size() - 1] if puntos.size() > 0 else Vector3.ZERO


## Dirección del camino al llegar al final.
func direccion_final() -> Vector3:
	if puntos.size() < 2:
		return Vector3.FORWARD
	return (puntos[puntos.size() - 1] - puntos[puntos.size() - 2]).normalized()


func _process(delta: float) -> void:
	if jugador == null or not is_instance_valid(jugador):
		return
	_t += delta
	var pj := jugador.global_position
	pj.y = 0
	for k in flechas.size():
		var f := flechas[k]
		var m := f.material_override as StandardMaterial3D
		var cerca := Vector2(f.global_position.x - pj.x, f.global_position.z - pj.z).length()
		# Onda que avanza hacia el destino
		var onda := 0.5 + 0.5 * sin(_t * 4.0 - k * 0.9)
		var alfa := 0.55 + 0.4 * onda
		if cerca < 1.6:
			alfa *= cerca / 1.6
		m.albedo_color.a = lerpf(m.albedo_color.a, alfa if f.visible else 0.0, minf(delta * 8.0, 1.0))
		f.scale = Vector3.ONE * (1.25 + 0.15 * onda)
	if not _llegado and puntos.size() > 0:
		var fin := destino()
		if Vector2(pj.x - fin.x, pj.z - fin.z).length() < RADIO_LLEGADA:
			_llegado = true
			llegado.emit()


## Se apagan poco a poco y se borran.
func quitar() -> void:
	set_process(false)
	var tw := create_tween().set_parallel(true)
	for f in flechas:
		tw.tween_property(f.material_override, "albedo_color:a", 0.0, 0.6)
	tw.chain().tween_callback(queue_free)


# ---------------------------------------------------------------------
#  Camino más corto por la rejilla (celdas de 1 m)
# ---------------------------------------------------------------------

static func camino(plano: Dictionary, desde: Vector3, hasta: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array()
	if not plano.has("rejilla"):
		r.append(desde)
		r.append(hasta)
		return r
	var w := int(plano.ancho)
	var h := int(plano.alto)
	var rej: PackedByteArray = plano.rejilla
	var ini := _celda_libre(plano, desde)
	var fin := _celda_libre(plano, hasta)
	if ini < 0 or fin < 0:
		return r
	# Distancia a la pared más cercana (para ir por el centro de la calle).
	var pared := PackedInt32Array()
	pared.resize(w * h)
	var cola: Array[int] = []
	for c in w * h:
		if ConstructorBarrio.pisable(rej[c]):
			pared[c] = -1
		else:
			pared[c] = 0
			cola.append(c)
	var i := 0
	while i < cola.size():
		var c := cola[i]
		i += 1
		for v in _vecinos(c, w, h):
			if pared[v] < 0:
				pared[v] = pared[c] + 1
				cola.append(v)
	# Dijkstra sencillo: pisar cerca de las paredes cuesta más.
	var coste := PackedFloat32Array()
	coste.resize(w * h)
	coste.fill(INF)
	var previo := PackedInt32Array()
	previo.resize(w * h)
	previo.fill(-1)
	coste[ini] = 0.0
	# Montículo binario de pares [coste, celda].
	var mont: Array = [[0.0, ini]]
	while not mont.is_empty():
		var top: Array = _sacar(mont)
		var mejor: int = top[1]
		if top[0] > coste[mejor]:
			continue  # entrada vieja
		if mejor == fin:
			break
		for v in _vecinos(mejor, w, h):
			if not ConstructorBarrio.pisable(rej[v]):
				continue
			var extra := 1.0 + 3.0 / float(maxi(pared[v], 1))
			var nc := coste[mejor] + extra
			if nc < coste[v]:
				coste[v] = nc
				previo[v] = mejor
				_meter(mont, [nc, v])
	if previo[fin] < 0 and fin != ini:
		return r
	var celdas: Array[int] = []
	var c := fin
	while c >= 0:
		celdas.push_front(c)
		c = previo[c]
	# Suavizar: quitar los puntos que se pueden saltar en línea recta.
	var crudo: Array[Vector3] = []
	for cc in celdas:
		crudo.append(Vector3(cc % w + 0.5, 0, cc / w + 0.5))
	r.append(crudo[0])
	var k := 0
	while k < crudo.size() - 1:
		var lejos := k + 1
		for j in range(crudo.size() - 1, k, -1):
			if j - k > 12:
				continue
			if _recto(plano, crudo[k], crudo[j]):
				lejos = j
				break
		r.append(crudo[lejos])
		k = lejos
	return r


static func _meter(m: Array, e: Array) -> void:
	m.append(e)
	var i := m.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if m[p][0] <= m[i][0]:
			break
		var t: Variant = m[p]
		m[p] = m[i]
		m[i] = t
		i = p


static func _sacar(m: Array) -> Array:
	var top: Array = m[0]
	var ultimo: Variant = m.pop_back()
	if m.is_empty():
		return top
	m[0] = ultimo
	var i := 0
	var n := m.size()
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var menor := i
		if l < n and m[l][0] < m[menor][0]:
			menor = l
		if r < n and m[r][0] < m[menor][0]:
			menor = r
		if menor == i:
			break
		var t: Variant = m[menor]
		m[menor] = m[i]
		m[i] = t
		i = menor
	return top


static func _vecinos(c: int, w: int, h: int) -> Array[int]:
	var x := c % w
	var y := c / w
	var r: Array[int] = []
	if x > 0:
		r.append(c - 1)
	if x < w - 1:
		r.append(c + 1)
	if y > 0:
		r.append(c - w)
	if y < h - 1:
		r.append(c + w)
	return r


## La celda pisable más cercana al punto.
static func _celda_libre(plano: Dictionary, p: Vector3) -> int:
	var w := int(plano.ancho)
	var h := int(plano.alto)
	for radio in 6:
		for dz in range(-radio, radio + 1):
			for dx in range(-radio, radio + 1):
				var x := int(floor(p.x)) + dx
				var z := int(floor(p.z)) + dz
				if x >= 0 and z >= 0 and x < w and z < h and ConstructorBarrio.libre(plano, Vector3(x + 0.5, 0, z + 0.5)):
					return z * w + x
	return -1


static func _recto(plano: Dictionary, a: Vector3, b: Vector3) -> bool:
	var n := int(ceil(a.distance_to(b) * 2.0))
	for k in n + 1:
		var p := a.lerp(b, float(k) / maxf(n, 1))
		# Con margen a los lados para no rozar esquinas.
		var d := (b - a).normalized()
		var lat := Vector3(-d.z, 0, d.x) * 0.8
		if not ConstructorBarrio.libre(plano, p) or not ConstructorBarrio.libre(plano, p + lat) or not ConstructorBarrio.libre(plano, p - lat):
			return false
	return true


## Flecha plana mirando a -Z, de 0,9 m: punta triangular y cola.
static func _malla_flecha() -> ArrayMesh:
	if _malla:
		return _malla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector3.UP
	var verts := [
		# punta
		Vector3(-0.38, 0, -0.05), Vector3(0, 0, -0.5), Vector3(0.38, 0, -0.05),
		# cola
		Vector3(-0.14, 0, -0.05), Vector3(0.14, 0, -0.05), Vector3(0.14, 0, 0.4),
		Vector3(-0.14, 0, -0.05), Vector3(0.14, 0, 0.4), Vector3(-0.14, 0, 0.4),
	]
	for v: Vector3 in verts:
		st.set_normal(n)
		st.add_vertex(v)
	_malla = st.commit()
	return _malla
