class_name Voxel
extends RefCounted
## Convierte un diccionario {Vector3i: Color} en una malla de cubos.
## - Solo dibuja las caras visibles.
## - Oclusión ambiental por vértice (las esquinas se oscurecen), que da volumen.
## - Guarda en UV/UV2 la normal suavizada de cada vértice, para el contorno.
## Los modelos se construyen con cubos simples para poder sustituirlos después.

const TAM := 0.0625  ## 1 vóxel = 1/16 de metro
const DIRS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0),
	Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]
const SOMBRA_AO: Array[float] = [0.52, 0.68, 0.84, 1.0]


static func malla(vox: Dictionary, pivote: Vector3 = Vector3.ZERO, tam: float = TAM) -> ArrayMesh:
	var caras: Array = []  # [esquinas(4 Vector3i), normal, color(4)]
	var suma_normales := {}
	for p: Vector3i in vox:
		var col: Color = vox[p]
		for n in DIRS:
			if vox.has(p + n):
				continue
			var cara := _cara(vox, p, n, col)
			caras.append(cara)
			for e: Vector3i in cara[0]:
				suma_normales[e] = suma_normales.get(e, Vector3.ZERO) + Vector3(n)
	var verts := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	for cara: Array in caras:
		var base := verts.size()
		var esquinas: Array = cara[0]
		var n := Vector3(cara[1])
		var cols: Array = cara[2]
		for k in 4:
			var e: Vector3i = esquinas[k]
			verts.append((Vector3(e) - pivote) * tam)
			normales.append(n)
			colores.append(cols[k])
			var sn: Vector3 = suma_normales[e].normalized()
			uv.append(Vector2(sn.x, sn.y))
			uv2.append(Vector2(sn.z, 0.0))
		# Gira la diagonal del cuadrado para que la oscuridad no se vea en diagonal.
		var a0: float = cols[0].v + cols[2].v
		var a1: float = cols[1].v + cols[3].v
		if a0 > a1:
			indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		else:
			indices.append_array([base + 1, base + 2, base + 3, base + 1, base + 3, base])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normales
	arr[Mesh.ARRAY_COLOR] = colores
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	if verts.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _cara(vox: Dictionary, p: Vector3i, n: Vector3i, col: Color) -> Array:
	var eje := 0 if n.x != 0 else (1 if n.y != 0 else 2)
	var u := Vector3i(0, 1, 0) if eje == 0 else Vector3i(1, 0, 0)
	var v := Vector3i(0, 0, 1) if eje != 2 else Vector3i(0, 1, 0)
	var base := p + (n if (n.x + n.y + n.z) > 0 else Vector3i.ZERO)
	var offs := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
	var esquinas: Array = []
	var cols: Array = []
	var q := p + n
	for o: Vector2i in offs:
		esquinas.append(base + u * o.x + v * o.y)
		var du := u * (1 if o.x == 1 else -1)
		var dv := v * (1 if o.y == 1 else -1)
		var s1 := 1 if vox.has(q + du) else 0
		var s2 := 1 if vox.has(q + dv) else 0
		var c := 1 if vox.has(q + du + dv) else 0
		var ao := 0 if (s1 == 1 and s2 == 1) else 3 - (s1 + s2 + c)
		var k: float = SOMBRA_AO[ao]
		cols.append(Color(col.r * k, col.g * k, col.b * k, col.a))
	# Godot dibuja de frente los triángulos en sentido horario.
	var c0 := Vector3(esquinas[0])
	var cr := (Vector3(esquinas[1]) - c0).cross(Vector3(esquinas[2]) - c0)
	if cr.dot(Vector3(n)) > 0.0:
		esquinas.reverse()
		cols.reverse()
	return [esquinas, n, cols]


# ---------------------------------------------------------------------
#  Ayudas para dibujar modelos con código
# ---------------------------------------------------------------------

## Rellena una caja de vóxeles (ambos extremos incluidos).
static func caja(vox: Dictionary, desde: Vector3i, hasta: Vector3i, col: Color, ruido: float = 0.035, semilla: int = 0) -> void:
	for x in range(mini(desde.x, hasta.x), maxi(desde.x, hasta.x) + 1):
		for y in range(mini(desde.y, hasta.y), maxi(desde.y, hasta.y) + 1):
			for z in range(mini(desde.z, hasta.z), maxi(desde.z, hasta.z) + 1):
				vox[Vector3i(x, y, z)] = variar(col, Vector3i(x, y, z), ruido, semilla)


## Pinta (sin añadir) los vóxeles que ya existan dentro de la caja.
static func pintar(vox: Dictionary, desde: Vector3i, hasta: Vector3i, col: Color, ruido: float = 0.02) -> void:
	for x in range(mini(desde.x, hasta.x), maxi(desde.x, hasta.x) + 1):
		for y in range(mini(desde.y, hasta.y), maxi(desde.y, hasta.y) + 1):
			for z in range(mini(desde.z, hasta.z), maxi(desde.z, hasta.z) + 1):
				var p := Vector3i(x, y, z)
				if vox.has(p):
					vox[p] = variar(col, p, ruido, 7)


static func quitar(vox: Dictionary, desde: Vector3i, hasta: Vector3i) -> void:
	for x in range(mini(desde.x, hasta.x), maxi(desde.x, hasta.x) + 1):
		for y in range(mini(desde.y, hasta.y), maxi(desde.y, hasta.y) + 1):
			for z in range(mini(desde.z, hasta.z), maxi(desde.z, hasta.z) + 1):
				vox.erase(Vector3i(x, y, z))


## Variación leve y estable de color por vóxel: da textura sin texturas.
static func variar(col: Color, p: Vector3i, ruido: float, semilla: int = 0) -> Color:
	if ruido <= 0.0:
		return col
	var h := hash(p * 73856093 + Vector3i(semilla, semilla * 3, semilla * 7))
	var r := (float(h % 1000) / 1000.0 - 0.5) * 2.0 * ruido
	return Color(clampf(col.r + r, 0, 1), clampf(col.g + r, 0, 1), clampf(col.b + r * 0.8, 0, 1), col.a)
