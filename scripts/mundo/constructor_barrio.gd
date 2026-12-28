class_name ConstructorBarrio
extends RefCounted
## Levanta un barrio a partir de su plano (datos/mapas/<id>.json): el
## mismo archivo que dibuja tools/plano_barrios.py. Calles curvas, plazas,
## patios, callejones, agua, arena, muelles, obstáculos, vallas y zanjas
## se pasan a una rejilla de 1 m; lo que no se pisa se rellena con
## edificios en bloques de 2 m. Devuelve el plano (para el mapa) y los
## sitios importantes (puertas, puesto, salidas...).

enum {EDIF, ANCHA, MEDIA, ESTRECHA, PLAZA, PATIO, CALLEJON, ARENA, TIERRA, MUELLE, ACERA, INTERIOR, SALIDA, AGUA, OBST, ZANJA, VALLA, ESPECIAL}

const TROZO := 32.0  ## tamaño de cada trozo de malla (para no dibujar lo que no se ve)
const BLOQUE := 2  ## los edificios se levantan en bloques de 2 x 2 m
const MAX_BLOQUES := 6

const COL := {
	"asfalto": Color(0.3, 0.29, 0.31), "acera": Color(0.64, 0.6, 0.56), "adoquin": Color(0.5, 0.45, 0.42),
	"plaza": Color(0.72, 0.66, 0.58), "patio": Color(0.66, 0.48, 0.36), "callejon": Color(0.42, 0.39, 0.37),
	"arena": Color(0.93, 0.82, 0.6), "tierra": Color(0.55, 0.42, 0.3), "muelle": Color(0.5, 0.36, 0.22),
	"interior": Color(0.35, 0.28, 0.22), "agua": Color(0.18, 0.45, 0.68),
}
const PALETA_PLAYA := [Color(0.96, 0.95, 0.92), Color(0.95, 0.93, 0.88), Color(0.98, 0.97, 0.95), Color(0.9, 0.85, 0.7), Color(0.6, 0.78, 0.85), Color(0.97, 0.82, 0.6)]
const PALETA_OBRAS := [Color(0.78, 0.74, 0.68), Color(0.8, 0.55, 0.4), Color(0.85, 0.8, 0.7), Color(0.7, 0.68, 0.66), Color(0.88, 0.75, 0.5)]
const PALETA_JUBILADOS := [Color(0.93, 0.88, 0.76), Color(0.85, 0.7, 0.5), Color(0.96, 0.94, 0.9), Color(0.78, 0.55, 0.42), Color(0.88, 0.8, 0.62)]
## Barrio final: mansiones de colores apagados, sin pintar desde hace años.
const PALETA_RICO := [Color(0.78, 0.76, 0.7), Color(0.72, 0.7, 0.66), Color(0.8, 0.74, 0.64), Color(0.66, 0.66, 0.66)]
const ORO_CAMPEON := Color(0.92, 0.72, 0.22)
const PALETA_CAYETANO := [Color(0.97, 0.96, 0.93), Color(0.95, 0.92, 0.85), Color(0.99, 0.98, 0.96), Color(0.92, 0.88, 0.8)]
## Setos de Cayetano y albero de la plaza de toros.
const SETO := Color(0.2, 0.42, 0.2)
const ALBERO := Color(0.86, 0.7, 0.42)
## Superhéroes: rascacielos de cristal azulado, hormigón y ladrillo oscuro.
const PALETA_SUPER := [Color(0.42, 0.55, 0.7), Color(0.62, 0.64, 0.68), Color(0.35, 0.38, 0.46), Color(0.58, 0.34, 0.3), Color(0.8, 0.78, 0.72), Color(0.3, 0.48, 0.6)]
## Fantasma: casas viejas de colores apagados (malva, verde botella, ocre, piedra).
const PALETA_FANTASMA := [Color(0.55, 0.5, 0.6), Color(0.36, 0.44, 0.38), Color(0.66, 0.58, 0.42), Color(0.6, 0.58, 0.55), Color(0.46, 0.4, 0.5), Color(0.7, 0.66, 0.6)]
const PIEDRA := Color(0.5, 0.48, 0.46)
const PALETA_FUTBOLERO := [Color(0.72, 0.42, 0.32), Color(0.8, 0.5, 0.38), Color(0.88, 0.82, 0.72), Color(0.65, 0.36, 0.3), Color(0.9, 0.88, 0.84)]
## Suelos de color propio en plazas y patios: césped, pistas, tenis, golf.
const SUELOS := {"cesped": 1, "pista": 2, "tenis": 3, "golf": 4, "cementerio": 5}
const COL_SUELOS := [Color(), Color(0.3, 0.58, 0.26), Color(0.72, 0.36, 0.26), Color(0.26, 0.48, 0.66), Color(0.42, 0.68, 0.3), Color(0.36, 0.45, 0.3)]
## Gradas del estadio (el Futbolero): colores inventados, sin escudos.
const GRADA_A := Color(0.58, 0.14, 0.2)
const GRADA_B := Color(0.92, 0.9, 0.86)
const HORMIGON := Color(0.62, 0.6, 0.58)

var id := ""
var cfg: ConfigFile
var m: Dictionary = {}
var w := 0
var h := 0
var rej := PackedByteArray()
var mojado := PackedByteArray()
var tinte := PackedByteArray()  ## suelo de color propio (SUELOS) en cada celda
var estilo := "ciudad"
var padre: Node3D
var cuerpo_estatico: StaticBody3D
var plano := {}
var sitios := {}
var _trozos := {}
var _r := RandomNumberGenerator.new()
var _edificios: Array = []  ## Rect2i en metros
## En la ciudad unida los barrios se tocan: el borde se abre en las salidas,
## no se levantan edificios de relleno encima del vecino y el hito (botella,
## grúa, barco) va en un nodo aparte que se ve desde lejos.
var en_ciudad := false
var _malla_hito: MallaCajas = null
var _bombillas: Array = []  ## Fantasma: bombillas de las farolas (parpadean)


static func pisable(t: int) -> bool:
	return t > EDIF and t <= SALIDA


static func datos_mapa(barrio_id: String) -> Dictionary:
	var ruta := "res://datos/mapas/%s.json" % barrio_id
	if not FileAccess.file_exists(ruta):
		return {}
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	return j if typeof(j) == TYPE_DICTIONARY else {}


static func v3(a: Variant) -> Vector3:
	return Vector3(float(a[0]), 0.0, float(a[1]))


## ¿Se puede estar de pie en este punto del plano?
static func libre(pl: Dictionary, p: Vector3) -> bool:
	if not pl.has("rejilla"):
		return true
	var i := int(floor(p.x))
	var j := int(floor(p.z))
	if i < 0 or j < 0 or i >= int(pl.ancho) or j >= int(pl.alto):
		return false
	return pisable((pl.rejilla as PackedByteArray)[j * int(pl.ancho) + i])


func construir(barrio_id: String, en: Node3D) -> Dictionary:
	id = barrio_id
	cfg = Barrios.cargar(id)
	m = datos_mapa(id)
	estilo = str(m.get("estilo", "ciudad"))
	padre = en
	_r.seed = hash(id)
	w = int(m.tam[0])
	h = int(m.tam[1])
	cuerpo_estatico = StaticBody3D.new()
	cuerpo_estatico.name = "Colisiones"
	padre.add_child(cuerpo_estatico)
	_rasterizar()
	_bloques()
	_suelo()
	_edificios_normales()
	_colisiones()
	_especiales()
	_arcos()
	_obstaculos()
	if en_ciudad:
		_malla_hito = MallaCajas.new()
	_hito(m.get("hito", {}), Vector2.ZERO, false)
	_alrededores()
	_puesto()
	_salidas()
	_mobiliario()
	_repartir_sitios()
	for k in _trozos:
		(_trozos[k] as MallaCajas).instancia(padre)
	plano = {"limites": Rect2(0, 0, w, h), "rejilla": rej, "ancho": w, "alto": h, "imagen": _imagen()}
	var r := {"plano": plano, "sitios": sitios}
	if _malla_hito:
		var nodo := Node3D.new()
		nodo.name = "Hito_" + id
		_malla_hito.instancia(nodo)
		r["hito"] = nodo
	return r


## Origen (en metros) y tamaño de cada barrio construido en la ciudad.
static func ciudad() -> Dictionary:
	var c: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://datos/mapas/ciudad.json"))
	return c if typeof(c) == TYPE_DICTIONARY else {}


## Rectángulos de los otros barrios construidos, en coordenadas de este.
func _otros_barrios() -> Array[Rect2]:
	var r: Array[Rect2] = []
	var c := ciudad()
	if c.is_empty():
		return r
	var origen := Vector2.ZERO
	for b in c.barrios:
		if b.id == id:
			origen = Vector2(float(b.origen[0]), float(b.origen[1]))
	for b in c.barrios:
		if b.id != id and str(b.id) in Barrios.lista():
			r.append(Rect2(Vector2(float(b.origen[0]), float(b.origen[1])) - origen, Vector2(float(b.tam[0]), float(b.tam[1]))))
	return r


func _mc(p: Vector3) -> MallaCajas:
	var k := Vector2i(floori(p.x / TROZO), floori(p.z / TROZO))
	if not _trozos.has(k):
		_trozos[k] = MallaCajas.new()
	return _trozos[k]


func _t(i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= w or j >= h:
		return EDIF
	return rej[j * w + i]


func _poner(i: int, j: int, t: int) -> void:
	if i >= 0 and j >= 0 and i < w and j < h:
		rej[j * w + i] = t


func _mojar(i: int, j: int, v: int) -> void:
	if i >= 0 and j >= 0 and i < w and j < h:
		mojado[j * w + i] = v


# ---------------------------------------------------------------------
#  Rejilla (mismo orden que tools/plano_barrios.py)
# ---------------------------------------------------------------------

func _rasterizar() -> void:
	rej.resize(w * h)
	rej.fill(EDIF)
	mojado.resize(w * h)
	mojado.fill(0)
	tinte.resize(w * h)
	tinte.fill(0)
	for c in m.get("calles", []):
		var t := ANCHA if c.tipo == "ancha" else (ESTRECHA if c.tipo in ["estrecha", "pasaje"] else MEDIA)
		_linea(linea_calle(c), float(c.ancho), t, false)
	for s in m.get("salidas", []):
		_linea(_puntos(s.puntos), float(s.ancho), SALIDA, true)
	for p in m.get("plazas", []):
		var t := PLAZA
		match str(p.get("suelo", "")):
			"arena":
				t = ARENA
			"tierra":
				t = TIERRA
		var ti: int = SUELOS.get(str(p.get("suelo", "")), 0)
		_forma(p, func(i: int, j: int) -> void:
			_poner(i, j, t)
			if i >= 0 and j >= 0 and i < w and j < h:
				tinte[j * w + i] = ti)
	for p in m.get("patios", []):
		_forma(p, func(i: int, j: int) -> void: _poner(i, j, PATIO))
	for a in m.get("agua", []):
		_forma(a, func(i: int, j: int) -> void:
			_poner(i, j, AGUA)
			_mojar(i, j, 1))
	for a in m.get("arena", []):
		_forma(a, func(i: int, j: int) -> void:
			if not pisable(_t(i, j)):
				_poner(i, j, ARENA)
				_mojar(i, j, 0))
	for mu in m.get("muelles", []):
		_linea(_puntos(mu.puntos), float(mu.ancho), MUELLE, false)
	for c in m.get("callejones", []):
		_linea(_puntos(c.puntos), float(c.ancho), CALLEJON, true)
	for z in m.get("zanjas", []):
		_forma(z, func(i: int, j: int) -> void: _poner(i, j, ZANJA))
	for o in m.get("obstaculos", []):
		_forma(o, func(i: int, j: int) -> void: _poner(i, j, OBST))
	for v in m.get("vallas", []):
		_valla_celdas(v, func(i: int, j: int) -> void: _poner(i, j, VALLA))
	# Tapias (el cementerio de Fantasma): no se pisan.
	for mu in m.get("muros", []):
		_linea(_puntos(mu.puntos), float(mu.ancho) * 0.6, OBST, false)
	var eds: Dictionary = m.get("edificios", {})
	for k in eds:
		var e: Dictionary = eds[k]
		var r: Array = e.rect
		for j in range(int(r[1]), int(ceil(r[3]))):
			for i in range(int(r[0]), int(ceil(r[2]))):
				_poner(i, j, INTERIOR if e.get("entrable", false) else ESPECIAL)
		if e.get("entrable", false):
			var pu := _puerta(e)
			for dj in range(-2, 3):
				for di in range(-2, 3):
					var i := int(floor(pu.x)) + di
					var j := int(floor(pu.z)) + dj
					if Vector2(i + 0.5 - pu.x, j + 0.5 - pu.z).length() <= 1.6 and _t(i, j) == EDIF:
						_poner(i, j, INTERIOR)
	_marcar_gradas()


## Gradas del estadio y de la plaza de toros: lo que no se pisa dentro de
## ellos son gradas (ESPECIAL), no edificios de relleno.
func _marcar_gradas() -> void:
	if m.has("estadio"):
		_forma({"rect": m.estadio.rect}, func(i: int, j: int) -> void:
			if _t(i, j) == EDIF:
				_poner(i, j, ESPECIAL))
	if m.has("plaza_toros"):
		var pt: Dictionary = m.plaza_toros
		_forma({"centro": pt.centro, "radio": pt.grada}, func(i: int, j: int) -> void:
			if _t(i, j) == EDIF:
				_poner(i, j, ESPECIAL))


func _puntos(lista: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q in lista:
		r.append(Vector2(float(q[0]), float(q[1])))
	return r


static func linea_calle(c: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q in c.puntos:
		pts.append(Vector2(float(q[0]), float(q[1])))
	if c.get("cerrada", false):
		return _catmull_cerrada(pts)
	if c.get("curva", false):
		return _catmull(pts)
	return pts


static func _catmull(p0: PackedVector2Array) -> PackedVector2Array:
	if p0.size() < 3:
		return p0
	var p := PackedVector2Array()
	p.append(p0[0] * 2 - p0[1])
	p.append_array(p0)
	p.append(p0[p0.size() - 1] * 2 - p0[p0.size() - 2])
	var out := PackedVector2Array()
	for i in range(1, p.size() - 2):
		var n := maxi(2, int(p[i].distance_to(p[i + 1])))
		for k in n:
			out.append(_cr(p[i - 1], p[i], p[i + 1], p[i + 2], float(k) / n))
	out.append(p[p.size() - 2])
	return out


static func _catmull_cerrada(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var k := maxi(2, int(p[i].distance_to(p[(i + 1) % n])))
		for j in k:
			out.append(_cr(p[(i - 1 + n) % n], p[i], p[(i + 1) % n], p[(i + 2) % n], float(j) / k))
	out.append(out[0])
	return out


static func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)


func _linea(pts: PackedVector2Array, ancho: float, tipo: int, solo_cerrado: bool) -> void:
	var r := ancho * 0.5 + 0.2
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		var ab := b - a
		var l2 := maxf(ab.length_squared(), 1e-6)
		for j in range(maxi(int(floor(minf(a.y, b.y) - r)), 0), mini(int(ceil(maxf(a.y, b.y) + r)) + 1, h)):
			for i in range(maxi(int(floor(minf(a.x, b.x) - r)), 0), mini(int(ceil(maxf(a.x, b.x) + r)) + 1, w)):
				var p := Vector2(i + 0.5, j + 0.5)
				var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
				if p.distance_squared_to(a + ab * t) > r * r:
					continue
				var idx := j * w + i
				if solo_cerrado and pisable(rej[idx]):
					continue
				rej[idx] = tipo
				tinte[idx] = 0
				if tipo != MUELLE:
					mojado[idx] = 0


## Llama a cb(i, j) para cada celda dentro de una forma (rect, círculo, polígono).
func _forma(f: Dictionary, cb: Callable) -> void:
	if f.has("rect"):
		var r: Array = f.rect
		for j in range(maxi(int(round(r[1])), 0), mini(int(round(r[3])), h)):
			for i in range(maxi(int(round(r[0])), 0), mini(int(round(r[2])), w)):
				cb.call(i, j)
	elif f.has("poligono"):
		var pol := _puntos(f.poligono)
		var mn := pol[0]
		var mx := pol[0]
		for q in pol:
			mn = mn.min(q)
			mx = mx.max(q)
		for j in range(maxi(int(mn.y), 0), mini(int(mx.y) + 1, h)):
			for i in range(maxi(int(mn.x), 0), mini(int(mx.x) + 1, w)):
				if Geometry2D.is_point_in_polygon(Vector2(i + 0.5, j + 0.5), pol):
					cb.call(i, j)
	elif f.has("centro"):
		var c := Vector2(float(f.centro[0]), float(f.centro[1]))
		var rad := float(f.radio)
		for j in range(maxi(int(c.y - rad) - 1, 0), mini(int(c.y + rad) + 2, h)):
			for i in range(maxi(int(c.x - rad) - 1, 0), mini(int(c.x + rad) + 2, w)):
				if Vector2(i + 0.5, j + 0.5).distance_to(c) <= rad:
					cb.call(i, j)


func _valla_celdas(v: Dictionary, cb: Callable) -> void:
	var c := Vector2(float(v.centro[0]), float(v.centro[1]))
	var rad := float(v.radio)
	var medio := rad_to_deg(float(v.get("hueco", 6.0)) * 0.5 / rad)
	for j in range(maxi(int(c.y - rad) - 2, 0), mini(int(c.y + rad) + 3, h)):
		for i in range(maxi(int(c.x - rad) - 2, 0), mini(int(c.x + rad) + 3, w)):
			var p := Vector2(i + 0.5, j + 0.5) - c
			if absf(p.length() - rad) > maxf(float(v.get("ancho", 1.0)) * 0.5, 0.5):
				continue
			var ang := rad_to_deg(atan2(p.y, p.x))
			var en_puerta := false
			for a in v.get("puertas", []):
				if absf(wrapf(ang - float(a), -180.0, 180.0)) <= medio:
					en_puerta = true
			if not en_puerta:
				cb.call(i, j)


## Puerta de un edificio, sobre el lado que mira a la calle.
func _puerta(e: Dictionary) -> Vector3:
	var r: Array = e.rect
	var p := v3(e.get("puerta", [(float(r[0]) + float(r[2])) * 0.5, r[3]]))
	var x0 := float(r[0])
	var z0 := float(r[1])
	var x1 := float(r[2])
	var z1 := float(r[3])
	match str(e.get("mira", "s")):
		"n":
			return Vector3(clampf(p.x, x0 + 1.5, x1 - 1.5), 0, z0)
		"s":
			return Vector3(clampf(p.x, x0 + 1.5, x1 - 1.5), 0, z1)
		"o":
			return Vector3(x0, 0, clampf(p.z, z0 + 1.5, z1 - 1.5))
		_:
			return Vector3(x1, 0, clampf(p.z, z0 + 1.5, z1 - 1.5))


static func normal_de(mira: String) -> Vector3:
	match mira:
		"n":
			return Vector3(0, 0, -1)
		"s":
			return Vector3(0, 0, 1)
		"o":
			return Vector3(-1, 0, 0)
	return Vector3(1, 0, 0)


## Las celdas de edificio sueltas (que no llenan un bloque de 2 m) pasan a
## ser acera; los bloques se juntan en edificios de hasta 12 m de lado.
func _bloques() -> void:
	var bw := int(w / BLOQUE)
	var bh := int(h / BLOQUE)
	var lleno := PackedByteArray()
	lleno.resize(bw * bh)
	for bj in bh:
		for bi in bw:
			var todo := true
			for dj in BLOQUE:
				for di in BLOQUE:
					if _t(bi * BLOQUE + di, bj * BLOQUE + dj) != EDIF:
						todo = false
			lleno[bj * bw + bi] = 1 if todo else 0
	for j in h:
		for i in w:
			if rej[j * w + i] != EDIF:
				continue
			var bi := int(i / BLOQUE)
			var bj := int(j / BLOQUE)
			if bi >= bw or bj >= bh or lleno[bj * bw + bi] == 0:
				rej[j * w + i] = ACERA
	var hecho := PackedByteArray()
	hecho.resize(bw * bh)
	for bj in bh:
		for bi in bw:
			if lleno[bj * bw + bi] == 0 or hecho[bj * bw + bi] == 1:
				continue
			var ww := 1
			var tope := MAX_BLOQUES - _r.randi() % 3
			while ww < tope and bi + ww < bw and lleno[bj * bw + bi + ww] == 1 and hecho[bj * bw + bi + ww] == 0:
				ww += 1
			var hh := 1
			var sigue := true
			while sigue and hh < tope and bj + hh < bh:
				for k in ww:
					if lleno[(bj + hh) * bw + bi + k] == 0 or hecho[(bj + hh) * bw + bi + k] == 1:
						sigue = false
				if sigue:
					hh += 1
			for dj in hh:
				for di in ww:
					hecho[(bj + dj) * bw + bi + di] = 1
			_edificios.append(Rect2i(bi * BLOQUE, bj * BLOQUE, ww * BLOQUE, hh * BLOQUE))


# ---------------------------------------------------------------------
#  Suelo
# ---------------------------------------------------------------------

func _color_suelo(t: int, i: int, j: int) -> Color:
	var playa := estilo == "playa"
	if i >= 0 and j >= 0 and i < w and j < h and tinte[j * w + i] > 0 and pisable(t):
		var ti := tinte[j * w + i]
		var base: Color = COL_SUELOS[ti]
		if ti in [1, 4]:
			# Césped segado a franjas
			return base.darkened(0.07) if int(j / 3) % 2 == 0 else base
		return base
	match t:
		ANCHA, MEDIA, SALIDA:
			if estilo == "obras" and hash(Vector2i(int(i / 5), int(j / 5))) % 3 == 0:
				return COL.tierra
			return COL.asfalto if not playa else Color(0.78, 0.72, 0.64)
		ESTRECHA:
			return COL.adoquin if not playa else Color(0.85, 0.82, 0.76)
		PLAZA:
			return COL.plaza if not playa else Color(0.88, 0.84, 0.76)
		PATIO:
			return COL.patio
		CALLEJON:
			return COL.callejon if not playa else Color(0.82, 0.72, 0.53)
		ARENA:
			return COL.arena if estilo != "cayetano" else ALBERO
		TIERRA:
			return COL.tierra
		MUELLE:
			return COL.muelle
		ACERA:
			return COL.acera if estilo != "obras" else Color(0.6, 0.58, 0.55)
		INTERIOR:
			return COL.interior
		ZANJA:
			return Color(0.22, 0.16, 0.12)
	return COL.asfalto


func _suelo() -> void:
	# Suelo físico único, algo más grande que el barrio
	_colision(Vector3(-60, -0.4, -60), Vector3(w + 120, 0.4, h + 120))
	# Suelo de fuera. En la ciudad unida se solapa con el del vecino: cada
	# barrio un poco más abajo para que no parpadeen.
	var bajo := -0.25 - (0.03 * maxi(Barrios.lista().find(id), 0) if en_ciudad else 0.0)
	_mc(Vector3(-100, 0, -100)).caja(Vector3(-60, bajo, -60), Vector3(w + 120, 0.05, h + 120), Color(0.28, 0.26, 0.27))
	# Cada tipo de suelo en rectángulos del mismo color
	var visto := PackedByteArray()
	visto.resize(w * h)
	for j in h:
		for i in w:
			var t := rej[j * w + i]
			if visto[j * w + i] == 1 or t in [EDIF, OBST, VALLA, ESPECIAL, AGUA]:
				continue
			var col := _color_suelo(t, i, j)
			var moj := mojado[j * w + i]
			var ww := 1
			while i + ww < w and ww < 24 and visto[j * w + i + ww] == 0 and rej[j * w + i + ww] == t and mojado[j * w + i + ww] == moj and _color_suelo(t, i + ww, j) == col:
				ww += 1
			var hh := 1
			var sigue := true
			while sigue and j + hh < h and hh < 24:
				for k in ww:
					var idx := (j + hh) * w + i + k
					if visto[idx] == 1 or rej[idx] != t or mojado[idx] != moj or _color_suelo(t, i + k, j + hh) != col:
						sigue = false
				if sigue:
					hh += 1
			for dj in hh:
				for di in ww:
					visto[(j + dj) * w + i + di] = 1
			if t == MUELLE and moj == 0:
				continue  # sobre la arena el muelle va en alto (se pasa por debajo)
			var arriba := 0.02
			if t == ACERA:
				arriba = 0.12
			elif t == MUELLE:
				arriba = 0.25
			elif t == ZANJA:
				arriba = -0.35
			var p := Vector3(i, -0.2, j)
			_mc(p).caja(p, Vector3(ww, 0.2 + arriba, hh), col.darkened(0.03 * float((i + j) % 2)))
	# Agua: una lámina que llega hasta el horizonte
	for a in m.get("agua", []):
		var caja := [1e9, 1e9, -1e9, -1e9]
		_forma(a, func(i: int, j: int) -> void:
			caja[0] = minf(caja[0], i)
			caja[1] = minf(caja[1], j)
			caja[2] = maxf(caja[2], i + 1)
			caja[3] = maxf(caja[3], j + 1))
		if caja[0] < caja[2]:
			_agua(Rect2(caja[0], caja[1], caja[2] - caja[0], caja[3] - caja[1]))
	_muelle_alto()


func _agua(r: Rect2) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r.size.x + 400, r.size.y + 400)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COL.agua
	mat.metallic = 0.2
	mat.roughness = 0.15
	mi.material_override = mat
	mi.position = Vector3(r.get_center().x + 200, -0.12, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)


## El muelle pasa en alto sobre la arena (por debajo se camina) y queda
## a ras del agua fuera de la playa.
func _muelle_alto() -> void:
	for mu in m.get("muelles", []):
		var pts := _puntos(mu.puntos)
		var a := float(mu.ancho)
		for k in pts.size() - 1:
			var d := pts[k + 1] - pts[k]
			var n := int(d.length())
			var perp := Vector3(-d.y, 0, d.x).normalized()
			for s in n:
				var q := pts[k] + d * (float(s) / n)
				var i := int(q.x)
				var j := int(q.y)
				if j < 0 or j >= h or i < 0 or i >= w or mojado[j * w + i] == 1:
					continue
				var p := Vector3(q.x, 0, q.y)
				var c := _mc(p)
				var desde := p - perp * a * 0.5
				var hasta := p + perp * a * 0.5
				var mn := desde.min(hasta)
				var tam := (hasta - desde).abs()
				c.caja(Vector3(mn.x - 0.5, 3.4, mn.z - 0.5), Vector3(tam.x + 1.0, 0.25, tam.z + 1.0), COL.muelle)
				if s % 4 == 0:
					for lado in [-1.0, 1.0]:
						var pie: Vector3 = p + perp * (a * 0.5 + 0.1) * lado
						c.caja(pie + Vector3(-0.15, 0, -0.15), Vector3(0.3, 3.4, 0.3), COL.muelle.darkened(0.3))


# ---------------------------------------------------------------------
#  Edificios
# ---------------------------------------------------------------------

func _edificios_normales() -> void:
	var semilla := 0
	for r: Rect2i in _edificios:
		semilla += 1
		var caras := []
		if _lado_abierto(r.position.x, r.position.y - 1, r.size.x, 1):
			caras.append("n")
		if _lado_abierto(r.position.x, r.end.y, r.size.x, 1):
			caras.append("s")
		if _lado_abierto(r.position.x - 1, r.position.y, 1, r.size.y):
			caras.append("o")
		if _lado_abierto(r.end.x, r.position.y, 1, r.size.y):
			caras.append("e")
		var plantas := 1 + _r.randi() % 3
		if _cerca_de(r, PLAZA):
			plantas += 1
		var azotea := _en_azotea(r)
		if azotea:
			# Superhéroes: rascacielos con azotea (de ahí saltan los que caen del cielo).
			plantas += Numeros.i("barrio_superheroes", "plantas_azotea_min") + _r.randi() % (Numeros.i("barrio_superheroes", "plantas_azotea_extra") + 1)
		var x0 := float(r.position.x)
		var z0 := float(r.position.y)
		var x1 := float(r.end.x)
		var z1 := float(r.end.y)
		var c := _mc(Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5))
		if caras.is_empty():
			# Por dentro de la manzana: solo el volumen
			c.caja(Vector3(x0, 0, z0), Vector3(x1 - x0, Edificios.ALTO_BAJO + plantas * Edificios.ALTO_PLANTA - 0.2, z1 - z0), Color(0.6, 0.5, 0.45) if not azotea else Color(0.36, 0.4, 0.48))
			if azotea:
				_detalles_azotea(c, x0, z0, x1, z1, Edificios.ALTO_BAJO + plantas * Edificios.ALTO_PLANTA - 0.2, semilla)
			continue
		if estilo == "fantasma" and _en_cuesta(Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)):
			_bancal(c, x0, z0, x1, z1)
			continue
		if estilo == "cayetano":
			_chale(c, x0, z0, x1, z1, caras, semilla)
		elif estilo == "rico":
			_mansion_abandonada(c, x0, z0, x1, z1, caras, semilla)
		elif estilo == "obras" and _r.randf() < 0.3:
			Edificios.en_obras(c, x0, z0, x1, z1, plantas, semilla * 31)
		else:
			var pal: Array = []
			if estilo == "playa":
				pal = PALETA_PLAYA
			elif estilo == "obras":
				pal = PALETA_OBRAS
			elif estilo == "futbolero":
				pal = PALETA_FUTBOLERO
			elif estilo == "jubilados":
				pal = PALETA_JUBILADOS
			elif estilo == "superheroes":
				pal = PALETA_SUPER
			elif estilo == "fantasma":
				pal = PALETA_FANTASMA
			Edificios.edificio(c, x0, z0, x1, z1, plantas, caras, semilla * 31 + hash(id) % 97, pal)
			if azotea:
				_detalles_azotea(c, x0, z0, x1, z1, Edificios.ALTO_BAJO + plantas * Edificios.ALTO_PLANTA, semilla)


## ¿Está el bloque dentro de una de las azoteas del plano? (Superhéroes)
func _en_azotea(r: Rect2i) -> bool:
	var centro := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5)
	for a in m.get("azoteas", []):
		var q: Array = a.rect
		if centro.x >= float(q[0]) and centro.x <= float(q[2]) and centro.y >= float(q[1]) and centro.y <= float(q[3]):
			return true
	return false


## Lo que hay en una azotea: depósito de agua con patas, antena con luz
## roja o máquinas de aire, y un foco que apunta al cielo.
func _detalles_azotea(c: MallaCajas, x0: float, z0: float, x1: float, z1: float, alto: float, semilla: int) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	match semilla % 4:
		0:
			for dx in [-0.6, 0.6]:
				for dz in [-0.6, 0.6]:
					c.caja(Vector3(cx + dx - 0.1, alto, cz + dz - 0.1), Vector3(0.2, 1.6, 0.2), Edificios.HIERRO)
			c.caja(Vector3(cx - 0.9, alto + 1.6, cz - 0.9), Vector3(1.8, 2.2, 1.8), Color(0.45, 0.32, 0.22))
			c.caja(Vector3(cx - 1.0, alto + 3.8, cz - 1.0), Vector3(2.0, 0.35, 2.0), Color(0.3, 0.3, 0.32))
		1:
			c.caja(Vector3(cx - 0.1, alto, cz - 0.1), Vector3(0.2, 5.0, 0.2), Edificios.HIERRO)
			c.caja(Vector3(cx - 0.6, alto + 3.5, cz - 0.05), Vector3(1.2, 0.12, 0.1), Edificios.HIERRO)
			c.caja(Vector3(cx - 0.15, alto + 5.0, cz - 0.15), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.15, 0.1) * 2.0)
		2:
			for k in 2:
				c.caja(Vector3(x0 + 0.8 + k * 1.6, alto, z0 + 0.8), Vector3(1.2, 0.9, 1.0), Color(0.75, 0.76, 0.78))
		_:
			c.caja(Vector3(cx - 0.5, alto, cz - 0.5), Vector3(1.0, 0.6, 1.0), Color(0.3, 0.3, 0.32))
			c.caja(Vector3(cx - 0.4, alto + 0.6, cz - 0.4), Vector3(0.8, 0.5, 0.8), Color(1.0, 0.95, 0.75) * 1.6)


func _lado_abierto(i0: int, j0: int, nw: int, nh: int) -> bool:
	for j in range(j0, j0 + nh):
		for i in range(i0, i0 + nw):
			var t := _t(i, j)
			if pisable(t) and t != INTERIOR:
				return true
	return false


func _cerca_de(r: Rect2i, tipo: int) -> bool:
	for j in range(r.position.y - 2, r.end.y + 2):
		for i in range(r.position.x - 2, r.end.x + 2):
			if _t(i, j) == tipo:
				return true
	return false


func _colisiones() -> void:
	for r: Rect2i in _edificios:
		_colision(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 16, r.size.y))
	# Lo demás que no se pisa: agua, obstáculos, zanjas, vallas, edificios especiales
	var visto := PackedByteArray()
	visto.resize(w * h)
	for j in h:
		for i in w:
			var t := rej[j * w + i]
			if visto[j * w + i] == 1 or t < AGUA:
				continue
			var ww := 1
			while i + ww < w and visto[j * w + i + ww] == 0 and rej[j * w + i + ww] >= AGUA:
				ww += 1
			var hh := 1
			var sigue := true
			while sigue and j + hh < h:
				for k in ww:
					if visto[(j + hh) * w + i + k] == 1 or rej[(j + hh) * w + i + k] < AGUA:
						sigue = false
				if sigue:
					hh += 1
			for dj in hh:
				for di in ww:
					visto[(j + dj) * w + i + di] = 1
			_colision(Vector3(i, 0, j), Vector3(ww, 16, hh))
	# Bordes del barrio. En la ciudad unida, con un hueco en cada salida a un
	# barrio construido: por ahí se pasa andando al de al lado.
	var huecos := {"n": [], "s": [], "o": [], "e": []}
	if en_ciudad:
		for sal in m.get("salidas", []):
			if not str(sal.a) in Barrios.lista():
				continue
			var pts := _puntos(sal.puntos)
			var fin := pts[pts.size() - 1]
			var mitad := float(sal.ancho) * 0.5 + 1.0
			if fin.x >= w - 1.5:
				huecos.e.append(Vector2(fin.y - mitad, fin.y + mitad))
			elif fin.x <= 1.5:
				huecos.o.append(Vector2(fin.y - mitad, fin.y + mitad))
			elif fin.y <= 1.5:
				huecos.n.append(Vector2(fin.x - mitad, fin.x + mitad))
			elif fin.y >= h - 1.5:
				huecos.s.append(Vector2(fin.x - mitad, fin.x + mitad))
	_borde(-2.0, w + 2.0, -2.0, true, huecos.n)
	_borde(-2.0, w + 2.0, float(h), true, huecos.s)
	_borde(0.0, float(h), -2.0, false, huecos.o)
	_borde(0.0, float(h), float(w), false, huecos.e)


## Pared del borde de "desde" a "hasta" (en X si "en_x", si no en Z), de 2 m
## de grueso a partir de "fijo", sin los tramos de "huecos".
func _borde(desde: float, hasta: float, fijo: float, en_x: bool, huecos: Array) -> void:
	huecos.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var tramos: Array = []
	var ini := desde
	for hu: Vector2 in huecos:
		tramos.append(Vector2(ini, hu.x))
		ini = maxf(ini, hu.y)
	tramos.append(Vector2(ini, hasta))
	for t: Vector2 in tramos:
		if t.y - t.x < 0.05:
			continue
		if en_x:
			_colision(Vector3(t.x, 0, fijo), Vector3(t.y - t.x, 16, 2))
		else:
			_colision(Vector3(fijo, 0, t.x), Vector3(2, 16, t.y - t.x))


## Ciudad alrededor (fuera del plano), para que el horizonte no quede vacío.
func _alrededores() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(id) + 5
	var lados := [[Vector2(-42, -42), Vector2(w + 42, 0)], [Vector2(-42, h), Vector2(w + 42, h + 42)], [Vector2(-42, 0), Vector2(0, h)], [Vector2(w, 0), Vector2(w + 42, h)]]
	var salidas: Array = []
	for s in m.get("salidas", []):
		salidas.append(v3(s.puntos[s.puntos.size() - 1]))
	var otros := _otros_barrios() if en_ciudad else ([] as Array[Rect2])
	for l in lados:
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var x := a.x
		while x < b.x:
			var z := a.y
			while z < b.y:
				var c := Vector3(x + 7, 0, z + 7)
				var cerca := false
				for s: Vector3 in salidas:
					if Vector2(c.x - s.x, c.z - s.z).length() < 15.0:
						cerca = true
				var al_mar := estilo == "playa" and c.x > w * 0.55
				for o in otros:
					if o.intersects(Rect2(x, z, 14, 14)):
						cerca = true  # ahí ya está el barrio vecino
				if not cerca and not al_mar:
					_mc(Vector3(-100, 0, -100)).caja(Vector3(x, 0, z), Vector3(14, r.randf_range(8, 22), 14), Color(0.55, 0.45, 0.45).darkened(r.randf() * 0.3))
				z += 14
			x += 14
	# Los hitos de los barrios vecinos, a lo lejos (en la ciudad unida se ven
	# los de verdad).
	if en_ciudad:
		return
	var ciudad: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://datos/mapas/ciudad.json"))
	if typeof(ciudad) != TYPE_DICTIONARY:
		return
	var origen := Vector2.ZERO
	for b in ciudad.barrios:
		if b.id == id:
			origen = Vector2(float(b.origen[0]), float(b.origen[1]))
	for b in ciudad.barrios:
		if b.id == id:
			continue
		var otro := datos_mapa(str(b.id))
		if otro.has("hito"):
			_hito(otro.hito, Vector2(float(b.origen[0]), float(b.origen[1])) - origen, true)


# ---------------------------------------------------------------------
#  Edificios especiales: gimnasio, bar del jefe, salas, grúa, barco
# ---------------------------------------------------------------------

## Caja en el marco de una puerta: «lat» a lo largo de la fachada, «f» hacia fuera.
func _caja_l(c: MallaCajas, o: Vector3, n: Vector3, lat0: float, lat1: float, y0: float, y1: float, f0: float, f1: float, col: Color) -> void:
	var l := Vector3(n.z, 0, -n.x)
	var a := o + l * lat0 + n * f0 + Vector3(0, y0, 0)
	var b := o + l * lat1 + n * f1 + Vector3(0, y1, 0)
	c.caja(a.min(b), (b - a).abs(), col, true)


func _especiales() -> void:
	var eds: Dictionary = m.get("edificios", {})
	for k in eds:
		var e: Dictionary = eds[k]
		var uso := str(e.get("uso", k))
		match uso:
			"gimnasio":
				_gimnasio(e)
			"bar_jefe":
				_bar_jefe(e)
			"grua":
				_grua(e)
			"barco":
				_barco(e)
			_:
				if e.get("entrable", false):
					_sala(e, uso)
	if m.has("estadio"):
		_estadio()
	if estilo == "jubilados":
		_ropa_tendida()
		_estanque()
	if estilo == "fantasma":
		_cementerio()
	if m.has("plaza_toros"):
		_plaza_toros()
	for pl in m.get("plazas", []):
		match str(pl.get("suelo", "")):
			"tenis":
				if pl.has("rect"):
					_pista_tenis(_rect(pl))
			"golf":
				_hoyo_golf(pl)
	for pl in m.get("plazas", []):
		if str(pl.get("suelo", "")) == "pista" and pl.has("rect"):
			_porterias_pista(_rect(pl))


func _rect(e: Dictionary) -> Rect2:
	var r: Array = e.rect
	return Rect2(float(r[0]), float(r[1]), float(r[2]) - float(r[0]), float(r[3]) - float(r[1]))


func _gimnasio(e: Dictionary) -> void:
	var r := _rect(e)
	var n := normal_de(str(e.get("mira", "s")))
	var o := _puerta(e)
	var c := _mc(o)
	c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 7.5, r.size.y), Color(0.72, 0.74, 0.78), true, 0.1)
	_caja_l(c, o, n, -1.3, 1.3, 0, 2.8, 0, 0.12, Color(0.2, 0.18, 0.2))
	_caja_l(c, o, n, -1.45, 1.45, 2.8, 2.98, 0, 0.2, Color(0.85, 0.15, 0.12))
	for lado in [-1.0, 1.0]:
		var a := 2.0 if lado > 0 else -4.6
		_caja_l(c, o, n, a, a + 2.6, 0.9, 2.7, 0, 0.08, Color(0.18, 0.24, 0.32))
		_caja_l(c, o, n, a + 0.9, a + 1.7, 1.4, 2.2, 0.04, 0.1, Color(0.85, 0.15, 0.12))
	_caja_l(c, o, n, -4.2, 4.2, 3.6, 5.2, 0, 0.25, Color(0.12, 0.1, 0.14))
	_cartel(tr(cfg.get_value("carteles", "gimnasio", "CARTEL_GIMNASIO")), o + n * 0.32 + Vector3(0, 4.4, 0), n, Color(1.0, 0.85, 0.3), 150)
	sitios["gimnasio"] = o
	sitios["gimnasio_n"] = n


func _bar_jefe(e: Dictionary) -> void:
	var r := _rect(e)
	var n := normal_de(str(e.get("mira", "s")))
	var o := _puerta(e)
	var c := _mc(o)
	if estilo == "jubilados":
		# Casa de la costurera: dos plantas encaladas, puerta de madera,
		# escaparate con ovillos y su cartel.
		c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 7.0, r.size.y), Color(0.95, 0.93, 0.88), true, 0.1)
		var largo_c := r.size.x if absf(n.z) > 0.5 else r.size.y
		_caja_l(c, o, n, -largo_c * 0.5, largo_c * 0.5, 0, 0.6, 0, 0.1, Color(0.55, 0.45, 0.4))
		_caja_l(c, o, n, -0.9, 0.9, 0, 2.5, 0, 0.12, Color(0.38, 0.22, 0.12))
		for lado in [-1.0, 1.0]:
			var a: float = lado * 3.0
			_caja_l(c, o, n, a - 1.2, a + 1.2, 0.8, 2.4, 0, 0.1, Color(0.6, 0.78, 0.85))
			for k in 3:
				var col: Color = [Color(0.88, 0.36, 0.45), Color(0.4, 0.58, 0.9), Color(0.96, 0.8, 0.38)][k]
				_caja_l(c, o, n, a - 0.9 + k * 0.6, a - 0.5 + k * 0.6, 0.85, 1.25, 0.1, 0.4, col)
		# Toldo a rayas moradas y balcón con macetas
		for k in 6:
			var a := -3.6 + k * 1.2
			_caja_l(c, o, n, a, a + 1.2, 2.8, 2.92, 0, 1.1, Color(0.5, 0.25, 0.55) if k % 2 == 0 else Color(0.95, 0.93, 0.9))
		_caja_l(c, o, n, -2.0, 2.0, 4.2, 4.32, 0, 0.8, Color(0.3, 0.3, 0.32))
		for k in 4:
			_caja_l(c, o, n, -1.6 + k * 1.0, -1.2 + k * 1.0, 4.32, 4.7, 0.5, 0.8, Color(0.75, 0.35, 0.2))
		_cartel(tr(cfg.get_value("carteles", "bar_jefe", "")), o + n * 1.2 + Vector3(0, 3.4, 0), n, Color(0.95, 0.75, 0.95), 90)
		sitios["puerta_jefe"] = o
		sitios["jefe_n"] = n
		return
	if estilo == "cayetano":
		# Toriles de la plaza: muro encalado con zócalo albero y un portón
		# rojo de tablones, con su cartel.
		c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 5.0, r.size.y), Color(0.97, 0.95, 0.9), true, 0.08)
		var largo_t := r.size.x if absf(n.z) > 0.5 else r.size.y
		_caja_l(c, o, n, -largo_t * 0.5, largo_t * 0.5, 0, 0.9, 0, 0.1, ALBERO)
		_caja_l(c, o, n, -largo_t * 0.5, largo_t * 0.5, 4.6, 5.0, 0, 0.15, ALBERO)
		_caja_l(c, o, n, -1.8, 1.8, 0, 3.2, 0, 0.14, Color(0.6, 0.12, 0.1))
		for k in 6:
			_caja_l(c, o, n, -1.7 + k * 0.6, -1.62 + k * 0.6, 0, 3.1, 0.14, 0.18, Color(0.42, 0.08, 0.06))
		_caja_l(c, o, n, -1.8, 1.8, 1.5, 1.7, 0.14, 0.2, Color(0.25, 0.22, 0.2))
		_cartel(tr(cfg.get_value("carteles", "bar_jefe", "")), o + n * 0.25 + Vector3(0, 3.9, 0), n, Color(0.95, 0.8, 0.35), 90)
		sitios["puerta_jefe"] = o
		sitios["jefe_n"] = n
		return
	if estilo == "fantasma":
		_casa_encantada(e)
		return
	if estilo == "rico":
		# La mansión del campeón: tres plantas color crema, columnas, una
		# escalinata, puerta doble dorada y su cartel. Lo único cuidado del barrio.
		c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 12.0, r.size.y), Color(0.95, 0.92, 0.84), true, 0.06)
		var largo_m := r.size.x if absf(n.z) > 0.5 else r.size.y
		_caja_l(c, o, n, -largo_m * 0.5, largo_m * 0.5, 11.4, 12.4, 0, 0.6, ORO_CAMPEON)
		for k in 3:
			_caja_l(c, o, n, -3.5 - k * 0.5, 3.5 + k * 0.5, 0, 0.3 * (3 - k), k * 0.6, k * 0.6 + 0.6, Color(0.9, 0.88, 0.82))
		for k in 6:
			var a := -largo_m * 0.4 + k * largo_m * 0.16
			if absf(a) < 2.2:
				continue
			_caja_l(c, o, n, a - 0.4, a + 0.4, 0, 10.5, 0.6, 1.4, Color(0.97, 0.95, 0.9))
		_caja_l(c, o, n, -1.6, 1.6, 0, 3.6, 0, 0.14, ORO_CAMPEON.darkened(0.15))
		_caja_l(c, o, n, -0.05, 0.05, 0, 3.6, 0.14, 0.2, Color(0.3, 0.22, 0.1))
		for fila in 2:
			for k in 5:
				var a := -largo_m * 0.4 + k * largo_m * 0.2
				_caja_l(c, o, n, a - 0.7, a + 0.7, 4.6 + fila * 3.4, 6.6 + fila * 3.4, 0, 0.1, Color(0.2, 0.3, 0.4))
		_cartel(tr(cfg.get_value("carteles", "bar_jefe", "")), o + n * 0.25 + Vector3(0, 4.1, 0), n, ORO_CAMPEON, 110)
		sitios["puerta_jefe"] = o
		sitios["jefe_n"] = n
		return
	if estilo == "superheroes":
		# El cuartel del jefe: un búnker de hormigón oscuro, portón morado
		# con remaches dorados y una franja de luz encima.
		c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 6.0, r.size.y), Color(0.24, 0.24, 0.28), true, 0.1)
		var largo_q := r.size.x if absf(n.z) > 0.5 else r.size.y
		_caja_l(c, o, n, -largo_q * 0.5, largo_q * 0.5, 5.4, 6.0, 0, 0.2, Color(0.35, 0.2, 0.45))
		_caja_l(c, o, n, -1.6, 1.6, 0, 3.0, 0, 0.14, Color(0.4, 0.18, 0.5))
		for k in 4:
			_caja_l(c, o, n, -1.4 + k * 0.9, -1.25 + k * 0.9, 0.4, 2.7, 0.14, 0.2, Color(0.95, 0.75, 0.25))
		_caja_l(c, o, n, -2.4, 2.4, 3.3, 3.5, 0, 0.2, Color(0.75, 0.55, 1.0) * 1.8)
		_cartel(tr(cfg.get_value("carteles", "bar_jefe", "")), o + n * 0.25 + Vector3(0, 4.3, 0), n, Color(0.95, 0.75, 0.35), 100)
		sitios["puerta_jefe"] = o
		sitios["jefe_n"] = n
		return
	if estilo == "futbolero":
		# Vestuario del árbitro, bajo la grada: hormigón, puerta y cartel.
		c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 4.2, r.size.y), HORMIGON.darkened(0.1), true, 0.1)
		_caja_l(c, o, n, -1.1, 1.1, 0, 2.5, 0, 0.1, Color(0.12, 0.12, 0.14))
		_caja_l(c, o, n, -2.6, 2.6, 2.8, 3.7, 0, 0.12, Color(0.1, 0.1, 0.1))
		_cartel(tr(cfg.get_value("carteles", "bar_jefe", "")), o + n * 0.2 + Vector3(0, 3.25, 0), n, Color(1.0, 0.95, 0.4), 90)
		sitios["puerta_jefe"] = o
		sitios["jefe_n"] = n
		return
	c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 9.6, r.size.y), Color(0.45, 0.22, 0.18), true, 0.15)
	var largo := r.size.x if absf(n.z) > 0.5 else r.size.y
	_caja_l(c, o, n, -largo * 0.5, largo * 0.5, 0, 3.6, 0, 0.12, Color(0.3, 0.14, 0.1))
	_caja_l(c, o, n, -1.0, 1.0, 0, 2.6, 0.12, 0.2, Color(0.35, 0.2, 0.1))
	for lado in [-1.0, 1.0]:
		_caja_l(c, o, n, lado * 3.2 - 1.2, lado * 3.2 + 1.2, 0.8, 2.4, 0.12, 0.18, Color(0.42, 0.36, 0.2))
	for k in 6:
		var a := -5.5 + k * 1.85
		_caja_l(c, o, n, a, a + 1.85, 2.9, 3.02, 0, 1.4, Color(0.15, 0.45, 0.3) if k % 2 == 0 else Color(0.9, 0.88, 0.8))
	_caja_l(c, o, n, -3.5, 3.5, 3.9, 5.3, 0.1, 0.35, Color(0.1, 0.08, 0.08))
	_cartel(tr(cfg.get_value("carteles", "bar_jefe", "")), o + n * 0.45 + Vector3(0, 4.6, 0), n, Color(1.0, 0.45, 0.3), 140)
	for k in 5:
		_caja_l(c, o, n, 2.0 + k * 0.3, 2.12 + k * 0.3, 0, 0.4, 0.5, 0.62, Color(0.2, 0.45, 0.2))
	_caja_l(c, o, n, -3.6, -2.7, 0, 1.0, 0.6, 1.2, Color(0.75, 0.6, 0.15))
	sitios["puerta_jefe"] = o
	sitios["jefe_n"] = n


## Sala en la que se entra (bodega del maestro, caseta de obra...).
func _sala(e: Dictionary, uso: String) -> void:
	var r := _rect(e)
	var x0 := r.position.x
	var z0 := r.position.y
	var x1 := r.end.x
	var z1 := r.end.y
	var mira := str(e.get("mira", "o"))
	var pu := _puerta(e)
	var c := _mc(pu)
	var alto := 3.4
	var g := 0.4
	var hueco := 1.4
	var caseta := uso == "caseta_maestro"
	var palco := uso == "palco"
	var pared := Color(0.5, 0.42, 0.34) if not caseta else Color(0.92, 0.92, 0.88)
	c.caja(Vector3(x0, 0.01, z0), Vector3(r.size.x, 0.03, r.size.y), COL.interior if not caseta else Color(0.7, 0.68, 0.62))
	# Las cuatro paredes; la de la puerta, con hueco
	var lados := {"n": [Vector3(x0 - g, 0, z0 - g), Vector3(r.size.x + g * 2, alto, g)], "s": [Vector3(x0 - g, 0, z1), Vector3(r.size.x + g * 2, alto, g)],
		"o": [Vector3(x0 - g, 0, z0), Vector3(g, alto, r.size.y)], "e": [Vector3(x1, 0, z0), Vector3(g, alto, r.size.y)]}
	for lado in lados:
		var d: Vector3 = lados[lado][0]
		var t: Vector3 = lados[lado][1]
		if lado != mira:
			_pared(c, d, t, pared)
		elif lado in ["n", "s"]:
			_pared(c, d, Vector3(pu.x - hueco - d.x, alto, g), pared)
			_pared(c, Vector3(pu.x + hueco, 0, d.z), Vector3(d.x + t.x - pu.x - hueco, alto, g), pared)
			c.caja(Vector3(pu.x - hueco, 2.6, d.z), Vector3(hueco * 2, alto - 2.6, g), pared)
		else:
			_pared(c, d, Vector3(g, alto, pu.z - hueco - d.z), pared)
			_pared(c, Vector3(d.x, 0, pu.z + hueco), Vector3(g, alto, d.z + t.z - pu.z - hueco), pared)
			c.caja(Vector3(d.x, 2.6, pu.z - hueco), Vector3(g, alto - 2.6, hueco * 2), pared)
	# Techo
	c.caja(Vector3(x0 - g, alto, z0 - g), Vector3(r.size.x + g * 2, 9.0 if not caseta else 0.3, r.size.y + g * 2), Color(0.8, 0.6, 0.45) if not caseta else Color(0.85, 0.85, 0.82), false, 0.1)
	_colision(Vector3(x0 - g, alto, z0 - g), Vector3(r.size.x + g * 2, 12.0, r.size.y + g * 2))
	var n := normal_de(mira)
	var cl := Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	if palco:
		# Palco del presidente: butacas rojas mirando al campo y una copa.
		for fila in 2:
			for k in int(r.size.x / 1.3) - 1:
				var p := Vector3(x0 + 0.9 + k * 1.3, 0.25 * fila, z1 - 1.6 - fila * 1.5)
				c.caja(p + Vector3(-0.45, 0, -0.4), Vector3(0.9, 0.5, 0.8), Color(0.65, 0.1, 0.12), true, 0.2)
				c.caja(p + Vector3(-0.45, 0.5, 0.25), Vector3(0.9, 0.7, 0.15), Color(0.55, 0.08, 0.1))
		c.caja(cl + Vector3(-0.6, 0, -2.4), Vector3(1.2, 0.9, 0.7), Color(0.4, 0.25, 0.15))
		c.caja(cl + Vector3(-0.15, 0.9, -2.2), Vector3(0.3, 0.5, 0.3), Color(0.95, 0.78, 0.25))
		c.caja(cl + Vector3(-0.25, 1.4, -2.3), Vector3(0.5, 0.25, 0.5), Color(0.95, 0.78, 0.25))
		_caja_l(c, pu, n, -2.2, 2.2, 2.7, 3.6, 0, 0.1, Color(0.1, 0.08, 0.07))
		_cartel(tr(cfg.get_value("carteles", "bar_maestro", "")), pu + n * 0.15 + Vector3(0, 3.15, 0), n, Color(1.0, 0.85, 0.4), 90)
	elif caseta:
		# Caseta de obra de Don Álvaro: mesa con planos, perchero y espejo
		c.caja(cl + Vector3(-1.2, 0, -2.6), Vector3(2.4, 0.8, 1.2), Color(0.85, 0.83, 0.8))
		c.caja(cl + Vector3(-1.0, 0.8, -2.5), Vector3(2.0, 0.02, 1.0), Color(0.55, 0.7, 0.9))
		c.caja(Vector3(x1 - 0.6, 0, z0 + 0.4), Vector3(0.1, 1.9, 0.1), Color(0.3, 0.25, 0.2))
		c.caja(Vector3(x1 - 0.2, 0.9, z1 - 2.0), Vector3(0.05, 1.2, 0.7), Color(0.75, 0.85, 0.95))
		_cartel(tr("CARTEL_CASETA_OBRA"), pu + n * 0.5 + Vector3(0, 2.95, 0), n, Color(1.0, 0.9, 0.4), 70)
	else:
		for k in 4:
			var p := Vector3(x1 - 1.0, 0, z0 + 1.0 + k * 1.3) if mira != "e" else Vector3(x0 + 1.0, 0, z0 + 1.0 + k * 1.3)
			c.caja(p + Vector3(-0.45, 0, -0.45), Vector3(0.9, 1.0, 0.9), Color(0.45, 0.28, 0.14), true, 0.25)
			c.caja(p + Vector3(-0.48, 0.2, -0.48), Vector3(0.96, 0.08, 0.96), Color(0.2, 0.2, 0.22))
		c.caja(Vector3(x0 + 0.3, 0, z1 - 0.7), Vector3(minf(4.0, r.size.x - 0.6), 2.2, 0.5), Color(0.35, 0.22, 0.12))
		for k in 10:
			c.caja(Vector3(x0 + 0.45 + k * 0.32, 1.0 + (k % 2) * 0.6, z1 - 0.62), Vector3(0.14, 0.4, 0.14), Color(0.55, 0.75, 0.9))
		_caja_l(c, pu, n, -2.2, 2.2, 2.7, 3.6, 0, 0.1, Color(0.1, 0.08, 0.07))
		_cartel(tr(cfg.get_value("carteles", "bar_maestro", "")), pu + n * 0.15 + Vector3(0, 3.15, 0), n, Color(0.8, 0.75, 0.6), 90)
	var luz := Ambiente.luz(padre, cl + Vector3(0, alto - 0.4, 0), Color(1.0, 0.75, 0.45), 2.2, 9.0)
	luz.shadow_enabled = false
	sitios["sala_maestro"] = r
	sitios["puerta_sala"] = pu
	sitios["sala_n"] = n


func _pared(c: MallaCajas, desde: Vector3, tam: Vector3, col: Color) -> void:
	if tam.x <= 0.01 or tam.z <= 0.01:
		return
	c.caja(desde, tam, col, true, 0.15)
	_colision(desde, tam)


## La grúa del capataz: cabina con puerta (se rompe a golpes); la torre
## alta es el hito del barrio.
func _grua(e: Dictionary) -> void:
	var r := _rect(e)
	var n := normal_de(str(e.get("mira", "s")))
	var o := _puerta(e)
	var c := _mc(o)
	var amarillo := Color(0.95, 0.72, 0.12)
	var gris := Color(0.3, 0.3, 0.32)
	c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 1.2, r.size.y), gris, true, 0.2)
	c.caja(Vector3(r.position.x + 0.5, 1.2, r.position.y + 0.5), Vector3(r.size.x - 1.0, 0.6, r.size.y - 1.0), gris.darkened(0.3))
	c.caja(Vector3(r.position.x + 1.0, 1.8, r.position.y + 0.8), Vector3(r.size.x - 2.0, 3.6, r.size.y - 1.6), amarillo, true, 0.15)
	_caja_l(c, o, n, 1.6, 3.8, 3.0, 4.6, -0.8, -0.72, Color(0.25, 0.35, 0.45))
	_caja_l(c, o, n, -3.8, -1.6, 3.0, 4.6, -0.8, -0.72, Color(0.25, 0.35, 0.45))
	# Hueco oscuro de la puerta en la base (la puerta de verdad la pone la pelea)
	_caja_l(c, o, n, -1.0, 1.0, 0, 2.5, -0.1, 0.02, Color(0.06, 0.06, 0.07))
	_caja_l(c, o, n, -1.2, 1.2, 2.5, 2.7, -0.1, 0.08, amarillo.darkened(0.2))
	_cartel(tr("CARTEL_GRUA"), o + n * -0.62 + Vector3(0, 5.0, 0), n, Color(0.1, 0.1, 0.1), 80)
	sitios["puerta_jefe"] = o + n * 1.0
	sitios["jefe_n"] = n
	sitios["puerta_grua"] = o + n * 0.1
	sitios["grua_rect"] = r


func _barco(e: Dictionary) -> void:
	var r := _rect(e)
	var n := normal_de(str(e.get("mira", "o")))
	var o := _puerta(e)
	var c := _mc(o)
	var madera := Color(0.42, 0.26, 0.15)
	# Casco encallado: capas que se estrechan hacia abajo
	for k in 5:
		var m2 := 1.6 - k * 0.35
		c.caja(Vector3(r.position.x + m2, k * 1.3, r.position.y + m2), Vector3(r.size.x - m2 * 2, 1.3, r.size.y - m2 * 2), madera.darkened(0.05 * k), true, 0.1)
	c.caja(Vector3(r.position.x, 6.5, r.position.y), Vector3(r.size.x, 0.4, r.size.y), Color(0.55, 0.4, 0.25))
	c.caja(Vector3(r.position.x - 0.2, 6.5, r.position.y - 0.2), Vector3(r.size.x + 0.4, 1.0, 0.3), madera)
	c.caja(Vector3(r.position.x - 0.2, 6.5, r.end.y - 0.1), Vector3(r.size.x + 0.4, 1.0, 0.3), madera)
	c.caja(Vector3(r.end.x - 5, 6.9, r.position.y + 1), Vector3(4.5, 3.0, r.size.y - 2), madera.lightened(0.1))
	for k in 6:
		c.caja(Vector3(r.position.x + 2 + k * 2.8, 4.2, r.position.y + 0.95), Vector3(0.7, 0.7, 0.1), Color(0.1, 0.08, 0.06))
		c.caja(Vector3(r.position.x + 2 + k * 2.8, 4.2, r.end.y - 1.05), Vector3(0.7, 0.7, 0.1), Color(0.1, 0.08, 0.06))
	_caja_l(c, o, n, -1.2, 1.2, 0, 0.3, 0, 2.5, madera.lightened(0.15))
	sitios["puerta_jefe"] = o + n * 2.5
	sitios["jefe_n"] = n


## Estadio viejo del Futbolero: gradas escalonadas alrededor del campo (que
## suben hacia fuera y tapan los túneles de vestuarios), líneas de medio
## campo y una portería al fondo.
func _estadio() -> void:
	var est: Dictionary = m.estadio
	var campo := Rect2(float(est.campo[0]), float(est.campo[1]), float(est.campo[2]) - float(est.campo[0]), float(est.campo[3]) - float(est.campo[1]))
	var fuera := Rect2(float(est.rect[0]), float(est.rect[1]), float(est.rect[2]) - float(est.rect[0]), float(est.rect[3]) - float(est.rect[1]))
	# Altura de la grada en cada celda: sube 0,55 m por metro desde el campo.
	var grada := func(i: int, j: int) -> Array:
		var x := i + 0.5
		var z := j + 0.5
		if campo.has_point(Vector2(x, z)) or not fuera.has_point(Vector2(x, z)):
			return []
		var dx := maxf(maxf(campo.position.x - x, x - campo.end.x), 0.0)
		var dz := maxf(maxf(campo.position.y - z, z - campo.end.y), 0.0)
		var d := int(maxf(dx, dz))
		var borde := minf(minf(x - fuera.position.x, fuera.end.x - x), minf(z - fuera.position.y, fuera.end.y - z))
		var alto := 0.6 + d * 0.55
		var col := (GRADA_A if d % 2 == 0 else GRADA_B)
		if borde < 1.0:
			alto += 2.5  # muro de atrás
			col = HORMIGON
		var t := _t(i, j)
		if t == ESPECIAL:
			return [0.0, alto, col]
		if pisable(t) and alto > 3.8:
			return [3.2, alto, col]  # techo de un túnel de vestuarios
		return []
	var visto := PackedByteArray()
	visto.resize(w * h)
	for j in range(int(fuera.position.y), int(fuera.end.y)):
		for i in range(int(fuera.position.x), int(fuera.end.x)):
			if i < 0 or j < 0 or i >= w or j >= h or visto[j * w + i] == 1:
				continue
			var k: Array = grada.call(i, j)
			if k.is_empty():
				continue
			var ww := 1
			while i + ww < int(fuera.end.x) and i + ww < w and visto[j * w + i + ww] == 0 and grada.call(i + ww, j) == k:
				ww += 1
			var hh := 1
			var sigue := true
			while sigue and j + hh < int(fuera.end.y) and j + hh < h:
				for q in ww:
					if visto[(j + hh) * w + i + q] == 1 or grada.call(i + q, j + hh) != k:
						sigue = false
				if sigue:
					hh += 1
			for dj in hh:
				for di in ww:
					visto[(j + dj) * w + i + di] = 1
			var p := Vector3(i, float(k[0]), j)
			_mc(p).caja(p, Vector3(ww, float(k[1]) - float(k[0]), hh), k[2])
	# Líneas del medio campo: banda, línea de medio campo (al norte) con su
	# semicírculo, área grande, área pequeña y punto de penalti al sur.
	var blanco := Color(0.95, 0.95, 0.92)
	var c := _mc(Vector3(campo.get_center().x, 0, campo.get_center().y))
	var y := 0.021
	var g := 0.14
	c.caja(Vector3(campo.position.x + 1, y, campo.position.y + 1), Vector3(campo.size.x - 2, 0.012, g), blanco)
	c.caja(Vector3(campo.position.x + 1, y, campo.end.y - 1 - g), Vector3(campo.size.x - 2, 0.012, g), blanco)
	c.caja(Vector3(campo.position.x + 1, y, campo.position.y + 1), Vector3(g, 0.012, campo.size.y - 2), blanco)
	c.caja(Vector3(campo.end.x - 1 - g, y, campo.position.y + 1), Vector3(g, 0.012, campo.size.y - 2), blanco)
	var mx := campo.get_center().x
	for k in 24:
		var a := PI * float(k) / 23.0
		var q := Vector3(mx + cos(a) * 9.15, y, campo.position.y + 1 + sin(a) * 9.15)
		c.caja(q - Vector3(0.12, 0, 0.12), Vector3(0.24, 0.012, 0.24), blanco)
	var fondo := campo.end.y - 1
	for r in [[20.15, 16.5], [9.15, 5.5]]:
		c.caja(Vector3(mx - r[0], y, fondo - r[1]), Vector3(r[0] * 2, 0.012, g), blanco)
		c.caja(Vector3(mx - r[0], y, fondo - r[1]), Vector3(g, 0.012, r[1]), blanco)
		c.caja(Vector3(mx + r[0] - g, y, fondo - r[1]), Vector3(g, 0.012, r[1]), blanco)
	c.caja(Vector3(mx - 0.2, y, fondo - 11.2), Vector3(0.4, 0.012, 0.4), blanco)
	# Portería con red
	for lado in [-1.0, 1.0]:
		c.caja(Vector3(mx + lado * 3.66 - 0.08, 0, fondo - 0.08), Vector3(0.16, 2.44, 0.16), blanco)
	c.caja(Vector3(mx - 3.74, 2.36, fondo - 0.08), Vector3(7.48, 0.16, 0.16), blanco)
	c.caja(Vector3(mx - 3.6, 0.0, fondo + 0.9), Vector3(7.2, 2.2, 0.05), Color(0.8, 0.8, 0.8, 1.0))
	c.caja(Vector3(mx - 3.6, 2.2, fondo), Vector3(7.2, 0.05, 0.95), Color(0.8, 0.8, 0.8, 1.0))
	_colision(Vector3(mx - 3.8, 0, fondo - 0.1), Vector3(7.6, 2.5, 1.1))
	sitios["campo"] = campo


## Pistas de barrio: dos porterías pequeñas en los extremos largos.
func _porterias_pista(r: Rect2) -> void:
	var c := _mc(Vector3(r.get_center().x, 0, r.get_center().y))
	var blanco := Color(0.95, 0.95, 0.92)
	var a_lo_largo_x := r.size.x >= r.size.y
	for lado in [0.0, 1.0]:
		if a_lo_largo_x:
			var x: float = r.position.x + 0.3 + lado * (r.size.x - 1.1)
			var z := r.get_center().y
			c.caja(Vector3(x, 0, z - 1.5), Vector3(0.5, 2.0, 0.12), blanco)
			c.caja(Vector3(x, 0, z + 1.38), Vector3(0.5, 2.0, 0.12), blanco)
			c.caja(Vector3(x, 1.9, z - 1.5), Vector3(0.5, 0.12, 3.0), blanco)
		else:
			var z2: float = r.position.y + 0.3 + lado * (r.size.y - 1.1)
			var x2 := r.get_center().x
			c.caja(Vector3(x2 - 1.5, 0, z2), Vector3(0.12, 2.0, 0.5), blanco)
			c.caja(Vector3(x2 + 1.38, 0, z2), Vector3(0.12, 2.0, 0.5), blanco)
			c.caja(Vector3(x2 - 1.5, 1.9, z2), Vector3(3.0, 0.12, 0.5), blanco)


# ---------------------------------------------------------------------
#  Hitos: lo alto que se ve desde todo el barrio
# ---------------------------------------------------------------------

func _hito(hi: Dictionary, desplazar: Vector2, silueta: bool) -> void:
	if hi.is_empty():
		return
	var p := v3(hi.pos) + Vector3(desplazar.x, 0, desplazar.y)
	var alto := float(hi.alto)
	var c := _mc(p) if not silueta else _mc(Vector3(-100, 0, -100))
	if not silueta and _malla_hito:
		c = _malla_hito
	var sombra := Color(0.32, 0.25, 0.3)
	match str(hi.tipo):
		"botella":
			var verde := Color(0.15, 0.55, 0.25) if not silueta else sombra
			c.caja(p + Vector3(-0.2, 9.6, -0.2), Vector3(0.4, alto - 18, 0.4), Edificios.HIERRO if not silueta else sombra)
			var b := p + Vector3(0, alto - 9, 0)
			c.caja(b + Vector3(-1.5, 0, -1.5), Vector3(3, 6, 3), verde)
			c.caja(b + Vector3(-1.1, 6, -1.1), Vector3(2.2, 1, 2.2), verde)
			c.caja(b + Vector3(-0.5, 7, -0.5), Vector3(1, 2.2, 1), verde)
			c.caja(b + Vector3(-1.55, 1.8, -1.55), Vector3(3.1, 2, 3.1), Color(1.0, 0.9, 0.6) * (1.6 if not silueta else 0.4))
		"estatua_campeon":
			# El campeón en dorado, con los puños en alto, sobre un pedestal.
			var oro := ORO_CAMPEON if not silueta else sombra
			var piedra := Color(0.75, 0.73, 0.68) if not silueta else sombra
			var e := alto / 40.0
			c.caja(p + Vector3(-4, 0, -4) * e, Vector3(8, 6, 8) * e, piedra)
			c.caja(p + Vector3(-3.4, 6 * e, -3.4 * e), Vector3(6.8, 1, 6.8) * e, piedra.darkened(0.1))
			var b := p + Vector3(0, 7 * e, 0)
			for s in [-1.0, 1.0]:
				c.caja(b + Vector3(s * 1.6 - 0.9, 0, -0.9) * e, Vector3(1.8, 11, 1.8) * e, oro)  # piernas
			c.caja(b + Vector3(-3.2, 11, -1.6) * e, Vector3(6.4, 10, 3.2) * e, oro)  # torso
			c.caja(b + Vector3(-1.4, 21, -1.4) * e, Vector3(2.8, 3.4, 2.8) * e, oro.lightened(0.05))  # cabeza
			for s in [-1.0, 1.0]:
				c.caja(b + Vector3(s * 3.9 - 0.8, 17, -0.8) * e, Vector3(1.6, 9, 1.6) * e, oro)  # brazos arriba
				c.caja(b + Vector3(s * 3.9 - 1.3, 26, -1.3) * e, Vector3(2.6, 2.6, 2.6) * e, oro.darkened(0.15))  # guantes
		"grua":
			var am := Color(0.95, 0.72, 0.12) if not silueta else sombra
			for dx in [-1.0, 1.0]:
				for dz in [-1.0, 1.0]:
					c.caja(p + Vector3(dx - 0.15, 0, dz - 0.15), Vector3(0.3, alto, 0.3), am)
			for y in range(2, int(alto), 3):
				c.caja(p + Vector3(-1.1, y, -1.1), Vector3(2.2, 0.18, 2.2), am)
			c.caja(p + Vector3(-1.4, alto, -1.4), Vector3(2.8, 2.4, 2.8), am.darkened(0.1))
			# Pluma hacia el sur (sobre la obra) y contrapluma con su contrapeso
			c.caja(p + Vector3(-0.6, alto + 1.0, 1.4), Vector3(1.2, 1.0, 26.0), am)
			c.caja(p + Vector3(-0.6, alto + 1.0, -10.0), Vector3(1.2, 1.0, 8.6), am)
			c.caja(p + Vector3(-1.2, alto - 0.6, -9.5), Vector3(2.4, 2.0, 2.4), Color(0.4, 0.4, 0.42) if not silueta else sombra)
			c.caja(p + Vector3(-0.15, alto + 2.4, -0.15), Vector3(0.3, 4.0, 0.3), am)
			if not silueta:
				sitios["punta_grua"] = p + Vector3(0, alto + 1.0, 14.0)
		"barco":
			var mad := Color(0.35, 0.22, 0.12) if not silueta else sombra
			c.caja(p + Vector3(-0.3, 6.5, -0.3), Vector3(0.6, alto - 6.5, 0.6), mad)
			c.caja(p + Vector3(-5.0, alto - 4, -0.1), Vector3(10.0, 0.3, 0.3), mad)
			c.caja(p + Vector3(-4.5, alto * 0.55, -0.05), Vector3(9.0, alto * 0.35, 0.1), Color(0.92, 0.88, 0.78) if not silueta else sombra)
			c.caja(p + Vector3(0.3, alto - 1.5, -0.05), Vector3(2.2, 1.4, 0.1), Color(0.08, 0.08, 0.08) if not silueta else sombra)
			if not silueta:
				c.caja(p + Vector3(0.9, alto - 1.1, -0.1), Vector3(0.6, 0.6, 0.12), Color(0.95, 0.95, 0.9))
			c.caja(p + Vector3(6.0, 6.5, -0.2), Vector3(0.4, alto * 0.6, 0.4), mad)
		"reloj":
			# Torre del reloj de la plaza (Jubilados): ladrillo, esferas en las
			# cuatro caras (siempre con retraso: marcan las doce menos diez) y
			# un tejadillo con veleta.
			var ladrillo := Color(0.72, 0.42, 0.32) if not silueta else sombra
			c.caja(p + Vector3(-2.0, 0, -2.0), Vector3(4.0, alto - 5.0, 4.0), ladrillo)
			c.caja(p + Vector3(-2.3, alto - 5.0, -2.3), Vector3(4.6, 0.4, 4.6), ladrillo.lightened(0.15) if not silueta else sombra)
			c.caja(p + Vector3(-1.8, alto - 4.6, -1.8), Vector3(3.6, 3.6, 3.6), ladrillo)
			c.caja(p + Vector3(-2.2, alto - 1.0, -2.2), Vector3(4.4, 0.4, 4.4), Color(0.3, 0.32, 0.36) if not silueta else sombra)
			c.caja(p + Vector3(-1.4, alto - 0.6, -1.4), Vector3(2.8, 1.0, 2.8), Color(0.3, 0.32, 0.36) if not silueta else sombra)
			c.caja(p + Vector3(-0.08, alto + 0.4, -0.08), Vector3(0.16, 2.0, 0.16), Edificios.HIERRO if not silueta else sombra)
			if not silueta:
				for n4: Vector3 in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)]:
					var cara := p + n4 * 1.82 + Vector3(0, alto - 2.8, 0)
					var l := Vector3(n4.z, 0, -n4.x).abs()
					var sal := n4 * 0.1 if n4.x + n4.z < 0.0 else Vector3.ZERO
					c.caja(cara + sal - l * 1.3 - Vector3(0, 1.3, 0), l * 2.6 + Vector3(0, 2.6, 0) + n4.abs() * 0.1, Color(0.97, 0.95, 0.88) * 1.3)
					# Agujas: la larga hacia las diez, la corta hacia las doce.
					var ag := cara + sal + n4 * (0.1 if n4.x + n4.z > 0.0 else -0.06)
					c.caja(ag - l * 0.05, l * 0.1 + Vector3(0, 1.0, 0) + n4.abs() * 0.06, Color(0.1, 0.1, 0.1))
					c.caja(ag - l * 0.9 + Vector3(0, 0.3, 0), l * 0.9 + Vector3(0, 0.1, 0) + n4.abs() * 0.06, Color(0.1, 0.1, 0.1))
		"bandera":
			# Mástil de la plaza de toros con una bandera inventada (azul
			# marino y blanca, con borde dorado) y un remate dorado.
			var mastil := Color(0.85, 0.85, 0.82) if not silueta else sombra
			c.caja(p + Vector3(-0.6, 0, -0.6), Vector3(1.2, 1.0, 1.2), Color(0.95, 0.93, 0.88) if not silueta else sombra)
			c.caja(p + Vector3(-0.15, 1.0, -0.15), Vector3(0.3, alto - 1.0, 0.3), mastil)
			c.caja(p + Vector3(-0.3, alto, -0.3), Vector3(0.6, 0.6, 0.6), Color(0.95, 0.75, 0.2) if not silueta else sombra)
			var tela := p + Vector3(0.15, alto - 4.2, -0.05)
			c.caja(tela, Vector3(6.0, 3.6, 0.1), Color(0.12, 0.18, 0.42) if not silueta else sombra)
			if not silueta:
				c.caja(tela + Vector3(0, 1.2, -0.02), Vector3(6.0, 1.2, 0.14), Color(0.96, 0.95, 0.92))
				c.caja(tela + Vector3(5.8, 0, -0.03), Vector3(0.2, 3.6, 0.16), Color(0.95, 0.75, 0.2))
		"casa_encantada":
			# La Casa Encantada (Fantasma): plantas de arriba torcidas, tejado
			# picudo de pizarra y una torre con veleta. La planta baja (el
			# salón donde se pelea) la levanta _casa_encantada().
			var e: Dictionary = m.get("edificios", {}).get("casa_encantada", {})
			var pared := Color(0.42, 0.36, 0.46) if not silueta else sombra
			var pizarra := Color(0.2, 0.2, 0.26) if not silueta else sombra
			var r := Rect2(p.x - 23, p.z - 10, 46, 24) if e.is_empty() else _rect(e)
			if desplazar != Vector2.ZERO:
				r.position += desplazar
			if silueta:
				c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 8.0, r.size.y), sombra)
			var y := 8.0
			for planta in 2:
				var enc := 1.5 + planta * 2.0
				var tor := (0.6 if planta == 0 else -0.8)
				c.caja(Vector3(r.position.x + enc + tor, y, r.position.y + enc), Vector3(r.size.x - enc * 2, 4.2, r.size.y - enc * 2), pared.darkened(planta * 0.06), false, 0.12)
				if not silueta:
					# Ventanas: unas encendidas (amarillo pálido) y otras oscuras.
					var x := r.position.x + enc + 2.5
					while x < r.end.x - enc - 2.0:
						var luz := hash(Vector2i(int(x), planta)) % 3 == 0
						c.caja(Vector3(x + tor, y + 1.2, r.position.y + enc - 0.08), Vector3(1.2, 1.8, 0.1), Color(1.0, 0.92, 0.6) * 1.6 if luz else Color(0.12, 0.1, 0.14))
						x += 4.0
				y += 4.2
			# Tejado picudo a dos aguas (escalonado) con buhardillas
			var enc_t := 5.5
			for k in 6:
				c.caja(Vector3(r.position.x + enc_t - 0.6, y + k * 0.9, r.position.y + enc_t + k * 1.2), Vector3(r.size.x - enc_t * 2 + 1.2, 0.9, maxf(r.size.y - enc_t * 2 - k * 2.4, 0.6)), pizarra, false)
			# La torre, en la esquina del hito
			c.caja(p + Vector3(-2.5, 8.0, -2.5), Vector3(5.0, alto - 14.0, 5.0), pared.darkened(0.08), true, 0.12)
			for k in 5:
				var a := 2.9 - k * 0.6
				c.caja(p + Vector3(-a, alto - 6.0 + k * 1.2, -a), Vector3(a * 2, 1.2, a * 2), pizarra)
			c.caja(p + Vector3(-0.08, alto, -0.08), Vector3(0.16, 2.4, 0.16), Edificios.HIERRO if not silueta else sombra)
			c.caja(p + Vector3(-0.9, alto + 1.6, -0.05), Vector3(1.8, 0.5, 0.1), Edificios.HIERRO if not silueta else sombra)
			if not silueta:
				c.caja(p + Vector3(-0.7, alto - 9.0, -2.6), Vector3(1.4, 2.0, 0.1), Color(1.0, 0.92, 0.6) * 1.8)
		"antena":
			# Torre de la antena (Superhéroes): celosía de acero que se
			# estrecha hacia arriba, plataformas, antenas parabólicas y luces
			# rojas de aviso arriba del todo.
			var acero := Color(0.62, 0.64, 0.7) if not silueta else sombra
			var tramos := 6
			for k in tramos:
				var y0 := alto * float(k) / tramos
				var y1 := alto * float(k + 1) / tramos
				var a0 := lerpf(2.2, 0.6, float(k) / tramos)
				for dx in [-1.0, 1.0]:
					for dz in [-1.0, 1.0]:
						c.caja(p + Vector3(dx * a0 - 0.15, y0, dz * a0 - 0.15), Vector3(0.3, y1 - y0 + 0.1, 0.3), acero)
				c.caja(p + Vector3(-a0, y1 - 0.15, -a0), Vector3(a0 * 2.0, 0.2, 0.2), acero.darkened(0.1))
				c.caja(p + Vector3(-a0, y1 - 0.15, a0 - 0.2), Vector3(a0 * 2.0, 0.2, 0.2), acero.darkened(0.1))
				c.caja(p + Vector3(-a0, y1 - 0.15, -a0), Vector3(0.2, 0.2, a0 * 2.0), acero.darkened(0.1))
				c.caja(p + Vector3(a0 - 0.2, y1 - 0.15, -a0), Vector3(0.2, 0.2, a0 * 2.0), acero.darkened(0.1))
			c.caja(p + Vector3(-1.4, alto * 0.62, -1.4), Vector3(2.8, 0.25, 2.8), acero.darkened(0.2))
			c.caja(p + Vector3(-0.12, alto, -0.12), Vector3(0.24, 6.0, 0.24), acero)
			if not silueta:
				for q: Vector3 in [Vector3(1.2, alto * 0.7, 0), Vector3(-1.1, alto * 0.48, 0.4)]:
					c.caja(p + q + Vector3(0, 0, -0.7), Vector3(0.2, 1.4, 1.4), Color(0.92, 0.92, 0.9))
				for y in [alto * 0.5, alto, alto + 6.0]:
					c.caja(p + Vector3(-0.3, y, -0.3), Vector3(0.6, 0.45, 0.6), Color(1.0, 0.12, 0.08) * 2.2)
		"focos":
			# Cuatro torres de focos en las esquinas del estadio, mirando al campo.
			var est: Variant = m.get("estadio") if not silueta else null
			if est == null:
				# Silueta de otro barrio: una sola torre de focos.
				c.caja(p + Vector3(-0.35, 0, -0.35), Vector3(0.7, alto, 0.7), sombra)
				c.caja(p + Vector3(-1.6, alto - 0.4, -1.6), Vector3(3.2, 2.4, 3.2), sombra)
				return
			var r: Array = est.rect
			var esquinas := [Vector2(r[0] + 2, r[1] + 2), Vector2(r[2] - 2, r[1] + 2), Vector2(r[0] + 2, r[3] - 2), Vector2(r[2] - 2, r[3] - 2)]
			var centro := Vector2((float(r[0]) + float(r[2])) * 0.5, (float(r[1]) + float(r[3])) * 0.5)
			var gris := Color(0.55, 0.56, 0.6) if not silueta else sombra
			for e: Vector2 in esquinas:
				var q := Vector3(e.x + desplazar.x, 0, e.y + desplazar.y)
				c.caja(q + Vector3(-0.35, 0, -0.35), Vector3(0.7, alto, 0.7), gris)
				var hacia := (centro - e).normalized()
				var panel := q + Vector3(hacia.x, 0, hacia.y) * 0.8 + Vector3(0, alto, 0)
				c.caja(panel + Vector3(-1.6, -0.4, -1.6), Vector3(3.2, 2.4, 3.2), gris.darkened(0.2))
				if not silueta:
					c.caja(panel + Vector3(-1.5, -0.3, -1.5) + Vector3(hacia.x, 0, hacia.y) * 0.2, Vector3(3.0, 2.2, 3.0), Color(1.0, 0.97, 0.8) * 1.8)


# ---------------------------------------------------------------------
#  Arcos, andamios, vallas, zanjas y obstáculos
# ---------------------------------------------------------------------

func _direccion_calle(nombre: String, p: Vector2) -> Vector2:
	for c in m.get("calles", []):
		if c.id != nombre:
			continue
		var pts := linea_calle(c)
		var mejor := Vector2(1, 0)
		var dmin := 1e9
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1e-6), 0.0, 1.0)
			var d := p.distance_to(a + (b - a) * t)
			if d < dmin:
				dmin = d
				mejor = (b - a).normalized()
		return mejor
	return Vector2(1, 0)


func _ancho_calle(nombre: String) -> float:
	for c in m.get("calles", []):
		if c.id == nombre:
			return float(c.ancho)
	return 6.0


## Viga recta entre dos puntos hecha de cubos (las calles no siempre son rectas).
func _viga(c: MallaCajas, a: Vector3, b: Vector3, grosor: float, alto: float, col: Color) -> void:
	var n := maxi(1, int(a.distance_to(b) / maxf(grosor * 0.7, 0.05)))
	n = mini(n, 120)
	for k in n + 1:
		var q := a.lerp(b, float(k) / n)
		c.caja(q - Vector3(grosor * 0.5, 0, grosor * 0.5), Vector3(grosor, alto, grosor), col)


func _arcos() -> void:
	for a in m.get("arcos", []):
		var p2 := Vector2(float(a.pos[0]), float(a.pos[1]))
		var d := _direccion_calle(str(a.calle), p2)
		var perp := Vector3(-d.y, 0, d.x)
		var p := Vector3(p2.x, 0, p2.y)
		var mitad := _ancho_calle(str(a.calle)) * 0.5 + 0.6
		var c := _mc(p)
		match str(a.tipo):
			"arco":
				var piedra := Color(0.78, 0.7, 0.58)
				for lado in [-1.0, 1.0]:
					var pie: Vector3 = p + perp * mitad * lado
					c.caja(pie - Vector3(0.6, 0, 0.6), Vector3(1.2, 4.2, 1.2), piedra, true, 0.15)
				_viga(c, p - perp * (mitad + 0.6) + Vector3(0, 3.6, 0), p + perp * (mitad + 0.6) + Vector3(0, 3.6, 0), 1.4, 0.9, piedra)
				_viga(c, p - perp * (mitad + 0.6) + Vector3(0, 4.5, 0), p + perp * (mitad + 0.6) + Vector3(0, 4.5, 0), 1.6, 5.0, Color(0.88, 0.72, 0.5))
			"soportal":
				# Soportales (Jubilados): columnas a cada lado de la calle y un
				# tejadillo corrido sobre las aceras.
				var piedra := Color(0.86, 0.8, 0.68)
				var dd := Vector3(d.x, 0, d.y)
				for lado in [-1.0, 1.0]:
					for f in [-4.0, 0.0, 4.0]:
						var pie: Vector3 = p + perp * (mitad - 1.6) * lado + dd * f
						c.caja(pie - Vector3(0.3, 0, 0.3), Vector3(0.6, 3.4, 0.6), piedra, true, 0.1)
					_viga(c, p + perp * (mitad - 1.6) * lado - dd * 5.0 + Vector3(0, 3.4, 0), p + perp * (mitad - 1.6) * lado + dd * 5.0 + Vector3(0, 3.4, 0), 0.8, 0.5, piedra.darkened(0.1))
					_viga(c, p + perp * (mitad - 0.6) * lado - dd * 5.0 + Vector3(0, 3.9, 0), p + perp * (mitad - 0.6) * lado + dd * 5.0 + Vector3(0, 3.9, 0), 2.4, 0.25, Color(0.72, 0.38, 0.28))
			"andamio":
				var tubo := Color(0.7, 0.7, 0.72)
				var tabla := Color(0.6, 0.45, 0.25)
				var dd := Vector3(d.x, 0, d.y)
				for lado in [-1.0, 1.0]:
					for f in [-1.0, 1.0]:
						var pie: Vector3 = p + perp * (mitad - 0.3) * lado + dd * f
						c.caja(pie - Vector3(0.06, 0, 0.06), Vector3(0.12, 7.5, 0.12), tubo)
				for y in [3.6, 7.2]:
					_viga(c, p - perp * mitad + Vector3(0, y, 0), p + perp * mitad + Vector3(0, y, 0), 2.2, 0.12, tabla)
				_viga(c, p - perp * mitad + Vector3(0, 4.2, 0) + dd * 1.05, p + perp * mitad + Vector3(0, 4.2, 0) + dd * 1.05, 0.08, 2.2, Color(0.15, 0.45, 0.3))


func _obstaculos() -> void:
	# Vallas de obra: paneles a lo largo del anillo
	for v in m.get("vallas", []):
		var cen := Vector2(float(v.centro[0]), float(v.centro[1]))
		_valla_celdas(v, func(i: int, j: int) -> void:
			var q := Vector2(i + 0.5, j + 0.5) - cen
			var tang := Vector2(-q.y, q.x).normalized()
			var p := Vector3(i, 0, j)
			var c := _mc(p)
			var col := Color(0.92, 0.92, 0.9) if (i + j) % 4 < 2 else Color(0.2, 0.4, 0.75)
			if absf(tang.x) > absf(tang.y):
				c.caja(p + Vector3(0, 0, 0.45), Vector3(1.0, 2.1, 0.1), col)
			else:
				c.caja(p + Vector3(0.45, 0, 0), Vector3(0.1, 2.1, 1.0), col)
			if (i + j) % 3 == 0:
				c.caja(p + Vector3(0.35, 0, 0.35), Vector3(0.3, 0.25, 0.3), Color(0.25, 0.25, 0.25)))
	# Zanjas: hoyo con vallas rojas y blancas alrededor
	for z in m.get("zanjas", []):
		var r := _rect(z)
		var c := _mc(Vector3(r.position.x, 0, r.position.y))
		var x := r.position.x
		while x < r.end.x:
			for zz in [r.position.y - 0.15, r.end.y - 0.05]:
				c.caja(Vector3(x, 0.0, zz), Vector3(1.0, 1.0, 0.2), Color(0.9, 0.15, 0.12) if int(x) % 2 == 0 else Color(0.95, 0.95, 0.92))
			x += 1.0
		var zc := r.position.y
		while zc < r.end.y:
			for xx in [r.position.x - 0.15, r.end.x - 0.05]:
				c.caja(Vector3(xx, 0.0, zc), Vector3(0.2, 1.0, 1.0), Color(0.9, 0.15, 0.12) if int(zc) % 2 == 0 else Color(0.95, 0.95, 0.92))
			zc += 1.0
		c.caja(Vector3(r.position.x + 0.5, -0.02, r.position.y + 0.5), Vector3(maxf(r.size.x - 1.0, 0.2), 0.6, 1.0), COL.tierra.darkened(0.2))
	# Rocas, casetas y chiringuitos
	var k := 0
	for o in m.get("obstaculos", []):
		k += 1
		match str(o.get("tipo", "roca")):
			"roca":
				_forma(o, func(i: int, j: int) -> void:
					var hgt := 1.2 + float(hash(Vector2i(i, j)) % 30) / 10.0
					var p := Vector3(i, 0, j)
					_mc(p).caja(p, Vector3(1, hgt, 1), Color(0.45, 0.43, 0.42).darkened(float(hash(Vector2i(j, i)) % 20) / 100.0), true, 0.25))
			"caseta":
				_caseta(o, k)
			"chiringuito":
				_chiringuito(o, k)


func _caseta(o: Dictionary, k: int) -> void:
	var r := _rect(o)
	var c := _mc(Vector3(r.get_center().x, 0, r.get_center().y))
	var cols := [Color(0.2, 0.45, 0.8), Color(0.85, 0.2, 0.18), Color(0.15, 0.6, 0.45), Color(0.95, 0.65, 0.15)]
	var col: Color = cols[k % cols.size()]
	var x := r.position.x
	var n := 0
	while x < r.end.x - 0.01:
		var ancho := minf(2.0, r.end.x - x)
		c.caja(Vector3(x + 0.05, 0, r.position.y), Vector3(ancho - 0.1, 2.4, r.size.y), col if n % 2 == 0 else Color(0.96, 0.95, 0.92), true, 0.1)
		c.caja(Vector3(x, 2.4, r.position.y - 0.2), Vector3(ancho, 0.35, r.size.y + 0.4), col.darkened(0.2))
		x += ancho
		n += 1


func _chiringuito(o: Dictionary, k: int) -> void:
	var r := _rect(o)
	var c := _mc(Vector3(r.get_center().x, 0, r.get_center().y))
	var madera := Color(0.55, 0.38, 0.22)
	c.caja(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, 1.1, r.size.y), madera, true, 0.2)
	c.caja(Vector3(r.position.x - 0.1, 1.1, r.position.y - 0.1), Vector3(r.size.x + 0.2, 0.08, r.size.y + 0.2), madera.lightened(0.2))
	for dx in [0.1, r.size.x - 0.3]:
		for dz in [0.1, r.size.y - 0.3]:
			c.caja(Vector3(r.position.x + dx, 0, r.position.y + dz), Vector3(0.2, 2.8, 0.2), madera.darkened(0.2))
	c.caja(Vector3(r.position.x - 0.8, 2.8, r.position.y - 0.8), Vector3(r.size.x + 1.6, 0.5, r.size.y + 1.6), Color(0.82, 0.7, 0.42))
	c.caja(Vector3(r.position.x - 0.3, 3.3, r.position.y - 0.3), Vector3(r.size.x + 0.6, 0.4, r.size.y + 0.6), Color(0.78, 0.65, 0.38))
	var botellas := [Color(0.95, 0.75, 0.2), Color(0.3, 0.6, 0.3), Color(0.9, 0.3, 0.3)]
	for b in int(r.size.x / 1.4):
		c.caja(Vector3(r.position.x + 0.3 + b * 1.4, 1.25, r.position.y + 0.2), Vector3(0.14, 0.4, 0.14), botellas[(b + k) % 3])


# ---------------------------------------------------------------------
#  Puesto de comida, salidas y mobiliario
# ---------------------------------------------------------------------

func _puesto() -> void:
	if not m.has("puesto"):
		return
	var p := v3(m.puesto)
	var c := _mc(p)
	var madera := Color(0.55, 0.36, 0.2)
	c.caja(p + Vector3(-1.4, 0, -0.5), Vector3(2.8, 1.05, 1.0), madera, true, 0.2)
	c.caja(p + Vector3(-1.5, 1.05, -0.6), Vector3(3.0, 0.08, 1.2), madera.lightened(0.2))
	for x in [-1.4, 1.3]:
		c.caja(p + Vector3(x, 0, 0.4), Vector3(0.1, 2.6, 0.1), madera.darkened(0.2))
		c.caja(p + Vector3(x, 0, -0.5), Vector3(0.1, 2.6, 0.1), madera.darkened(0.2))
	var toldo := Color(0.85, 0.18, 0.15) if estilo != "playa" else Color(0.15, 0.5, 0.85)
	for k in 6:
		c.caja(p + Vector3(-1.6 + k * 0.55, 2.55, -0.8), Vector3(0.55, 0.14, 1.6), toldo if k % 2 == 0 else Color(0.95, 0.93, 0.88))
	for k in 4:
		c.caja(p + Vector3(-1.1 + k * 0.6, 1.13, -0.3), Vector3(0.45, 0.12, 0.35), Color(0.95, 0.7, 0.3) if k % 2 == 0 else Color(0.85, 0.3, 0.2))
	c.caja(p + Vector3(-1.4, 1.6, 0.45), Vector3(2.8, 0.7, 0.08), Color(0.12, 0.1, 0.1))
	_cartel(tr(cfg.get_value("carteles", "puesto", "CARTEL_PUESTO")), p + Vector3(0, 1.95, 0.52), Vector3(0, 0, 1), Color(1.0, 0.9, 0.5), 70)
	_colision(p + Vector3(-1.5, 0, -0.6), Vector3(3.0, 2.0, 1.2))
	sitios["puesto"] = p
	sitios["vendedor"] = p + Vector3(0, 0, -1.2)


## Calles que llevan a otros barrios. Las cerradas tienen una barrera
## (poner_barrera) que se quita al cumplirse la condición.
func _salidas() -> void:
	var lista: Array = []
	for s in m.get("salidas", []):
		var pts := _puntos(s.puntos)
		var fin := pts[pts.size() - 1]
		var antes := pts[pts.size() - 2]
		var d := (fin - antes).normalized()
		# La barrera va casi en el borde: más atrás puede caer en un cruce y
		# dejar hueco para rodearla.
		var barrera := fin - d * 2.0
		var dir := Vector3(d.x, 0, d.y)
		var info := {"a": str(s.a), "abre": str(s.abre), "fin": Vector3(fin.x, 0, fin.y), "dir": dir, "ancho": float(s.ancho),
			"barrera": Vector3(barrera.x, 0, barrera.y), "entrada": Vector3(pts[0].x, 0, pts[0].y)}
		# Cartel con el nombre del barrio al que lleva
		var perp := Vector3(-d.y, 0, d.x)
		var poste: Vector3 = Vector3(barrera.x, 0, barrera.y) + perp * (float(s.ancho) * 0.5 + 0.2) - dir * 1.5
		_mc(poste).caja(poste + Vector3(-0.08, 0, -0.08), Vector3(0.16, 3.2, 0.16), Edificios.HIERRO)
		_mc(poste).caja(poste + Vector3(-0.6, 2.4, -0.6), Vector3(1.2, 0.6, 1.2), Color(0.15, 0.35, 0.65))
		_cartel(tr("BARRIO_" + str(s.a).to_upper()), poste + Vector3(0, 2.7, 0) - dir * 0.62, -dir, Color(1, 1, 1), 60)
		lista.append(info)
	sitios["salidas"] = lista


## Barrera de una salida cerrada (un nodo aparte para poder quitarla).
func poner_barrera(info: Dictionary, en: Node3D) -> Node3D:
	var n := StaticBody3D.new()
	en.add_child(n)
	var c := MallaCajas.new()
	var d: Vector3 = info.dir
	var perp := Vector3(-d.z, 0, d.x)
	var p: Vector3 = info.barrera
	# De pared a pared: hasta donde haya suelo pisable a cada lado, para que
	# no quede ningún hueco por el que colarse.
	var izq := _hasta_pared(p, -perp, float(info.ancho) * 0.5 + 0.5)
	var der := _hasta_pared(p, perp, float(info.ancho) * 0.5 + 0.5)
	var a := p - perp * izq
	var z := p + perp * der
	_viga(c, a, z, 0.5, 1.1, Color(0.9, 0.15, 0.12))
	_viga(c, a + Vector3(0, 1.1, 0), z + Vector3(0, 1.1, 0), 0.5, 0.4, Color(0.95, 0.95, 0.92))
	_viga(c, a + Vector3(0, 1.5, 0), z + Vector3(0, 1.5, 0), 0.08, 1.3, Color(0.85, 0.85, 0.85))
	c.instancia(n)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(izq + der, 4.0, 1.0)
	f.shape = b
	f.position = (a + z) * 0.5 + Vector3(0, 2.0, 0)
	f.rotation.y = atan2(d.x, d.z)
	n.add_child(f)
	var l := Label3D.new()
	l.text = tr("SALIDA_CERRADA")
	l.font = Estilo.fuente_titulo()
	l.font_size = 70
	l.pixel_size = 0.006
	l.modulate = Color(1, 0.9, 0.3)
	l.outline_size = 16
	l.position = p + Vector3(0, 2.3, 0) - d * 0.3
	l.rotation.y = atan2(-d.x, -d.z)
	l.double_sided = true
	n.add_child(l)
	return n


## Metros desde "p" en "dir" hasta dejar de pisar suelo (+ un poco para
## meterse en la pared). Como mínimo "minimo".
func _hasta_pared(p: Vector3, dir: Vector3, minimo: float) -> float:
	var t := 0.0
	while t < 40.0 and ConstructorBarrio.libre(plano, p + dir * (t + 0.5)):
		t += 0.5
	return maxf(t + 1.0, minimo)


func _cerca_de_sitios(p: Vector3, r: float) -> bool:
	var lista: Array = []
	for pe in m.get("peleas", []):
		lista.append(v3(pe.pos))
	for k in ["jefe", "puesto", "inicio", "maestro"]:
		if m.has(k):
			lista.append(v3(m[k]))
	for q: Vector3 in lista:
		if Vector2(p.x - q.x, p.z - q.z).length() < r:
			return true
	return false


func _arbol(c: MallaCajas, p: Vector3, k: int) -> void:
	if estilo == "playa":
		_palmera(c, p)
	elif estilo == "cayetano":
		# Ciprés recortado
		c.caja(p + Vector3(-0.12, 0, -0.12), Vector3(0.24, 0.8, 0.24), Color(0.35, 0.25, 0.15))
		var alto := 4.5 + float(k % 3) * 0.8
		c.caja(p + Vector3(-0.55, 0.6, -0.55), Vector3(1.1, alto * 0.6, 1.1), SETO.darkened(0.1))
		c.caja(p + Vector3(-0.4, 0.6 + alto * 0.6, -0.4), Vector3(0.8, alto * 0.3, 0.8), SETO.darkened(0.05))
		c.caja(p + Vector3(-0.2, 0.6 + alto * 0.9, -0.2), Vector3(0.4, 0.6, 0.4), SETO)
	else:
		Edificios.arbol(c, p, k)


func _mobiliario() -> void:
	var k := 0
	var basura: Array = []
	var vecinos: Array = []
	for cl in m.get("calles", []):
		var pts := linea_calle(cl)
		var a := float(cl.ancho) * 0.5
		var acum := 0.0
		var siguiente := 6.0
		for s in pts.size() - 1:
			var seg := pts[s + 1] - pts[s]
			var largo := seg.length()
			var d := seg / maxf(largo, 0.01)
			var perp := Vector2(-d.y, d.x)
			while siguiente <= acum + largo:
				var q := pts[s] + d * (siguiente - acum)
				var lado := 1.0 if k % 2 == 0 else -1.0
				var borde := q + perp * (a - 0.6) * lado
				var p := Vector3(borde.x, 0, borde.y)
				if pisable(_t(int(p.x), int(p.z))) and not _cerca_de_sitios(p, 9.0):
					var c := _mc(p)
					if estilo == "fantasma" and k % 2 == 0:
						_farola_fantasma(c, p)
					elif cl.tipo in ["ancha", "media"] and k % 2 == 0:
						if estilo == "playa" and k % 4 == 0:
							_palmera(c, p)
						else:
							Edificios.farola(c, p)
					elif k % 3 == 1:
						basura.append(p + Vector3(0, 0.14, 0))
					if cl.tipo == "ancha" and k % 5 == 3:
						_arbol(c, p, k)
					if k % 7 == 2 and vecinos.size() < 10:
						var dentro := q + perp * (a - 1.4) * lado
						vecinos.append(Vector3(dentro.x, 0, dentro.y))
				k += 1
				siguiente += 7.0
			acum += largo
	# Al fondo de los callejones de comida y dinero está lo escondido.
	var escondidos: Array = []
	for cj in m.get("callejones", []):
		var pts := _puntos(cj.puntos)
		var fin := pts[pts.size() - 1]
		var antes := pts[pts.size() - 2]
		var d := (fin - antes).normalized()
		if cj.premio in ["comida", "dinero"]:
			var e := fin - d * 0.9
			escondidos.append(Vector3(e.x, 0, e.y))
			if estilo != "playa":
				var cont := fin - d * 2.6 + Vector2(-d.y, d.x) * 0.3
				Edificios.contenedor(_mc(Vector3(cont.x, 0, cont.y)), Vector3(cont.x - 0.8, 0.0, cont.y - 0.5))
	# Árboles en las plazas grandes que no son de pelea
	for pl in m.get("plazas", []):
		if not pl.has("centro") or float(pl.radio) < 7.5:
			continue
		var c := v3(pl.centro)
		if _cerca_de_sitios(c, 3.0) or str(pl.get("suelo", "")) != "":
			continue
		for a in 4:
			var ang := a * PI * 0.5 + 0.6
			var p := c + Vector3(sin(ang), 0, cos(ang)) * (float(pl.radio) - 1.6)
			if pisable(_t(int(p.x), int(p.z))):
				_arbol(_mc(p), p, a + k)
	if not _bombillas.is_empty():
		var pf := ParpadeoFarolas.new()
		pf.name = "Farolas"
		padre.add_child(pf)
		pf.montar(_bombillas)
	sitios["basura"] = basura
	sitios["vecinos"] = vecinos
	sitios["escondidos"] = escondidos


func _palmera(c: MallaCajas, p: Vector3) -> void:
	var tronco := Color(0.55, 0.42, 0.28)
	for k in 6:
		c.caja(p + Vector3(-0.16 + k * 0.05, k * 0.9, -0.16), Vector3(0.32, 0.92, 0.32), tronco.darkened(0.05 * (k % 2)))
	var top := p + Vector3(0.3, 5.4, 0)
	var verde := Color(0.25, 0.55, 0.25)
	c.caja(top + Vector3(-2.0, 0, -0.35), Vector3(4.0, 0.2, 0.7), verde)
	c.caja(top + Vector3(-0.35, 0, -2.0), Vector3(0.7, 0.2, 4.0), verde)
	c.caja(top + Vector3(-1.3, -0.3, -1.3), Vector3(0.6, 0.2, 0.6), verde.darkened(0.1))
	c.caja(top + Vector3(0.7, -0.3, 0.7), Vector3(0.6, 0.2, 0.6), verde.darkened(0.1))


## Jubilados: cuerdas de tender con ropa de colores cruzando los patios.
## Cayetano: cada manzana es un chalé tras un seto alto. Por las caras que
## dan a la calle hay seto (los pasillos); dentro, la casa blanca de una o
## dos plantas con tejado de teja, que asoma por encima del seto.
## Barrio final: mansión abandonada. Muro bajo con verja de hierro, jardín
## seco y descuidado, la casa con ventanas tapiadas con tablones y hiedra, y
## a veces una estatua dorada del campeón en el jardín.
func _mansion_abandonada(c: MallaCajas, x0: float, z0: float, x1: float, z1: float, caras: Array, semilla: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla * 613 + hash(id)
	var piedra := Color(0.62, 0.6, 0.56)
	var hierro := Color(0.14, 0.13, 0.15)
	var seco := Color(0.55, 0.52, 0.3)
	if x1 - x0 < 7.0 or z1 - z0 < 7.0:
		# Manzana pequeña: muro con verja, macizo, y matorral detrás.
		c.caja(Vector3(x0, 0, z0), Vector3(x1 - x0, 0.9, z1 - z0), piedra, true, 0.08)
		c.caja(Vector3(x0 + 0.3, 0.9, z0 + 0.3), Vector3(x1 - x0 - 0.6, 1.6, z1 - z0 - 0.6), Color(0.32, 0.36, 0.2), true, 0.15)
		return
	var g := 0.5
	# Muro bajo + barrotes en los cuatro lados (colisión: hasta 2,6 m)
	for lado in 4:
		var desde: Vector3
		var tam: Vector3
		match lado:
			0:
				desde = Vector3(x0, 0, z0)
				tam = Vector3(x1 - x0, 0.9, g)
			1:
				desde = Vector3(x0, 0, z1 - g)
				tam = Vector3(x1 - x0, 0.9, g)
			2:
				desde = Vector3(x0, 0, z0 + g)
				tam = Vector3(g, 0.9, z1 - z0 - 2 * g)
			_:
				desde = Vector3(x1 - g, 0, z0 + g)
				tam = Vector3(g, 0.9, z1 - z0 - 2 * g)
		c.caja(desde, tam, piedra, true, 0.08)
		var largo := maxf(tam.x, tam.z)
		var n_barras := int(largo / 0.45)
		for k in n_barras:
			var off := Vector3(k * 0.45 + 0.2, 0.9, g * 0.5 - 0.04) if tam.x > tam.z else Vector3(g * 0.5 - 0.04, 0.9, k * 0.45 + 0.2)
			if r.randf() < 0.06:
				continue  # algún barrote arrancado
			c.caja(desde + off, Vector3(0.08, 1.7, 0.08), hierro)
		var arriba := Vector3(0, 2.5, g * 0.5 - 0.06) if tam.x > tam.z else Vector3(g * 0.5 - 0.06, 2.5, 0)
		c.caja(desde + arriba, Vector3(tam.x if tam.x > tam.z else 0.12, 0.1, 0.12 if tam.x > tam.z else tam.z), hierro)
	# Jardín seco con matorrales
	c.caja(Vector3(x0 + g, 0, z0 + g), Vector3(x1 - x0 - 2 * g, 0.05, z1 - z0 - 2 * g), seco)
	for k in 5:
		var mp := Vector3(r.randf_range(x0 + 1.2, x1 - 2.2), 0, r.randf_range(z0 + 1.2, z1 - 2.2))
		c.caja(mp, Vector3(1.0 + r.randf(), 0.6 + r.randf() * 0.8, 1.0 + r.randf()), Color(0.34, 0.38, 0.2).lightened(r.randf() * 0.1))
	# La casa, metida 2,5 m
	var m0 := 2.5
	var hx0 := x0 + m0
	var hz0 := z0 + m0
	var hx1 := maxf(x1 - m0, hx0 + 3.0)
	var hz1 := maxf(z1 - m0, hz0 + 3.0)
	var plantas := 1 + r.randi() % 2
	Edificios.edificio(c, hx0, hz0, hx1, hz1, plantas, caras, semilla * 31 + 11, PALETA_RICO)
	var alto_casa := Edificios.ALTO_BAJO + plantas * Edificios.ALTO_PLANTA
	# Tejado de pizarra
	var pizarra := Color(0.3, 0.31, 0.34).darkened(r.randf() * 0.1)
	for k in 3:
		var e := 0.6 * k - 0.4
		if hx1 - hx0 - 2 * e < 0.8 or hz1 - hz0 - 2 * e < 0.8:
			break
		c.caja(Vector3(hx0 + e, alto_casa + 0.5 * k, hz0 + e), Vector3(hx1 - hx0 - 2 * e, 0.5, hz1 - hz0 - 2 * e), pizarra.lightened(0.04 * k))
	# Tablones en ventanas y hiedra por las fachadas que dan a la calle
	var madera := Color(0.48, 0.36, 0.22)
	var hiedra := Color(0.2, 0.32, 0.16)
	for cara: String in caras:
		for k in 3:
			var t := r.randf_range(0.15, 0.85)
			var y := Edificios.ALTO_BAJO * 0.4 + float(r.randi() % (plantas + 1)) * Edificios.ALTO_PLANTA + 0.6
			match cara:
				"n":
					c.caja(Vector3(lerpf(hx0, hx1, t) - 0.7, y, hz0 - 0.08), Vector3(1.4, 0.22, 0.06), madera)
					c.caja(Vector3(lerpf(hx0, hx1, 1.0 - t) - 0.6, 0, hz0 - 0.1), Vector3(1.2, y + 1.0, 0.08), hiedra)
				"s":
					c.caja(Vector3(lerpf(hx0, hx1, t) - 0.7, y, hz1 + 0.02), Vector3(1.4, 0.22, 0.06), madera)
					c.caja(Vector3(lerpf(hx0, hx1, 1.0 - t) - 0.6, 0, hz1 + 0.02), Vector3(1.2, y + 1.0, 0.08), hiedra)
				"o":
					c.caja(Vector3(hx0 - 0.08, y, lerpf(hz0, hz1, t) - 0.7), Vector3(0.06, 0.22, 1.4), madera)
					c.caja(Vector3(hx0 - 0.1, 0, lerpf(hz0, hz1, 1.0 - t) - 0.6), Vector3(0.08, y + 1.0, 1.2), hiedra)
				"e":
					c.caja(Vector3(hx1 + 0.02, y, lerpf(hz0, hz1, t) - 0.7), Vector3(0.06, 0.22, 1.4), madera)
					c.caja(Vector3(hx1 + 0.02, 0, lerpf(hz0, hz1, 1.0 - t) - 0.6), Vector3(0.08, y + 1.0, 1.2), hiedra)
	# Estatua dorada del campeón en el jardín (una de cada tres)
	if r.randf() < 0.34:
		var sp := Vector3(x0 + 1.4, 0, z0 + 1.4)
		c.caja(sp + Vector3(-0.5, 0, -0.5), Vector3(1.0, 0.8, 1.0), piedra.lightened(0.1))
		c.caja(sp + Vector3(-0.35, 0.8, -0.2), Vector3(0.7, 1.3, 0.4), ORO_CAMPEON)
		c.caja(sp + Vector3(-0.17, 2.1, -0.17), Vector3(0.34, 0.34, 0.34), ORO_CAMPEON)
		for s in [-1.0, 1.0]:
			c.caja(sp + Vector3(s * 0.42 - 0.08, 1.6, -0.08), Vector3(0.16, 0.8, 0.16), ORO_CAMPEON)


func _chale(c: MallaCajas, x0: float, z0: float, x1: float, z1: float, caras: Array, semilla: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla * 977 + hash(id)
	var alto_seto := 2.6 + r.randf() * 0.5
	var g := 0.9
	var verde := SETO.lightened(r.randf() * 0.08)
	if x1 - x0 < 7.0 or z1 - z0 < 7.0:
		# Manzana pequeña: solo seto, macizo.
		c.caja(Vector3(x0, 0, z0), Vector3(x1 - x0, alto_seto, z1 - z0), verde, true, 0.12)
		return
	c.caja(Vector3(x0, 0, z0), Vector3(x1 - x0, alto_seto, g), verde, true, 0.12)
	c.caja(Vector3(x0, 0, z1 - g), Vector3(x1 - x0, alto_seto, g), verde, true, 0.12)
	c.caja(Vector3(x0, 0, z0 + g), Vector3(g, alto_seto, z1 - z0 - 2 * g), verde, true, 0.12)
	c.caja(Vector3(x1 - g, 0, z0 + g), Vector3(g, alto_seto, z1 - z0 - 2 * g), verde, true, 0.12)
	# Césped del jardín (por si se ve desde arriba)
	c.caja(Vector3(x0 + g, 0, z0 + g), Vector3(x1 - x0 - 2 * g, 0.05, z1 - z0 - 2 * g), COL_SUELOS[1])
	# La casa, metida 2,5 m
	var m0 := 2.5
	var hx0 := x0 + m0
	var hz0 := z0 + m0
	var hx1 := maxf(x1 - m0, hx0 + 3.0)
	var hz1 := maxf(z1 - m0, hz0 + 3.0)
	var plantas := r.randi() % 2
	Edificios.edificio(c, hx0, hz0, hx1, hz1, plantas, caras, semilla * 31 + 7, PALETA_CAYETANO)
	var alto_casa := Edificios.ALTO_BAJO + plantas * Edificios.ALTO_PLANTA
	# Tejado de teja a cuatro aguas (escalonado)
	var teja := Color(0.72, 0.32, 0.2).darkened(r.randf() * 0.1)
	for k in 4:
		var e := 0.6 * k - 0.4
		if hx1 - hx0 - 2 * e < 0.8 or hz1 - hz0 - 2 * e < 0.8:
			break
		c.caja(Vector3(hx0 + e, alto_casa + 0.45 * k, hz0 + e), Vector3(hx1 - hx0 - 2 * e, 0.45, hz1 - hz0 - 2 * e), teja.lightened(0.04 * k))
	# Alguna puerta en el seto que da a la calle
	if not caras.is_empty():
		var cara: String = caras[r.randi() % caras.size()]
		var hueco := Color(0.25, 0.2, 0.15)
		match cara:
			"n":
				c.caja(Vector3((x0 + x1) * 0.5 - 0.7, 0, z0 - 0.06), Vector3(1.4, 2.0, 0.08), hueco)
			"s":
				c.caja(Vector3((x0 + x1) * 0.5 - 0.7, 0, z1 - 0.02), Vector3(1.4, 2.0, 0.08), hueco)
			"o":
				c.caja(Vector3(x0 - 0.06, 0, (z0 + z1) * 0.5 - 0.7), Vector3(0.08, 2.0, 1.4), hueco)
			"e":
				c.caja(Vector3(x1 - 0.02, 0, (z0 + z1) * 0.5 - 0.7), Vector3(0.08, 2.0, 1.4), hueco)


## Plaza de toros pequeña (Cayetano): barrera roja alrededor del ruedo,
## tendidos escalonados y el muro blanco de fuera con su zócalo albero.
## Por donde pasa una calle (las puertas) la grada hace de techo.
func _plaza_toros() -> void:
	var pt: Dictionary = m.plaza_toros
	var cen := Vector2(float(pt.centro[0]), float(pt.centro[1]))
	var r0 := float(pt.radio)
	var r1 := float(pt.grada)
	var grada := func(i: int, j: int) -> Array:
		var d := Vector2(i + 0.5, j + 0.5).distance_to(cen)
		if d < r0 or d > r1:
			return []
		var paso := int(d - r0)
		var alto := 1.3 + paso * 0.5
		var col := Color(0.62, 0.12, 0.1) if paso == 0 else (Color(0.82, 0.8, 0.76) if paso % 2 == 0 else Color(0.74, 0.72, 0.68))
		if d > r1 - 1.0:
			alto += 2.0
			col = Color(0.97, 0.95, 0.9)
		var t := _t(i, j)
		if t == ESPECIAL:
			return [0.0, alto, col]
		if pisable(t) and alto > 3.6:
			return [3.2, alto, col]
		return []
	for j in range(int(cen.y - r1) - 1, int(cen.y + r1) + 2):
		for i in range(int(cen.x - r1) - 1, int(cen.x + r1) + 2):
			if i < 0 or j < 0 or i >= w or j >= h:
				continue
			var k: Array = grada.call(i, j)
			if k.is_empty():
				continue
			var p := Vector3(i, float(k[0]), j)
			_mc(p).caja(p, Vector3(1, float(k[1]) - float(k[0]), 1), k[2])
	# Zócalo albero por fuera
	for k in 48:
		var a := TAU * k / 48.0
		var q := Vector3(cen.x + cos(a) * (r1 + 0.05), 0, cen.y + sin(a) * (r1 + 0.05))
		if _t(int(floor(q.x)), int(floor(q.z))) == ESPECIAL:
			_mc(q).caja(q - Vector3(0.6, 0, 0.6), Vector3(1.2, 1.0, 1.2), ALBERO)
	sitios["ruedo"] = Vector3(cen.x, 0, cen.y)


## Pista de tenis: líneas blancas y la red en medio (a lo largo del lado corto).
func _pista_tenis(r: Rect2) -> void:
	var c := _mc(Vector3(r.get_center().x, 0, r.get_center().y))
	var bl := Color(0.96, 0.96, 0.94)
	var y := 0.021
	var g := 0.1
	var p := r.grow(-2.0)
	c.caja(Vector3(p.position.x, y, p.position.y), Vector3(p.size.x, 0.012, g), bl)
	c.caja(Vector3(p.position.x, y, p.end.y - g), Vector3(p.size.x, 0.012, g), bl)
	c.caja(Vector3(p.position.x, y, p.position.y), Vector3(g, 0.012, p.size.y), bl)
	c.caja(Vector3(p.end.x - g, y, p.position.y), Vector3(g, 0.012, p.size.y), bl)
	var largo_x := p.size.x >= p.size.y
	if largo_x:
		var mx := p.get_center().x
		c.caja(Vector3(mx - 0.04, 0, p.position.y - 0.4), Vector3(0.08, 1.0, p.size.y + 0.8), Color(0.15, 0.15, 0.15))
		c.caja(Vector3(mx - 0.06, 0.95, p.position.y - 0.4), Vector3(0.12, 0.08, p.size.y + 0.8), bl)
		c.caja(Vector3(p.position.x + p.size.x * 0.25, y, p.get_center().y - g * 0.5), Vector3(p.size.x * 0.5, 0.012, g), bl)
		_colision(Vector3(mx - 0.1, 0, p.position.y - 0.4), Vector3(0.2, 1.0, p.size.y + 0.8))
	else:
		var mz := p.get_center().y
		c.caja(Vector3(p.position.x - 0.4, 0, mz - 0.04), Vector3(p.size.x + 0.8, 1.0, 0.08), Color(0.15, 0.15, 0.15))
		c.caja(Vector3(p.position.x - 0.4, 0.95, mz - 0.06), Vector3(p.size.x + 0.8, 0.08, 0.12), bl)
		c.caja(Vector3(p.get_center().x - g * 0.5, y, p.position.y + p.size.y * 0.25), Vector3(g, 0.012, p.size.y * 0.5), bl)
		_colision(Vector3(p.position.x - 0.4, 0, mz - 0.1), Vector3(p.size.x + 0.8, 1.0, 0.2))


## Campo de golf: el hoyo con su bandera y un búnker de arena.
func _hoyo_golf(pl: Dictionary) -> void:
	var pts: Array = pl.get("poligono", [])
	if pts.is_empty():
		return
	var cen := Vector2.ZERO
	for q in pts:
		cen += Vector2(float(q[0]), float(q[1]))
	cen /= pts.size()
	var p := Vector3(cen.x, 0, cen.y)
	var c := _mc(p)
	# Green más claro y redondo
	for k in 3:
		var rr := 3.4 - k * 0.9
		c.caja(p + Vector3(-rr, 0.01 + k * 0.002, -rr * 0.8), Vector3(rr * 2, 0.012, rr * 1.6), COL_SUELOS[4].lightened(0.06 + k * 0.03))
	c.caja(p + Vector3(-0.2, 0.0, -0.2), Vector3(0.4, 0.03, 0.4), Color(0.08, 0.08, 0.08))
	c.caja(p + Vector3(-0.04, 0, -0.04), Vector3(0.08, 2.6, 0.08), Color(0.95, 0.95, 0.92))
	c.caja(p + Vector3(0.04, 2.0, -0.03), Vector3(0.7, 0.5, 0.06), Color(0.92, 0.2, 0.15))
	# Búnker
	var b := p + Vector3(5.5, 0, 3.0)
	for k in 3:
		c.caja(b + Vector3(-2.2 + k * 0.4, 0.015, -1.2 + k * 0.2), Vector3(4.4 - k * 0.8, 0.012, 2.4 - k * 0.4), Color(0.9, 0.84, 0.66))


func _ropa_tendida() -> void:
	var colores := [Color(0.95, 0.95, 0.92), Color(0.9, 0.4, 0.45), Color(0.45, 0.6, 0.9), Color(0.96, 0.82, 0.4), Color(0.6, 0.8, 0.6), Color(0.85, 0.6, 0.85)]
	var k := 0
	for pa in m.get("patios", []):
		if not pa.has("rect"):
			continue
		var r: Array = pa.rect
		var x0 := float(r[0]) + 1.0
		var x1 := float(r[2]) - 1.0
		var z := float(r[1]) + 3.0
		while z < float(r[3]) - 2.0:
			var a := Vector3(x0, 3.2, z)
			var b := Vector3(x1, 3.2, z)
			var c := _mc((a + b) * 0.5)
			for q: Vector3 in [a, b]:
				c.caja(q - Vector3(0.08, 3.2, 0.08), Vector3(0.16, 3.4, 0.16), Edificios.HIERRO)
			_viga(c, a, b, 0.04, 0.04, Color(0.85, 0.85, 0.85))
			var x := x0 + 0.6
			while x < x1 - 0.8:
				var col: Color = colores[k % colores.size()]
				var alto := 0.6 + float(k % 3) * 0.2
				var ancho := 0.5 + float((k * 7) % 4) * 0.15
				c.caja(Vector3(x, 3.2 - alto, z - 0.03), Vector3(ancho, alto, 0.06), col)
				x += ancho + 0.25 + float(k % 2) * 0.4
				k += 1
			z += 4.0


## Jubilados: borde de piedra del estanque y bancos en las plazas.
func _estanque() -> void:
	for a in m.get("agua", []):
		if not a.has("centro"):
			continue
		var cen := v3(a.centro)
		var rad := float(a.radio)
		var c := _mc(cen)
		for k in 40:
			var ang := k * TAU / 40.0
			var q := cen + Vector3(sin(ang), 0, cos(ang)) * (rad + 0.3)
			c.caja(q - Vector3(0.45, 0, 0.45), Vector3(0.9, 0.45, 0.9), Color(0.78, 0.74, 0.68))
	for pl in m.get("plazas", []):
		if not pl.has("centro"):
			continue
		var cen := v3(pl.centro)
		var rad := float(pl.radio)
		if rad < 6.0:
			continue
		for k in 4:
			var ang := k * PI * 0.5 + PI * 0.25
			var q := cen + Vector3(sin(ang), 0, cos(ang)) * (rad - 1.0)
			if pisable(_t(int(q.x), int(q.z))) and pisable(_t(int(q.x + 1.8), int(q.z + 0.5))):
				Edificios.banco(_mc(q), q, false)
	# El banco de Doña Paca, al fondo de su callejón.
	if m.has("maestro"):
		var p := v3(m.maestro)
		Edificios.banco(_mc(p), p + Vector3(-0.9, 0, -0.1), false)


## Puntos que el barrio necesita y que no salen de un edificio.
func _repartir_sitios() -> void:
	if not sitios.has("sala_maestro") and m.has("maestro"):
		# Maestro sin sala (El Enterrado): se le encuentra al acercarse.
		var p := v3(m.maestro)
		sitios["sala_maestro"] = Rect2(p.x - 2.0, p.z - 2.0, 4.0, 4.0)
		sitios["puerta_sala"] = p
		sitios["sala_n"] = Vector3(0, 0, 1)
	if not sitios.has("puerta_jefe") and m.has("jefe"):
		sitios["puerta_jefe"] = v3(m.jefe) + Vector3(0, 0, -6)
		sitios["jefe_n"] = Vector3(0, 0, 1)


# ---------------------------------------------------------------------
#  Fantasma: la cuesta, el cementerio, las farolas y la Casa Encantada
# ---------------------------------------------------------------------

## ¿Cae este punto en la cuesta que sube a la Casa Encantada?
func _en_cuesta(q: Vector2) -> bool:
	if not m.has("cuesta"):
		return false
	return Geometry2D.is_point_in_polygon(q, _puntos(m.cuesta.poligono))


## La cuesta [SUSTITUTO]: el suelo es llano, así que la cuesta se ve en los
## bancales de piedra con hierba encima, más altos cuanto más cerca de la casa.
func _bancal(c: MallaCajas, x0: float, z0: float, x1: float, z1: float) -> void:
	var t := clampf(((z0 + z1) * 0.5 - 84.0) / 50.0, 0.0, 1.0)
	var alto := 1.2 + t * 5.5 + float(hash(Vector2i(int(x0), int(z0))) % 3) * 0.3
	c.caja(Vector3(x0, 0, z0), Vector3(x1 - x0, alto, z1 - z0), PIEDRA.darkened(0.05 + t * 0.1), true, 0.2)
	c.caja(Vector3(x0, alto, z0), Vector3(x1 - x0, 0.35, z1 - z0), Color(0.32, 0.42, 0.26), false)
	if hash(Vector2i(int(z0), int(x0))) % 4 == 0:
		# Un árbol seco
		var p := Vector3((x0 + x1) * 0.5, alto + 0.35, (z0 + z1) * 0.5)
		c.caja(p + Vector3(-0.15, 0, -0.15), Vector3(0.3, 2.6, 0.3), Color(0.3, 0.24, 0.2))
		c.caja(p + Vector3(-0.1, 1.8, -0.9), Vector3(0.2, 0.2, 0.9), Color(0.3, 0.24, 0.2))
		c.caja(p + Vector3(0.1, 2.2, -0.1), Vector3(0.8, 0.2, 0.2), Color(0.3, 0.24, 0.2))


## Cementerio pequeño: tapia de piedra con dos puertas de reja y lápidas
## cómicas en filas (sin cruces ni nombres de nadie).
func _cementerio() -> void:
	for mu in m.get("muros", []):
		var pts := _puntos(mu.puntos)
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(0.3, 0.3)
			var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(0.3, 0.3)
			var c := _mc(Vector3(lo.x, 0, lo.y))
			c.caja(Vector3(lo.x, 0, lo.y), Vector3(hi.x - lo.x, 2.2, hi.y - lo.y), PIEDRA, true, 0.2)
			c.caja(Vector3(lo.x - 0.1, 2.2, lo.y - 0.1), Vector3(hi.x - lo.x + 0.2, 0.2, hi.y - lo.y + 0.2), PIEDRA.lightened(0.12))
		# Pilares de reja en los extremos (las puertas quedan entre dos)
		for q in [pts[0], pts[pts.size() - 1]]:
			var c2 := _mc(Vector3(q.x, 0, q.y))
			c2.caja(Vector3(q.x - 0.4, 0, q.y - 0.4), Vector3(0.8, 2.8, 0.8), PIEDRA.lightened(0.05), true, 0.2)
			c2.caja(Vector3(q.x - 0.25, 2.8, q.y - 0.25), Vector3(0.5, 0.4, 0.5), Edificios.HIERRO)
	for pl in m.get("plazas", []):
		if str(pl.get("suelo", "")) != "cementerio" or not pl.has("rect"):
			continue
		var r := _rect(pl)
		for zz: float in [r.position.y + 3.0, r.end.y - 3.0]:
			var x := r.position.x + 3.0
			var k := 0
			while x < r.end.x - 1.5:
				var p := Vector3(x, 0, zz)
				var c := _mc(p)
				var alto := 0.9 + float(hash(Vector2i(int(x), int(zz))) % 4) * 0.12
				var inclina := float(hash(Vector2i(int(zz), int(x))) % 5 - 2) * 0.06
				c.caja(p + Vector3(-0.55, 0, -0.15), Vector3(1.1, alto, 0.3), Color(0.72, 0.72, 0.74).darkened(float(k % 3) * 0.06), true, 0.15)
				c.caja(p + Vector3(-0.4 + inclina, alto, -0.15), Vector3(0.8, 0.22, 0.3), Color(0.72, 0.72, 0.74))
				c.caja(p + Vector3(-0.6, 0, -0.9), Vector3(1.2, 0.12, 0.7), Color(0.3, 0.38, 0.24))
				_colision(p + Vector3(-0.55, 0, -0.15), Vector3(1.1, alto + 0.2, 0.3))
				x += 4.0
				k += 1


## Farola vieja de hierro, algo torcida; la bombilla va aparte y parpadea.
func _farola_fantasma(c: MallaCajas, p: Vector3) -> void:
	var torcida := float(hash(Vector2i(int(p.x), int(p.z))) % 3 - 1) * 0.12
	c.caja(p + Vector3(-0.14, 0, -0.14), Vector3(0.28, 0.35, 0.28), Edificios.HIERRO)
	c.caja(p + Vector3(-0.06, 0, -0.06), Vector3(0.12, 3.4, 0.12), Edificios.HIERRO)
	c.caja(p + Vector3(-0.06 + torcida, 3.4, -0.06), Vector3(0.12, 0.3, 0.12), Edificios.HIERRO)
	c.caja(p + Vector3(-0.24 + torcida, 3.66, -0.24), Vector3(0.48, 0.08, 0.48), Edificios.HIERRO)
	c.caja(p + Vector3(-0.28 + torcida, 4.16, -0.28), Vector3(0.56, 0.1, 0.56), Edificios.HIERRO)
	_bombillas.append(p + Vector3(torcida, 3.95, 0))


## La Casa Encantada: la planta baja es el salón donde se pelea (se entra
## por la puerta de la fachada norte). Paredes de tablones malva, porche
## con escalones, contraventanas torcidas y su cartel. Las puertas y
## lámparas que atacan las pone la pelea (EnemigoCasa).
func _casa_encantada(e: Dictionary) -> void:
	var r := _rect(e)
	var n := normal_de(str(e.get("mira", "n")))
	var o := _puerta(e)
	var c := _mc(o)
	var alto := 8.0
	var g := 0.5
	var hueco := 1.6
	var pared := Color(0.42, 0.36, 0.46)
	var x0 := r.position.x
	var z0 := r.position.y
	var x1 := r.end.x
	var z1 := r.end.y
	# Paredes (la norte con la puerta) y techo del salón
	_pared(c, Vector3(x0 - g, 0, z0 - g), Vector3(o.x - hueco - (x0 - g), alto, g), pared)
	_pared(c, Vector3(o.x + hueco, 0, z0 - g), Vector3(x1 + g - o.x - hueco, alto, g), pared)
	c.caja(Vector3(o.x - hueco, 3.0, z0 - g), Vector3(hueco * 2, alto - 3.0, g), pared)
	_pared(c, Vector3(x0 - g, 0, z1), Vector3(r.size.x + g * 2, alto, g), pared)
	_pared(c, Vector3(x0 - g, 0, z0), Vector3(g, alto, r.size.y), pared)
	_pared(c, Vector3(x1, 0, z0), Vector3(g, alto, r.size.y), pared)
	c.caja(Vector3(x0 - g, alto, z0 - g), Vector3(r.size.x + g * 2, 0.4, r.size.y + g * 2), Color(0.3, 0.26, 0.3), false)
	_colision(Vector3(x0 - g, alto, z0 - g), Vector3(r.size.x + g * 2, 10.0, r.size.y + g * 2))
	# Tablones de la fachada y contraventanas torcidas
	var x := x0
	while x < x1:
		_caja_l(c, o, n, x - o.x, x - o.x + 0.12, 0.6, alto - 0.3, 0, 0.06, pared.darkened(0.15))
		x += 1.5
	for lado in [-1.0, 1.0]:
		for k in 3:
			var a: float = lado * (5.0 + k * 6.0)
			_caja_l(c, o, n, a - 1.0, a + 1.0, 3.0, 5.2, 0, 0.08, Color(0.1, 0.08, 0.12))
			_caja_l(c, o, n, a - 1.6, a - 1.05, 2.9 + k * 0.1, 5.3, 0.05, 0.12, Color(0.25, 0.35, 0.28))
	# Porche: escalones de madera, columnas y tejadillo
	_caja_l(c, o, n, -3.0, 3.0, 0, 0.18, 0, 2.6, Color(0.36, 0.26, 0.2))
	_caja_l(c, o, n, -2.6, 2.6, 0.18, 0.32, 0, 1.4, Color(0.4, 0.3, 0.22))
	for lado in [-1.0, 1.0]:
		_caja_l(c, o, n, lado * 2.8 - 0.15, lado * 2.8 + 0.15, 0, 3.6, 2.2, 2.5, Color(0.85, 0.82, 0.78))
	_caja_l(c, o, n, -3.4, 3.4, 3.6, 3.85, 0, 2.8, Color(0.2, 0.2, 0.26))
	# Marco de la puerta, abierta de par en par (la hoja contra la pared)
	_caja_l(c, o, n, -hueco - 0.2, -hueco, 0, 3.1, 0, 0.12, Color(0.22, 0.14, 0.1))
	_caja_l(c, o, n, hueco, hueco + 0.2, 0, 3.1, 0, 0.12, Color(0.22, 0.14, 0.1))
	_caja_l(c, o, n, -hueco - 0.2, hueco + 0.2, 3.0, 3.25, 0, 0.12, Color(0.22, 0.14, 0.1))
	_cartel(tr(cfg.get_value("carteles", "bar_jefe", "")), o + n * 2.9 + Vector3(0, 4.25, 0), n, Color(0.85, 0.75, 1.0), 110)
	# Dentro: suelo de tablas, una alfombra raída y una luz morada tenue
	c.caja(Vector3(x0, 0.01, z0), Vector3(r.size.x, 0.03, r.size.y), Color(0.32, 0.22, 0.16))
	c.caja(Vector3(x0 + 8, 0.04, z0 + 5), Vector3(r.size.x - 16, 0.02, r.size.y - 10), Color(0.3, 0.12, 0.14))
	var luz := Ambiente.luz(padre, Vector3((x0 + x1) * 0.5, alto - 1.0, (z0 + z1) * 0.5), Color(0.8, 0.6, 1.0), 2.4, 22.0)
	luz.shadow_enabled = false
	sitios["puerta_jefe"] = o
	sitios["jefe_n"] = n
	sitios["casa_rect"] = r
	_salon_casa(r, alto)


## El salón donde se pelea contra la Casa ([DOC] Fantasma: dentro; se puede
## pegar a paredes, puertas y lámparas). Dos tabiques empapelados a los lados
## del corro y la pared del fondo, con puertas, muebles y tres lámparas
## colgando. Las puertas y las lámparas son nodos aparte (las mueve la Casa al
## atacar); los puntos de pared que se pueden golpear quedan en «sitios».
func _salon_casa(r: Rect2, alto: float) -> void:
	if not m.has("jefe"):
		return
	var cj := v3(m.jefe)
	var dist := float(cfg.get_value("mapa", "radio_jefe", 9.5)) + 0.9
	var c := _mc(cj)
	var papel := [Color(0.42, 0.3, 0.38), Color(0.36, 0.25, 0.33)]
	var madera := Color(0.3, 0.19, 0.12)
	var z0 := r.position.y
	var z1 := r.end.y
	var puertas: Array = []
	var paredes: Array = []
	# Tabiques oeste y este (con su papel de rayas y un zócalo de madera)
	for lado in [-1.0, 1.0]:
		var x: float = cj.x + lado * dist
		var cara: float = x - lado * 0.15  # la cara que da al salón
		_pared(c, Vector3(minf(x, x + lado * 0.3), 0, z0), Vector3(0.3, alto, r.size.y), papel[0])
		var z := z0
		var k := 0
		while z < z1:
			c.caja(Vector3(cara - (0.03 if lado > 0 else 0.0), 0.9, z), Vector3(0.03, alto - 1.2, minf(0.5, z1 - z)), papel[k % 2], false)
			z += 0.5
			k += 1
		c.caja(Vector3(cara - (0.05 if lado > 0 else 0.0), 0, z0), Vector3(0.05, 0.9, r.size.y), madera, false)
		var hacia_dentro := Vector3(-lado, 0, 0)
		# Dos puertas y, entre ellas, un mueble (armario al oeste, reloj al este)
		for dz in [-3.2, 3.2]:
			var pc := Vector3(cara, 0, cj.z + dz)
			puertas.append(_puerta_casa(c, pc, hacia_dentro, madera))
		if lado < 0:
			_caja_l(c, Vector3(cara, 0, cj.z), hacia_dentro, -0.75, 0.75, 0, 2.3, 0, 0.6, Color(0.26, 0.16, 0.1))
			_caja_l(c, Vector3(cara, 0, cj.z), hacia_dentro, -0.05, 0.05, 0.2, 2.2, 0.6, 0.62, Color(0.6, 0.5, 0.3))
		else:
			_caja_l(c, Vector3(cara, 0, cj.z), hacia_dentro, -0.35, 0.35, 0, 2.5, 0, 0.4, Color(0.34, 0.2, 0.12))
			_caja_l(c, Vector3(cara, 0, cj.z), hacia_dentro, -0.22, 0.22, 1.7, 2.15, 0.4, 0.42, Color(0.9, 0.86, 0.72))
			_caja_l(c, Vector3(cara, 0, cj.z), hacia_dentro, -0.04, 0.04, 0.5, 1.6, 0.4, 0.42, Color(0.75, 0.6, 0.25))
		# Cuadros torcidos encima
		for dz in [-6.0, 6.0]:
			_caja_l(c, Vector3(cara, 0, cj.z + dz), hacia_dentro, -0.5, 0.5, 1.8, 2.9, 0, 0.06, Color(0.5, 0.36, 0.14))
			_caja_l(c, Vector3(cara, 0, cj.z + dz), hacia_dentro, -0.4, 0.4, 1.9, 2.8, 0.06, 0.08, Color(0.62, 0.66, 0.6))
	# El fondo (la pared sur de la casa): un aparador y un sofá viejo
	var fondo := Vector3(cj.x, 0, z1)
	var al_norte := Vector3(0, 0, -1)
	_caja_l(c, fondo + Vector3(-4.0, 0, 0), al_norte, -1.2, 1.2, 0, 1.0, 0, 0.55, Color(0.28, 0.17, 0.1))
	_caja_l(c, fondo + Vector3(4.0, 0, 0), al_norte, -1.4, 1.4, 0, 0.5, 0, 0.9, Color(0.36, 0.42, 0.3))
	_caja_l(c, fondo + Vector3(4.0, 0, 0), al_norte, -1.4, 1.4, 0.5, 1.1, 0, 0.25, Color(0.32, 0.38, 0.27))
	puertas.append(_puerta_casa(c, fondo, al_norte, madera))
	# Puntos de pared que se pueden golpear: los que quedan a tiro del corro
	var alcance := dist + 1.4
	for lado in [-1.0, 1.0]:
		var z := z0 + 0.75
		while z < z1:
			var p := Vector3(cj.x + lado * (dist - 0.15), 1.4, z)
			if Vector2(p.x - cj.x, p.z - cj.z).length() < alcance:
				paredes.append({"p": p, "n": Vector3(-lado, 0, 0)})
			z += 1.5
	var x := r.position.x + 0.75
	while x < r.end.x:
		var p := Vector3(x, 1.4, z1)
		if Vector2(p.x - cj.x, p.z - cj.z).length() < alcance:
			paredes.append({"p": p, "n": al_norte})
		x += 1.5
	# Lámparas de techo con su cadena: una en medio y dos a los lados
	var lamparas: Array = []
	for off in [Vector3(0, 0, 0), Vector3(-5.5, 0, -2.5), Vector3(5.5, 0, 2.5)]:
		lamparas.append(_lampara_casa(cj + off, alto))
	sitios["casa_puertas"] = puertas
	sitios["casa_paredes"] = paredes
	sitios["casa_lamparas"] = lamparas
	sitios["casa_centro"] = cj


## Una puerta del salón: el marco va en la malla del barrio; la hoja es un
## nodo que gira desde la bisagra (y que la Casa lanza al atacar).
func _puerta_casa(c: MallaCajas, pie: Vector3, hacia_dentro: Vector3, madera: Color) -> Dictionary:
	var lat := Vector3(hacia_dentro.z, 0, -hacia_dentro.x)
	_caja_l(c, pie, hacia_dentro, -0.8, -0.66, 0, 2.5, 0, 0.12, madera.darkened(0.2))
	_caja_l(c, pie, hacia_dentro, 0.66, 0.8, 0, 2.5, 0, 0.12, madera.darkened(0.2))
	_caja_l(c, pie, hacia_dentro, -0.8, 0.8, 2.4, 2.6, 0, 0.12, madera.darkened(0.2))
	var bisagra := Node3D.new()
	padre.add_child(bisagra)
	bisagra.position = pie + hacia_dentro * 0.06 - lat * 0.64
	bisagra.rotation.y = atan2(hacia_dentro.x, hacia_dentro.z)
	var hoja := MeshInstance3D.new()
	var mc := MallaCajas.new()
	mc.caja(Vector3(0, 0, -0.04), Vector3(1.28, 2.36, 0.08), Color(0.36, 0.22, 0.14), false, 0.1)
	for y in [0.25, 1.35]:
		mc.caja(Vector3(0.14, y, 0.04), Vector3(1.0, 0.85, 0.03), Color(0.3, 0.18, 0.11), false)
	mc.caja(Vector3(1.08, 1.1, 0.06), Vector3(0.08, 0.08, 0.06), Color(0.75, 0.62, 0.3), false)
	hoja.mesh = mc.malla()
	hoja.material_override = Materiales.escenario()
	# La hoja va de la bisagra hacia el otro lado del hueco (eje X local de
	# la bisagra = «lat»; su Z = hacia dentro del salón).
	bisagra.add_child(hoja)
	return {"nodo": bisagra, "pie": pie, "n": hacia_dentro}


## Lámpara de techo: cadena y pantalla de tela con flecos. El nodo cuelga del
## techo; la Casa la mueve y alarga la cadena para dejarla caer.
func _lampara_casa(p: Vector3, alto: float) -> Node3D:
	var raiz := Node3D.new()
	padre.add_child(raiz)
	raiz.position = Vector3(p.x, alto, p.z)
	var cadena := MeshInstance3D.new()
	cadena.name = "Cadena"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 1.0, 0.05)
	cadena.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.2, 0.18, 0.16)
	cadena.material_override = mt
	raiz.add_child(cadena)
	var pantalla := MeshInstance3D.new()
	pantalla.name = "Pantalla"
	var mc := MallaCajas.new()
	mc.caja(Vector3(-0.45, -0.5, -0.45), Vector3(0.9, 0.45, 0.9), Color(0.85, 0.72, 0.45), false, 0.2)
	mc.caja(Vector3(-0.5, -0.62, -0.5), Vector3(1.0, 0.12, 1.0), Color(0.62, 0.2, 0.22), false)
	mc.caja(Vector3(-0.12, -0.12, -0.12), Vector3(0.24, 0.14, 0.24), Color(0.3, 0.26, 0.2), false)
	pantalla.mesh = mc.malla()
	pantalla.material_override = Materiales.escenario()
	raiz.add_child(pantalla)
	raiz.set_meta("largo", 3.2)
	EnemigoCasa.colgar(raiz, 3.2)
	return raiz


func _colision(desde: Vector3, tam: Vector3) -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	f.position = desde + tam * 0.5
	cuerpo_estatico.add_child(f)


func _cartel(texto: String, pos: Vector3, mira_a: Vector3, col: Color, tam: int) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = Estilo.fuente_titulo()
	l.font_size = tam
	l.pixel_size = 0.006
	l.modulate = col
	l.outline_modulate = Color(0.08, 0.05, 0.05)
	l.outline_size = 18
	l.position = pos
	l.rotation.y = atan2(mira_a.x, mira_a.z)
	l.double_sided = true
	l.shaded = false
	padre.add_child(l)


## Imagen del plano para el mapa (1 píxel por metro).
func _imagen() -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for j in h:
		for i in w:
			var t := rej[j * w + i]
			var c := Color(0.36, 0.3, 0.32)
			match t:
				AGUA:
					c = Color(0.25, 0.45, 0.7)
				ARENA:
					c = Color(0.93, 0.84, 0.62)
				TIERRA, ZANJA:
					c = Color(0.7, 0.55, 0.4)
				OBST, VALLA, ESPECIAL:
					c = Color(0.5, 0.42, 0.4)
				CALLEJON:
					c = Color(0.78, 0.7, 0.58)
				MUELLE:
					c = Color(0.62, 0.45, 0.3)
				_:
					if pisable(t):
						c = Color(0.86, 0.8, 0.68)
			img.set_pixel(i, j, c)
	return img
