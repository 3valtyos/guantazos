class_name ModelosObjetos
extends RefCounted
## Objetos vóxel: guantes en primera persona, botellas, bandeja, vasos,
## comida, monedas, estrellas, mobiliario urbano...

const TAM_GUANTE := 1.0 / 60.0
const TAM_OBJ := 1.0 / 32.0

static var _cache := {}


static func _guardar(clave: String, f: Callable) -> ArrayMesh:
	if not _cache.has(clave):
		_cache[clave] = f.call()
	return _cache[clave]


## Guante de primera persona, mirando a -Z. estilo: campeon, cristal, cristal_roto1..3, dorado_cristal
static func guante_fp(estilo: String, derecho: bool) -> ArrayMesh:
	return _guardar("gfp_%s_%s" % [estilo, derecho], func() -> ArrayMesh:
		var v := {}
		var base := Color(0.78, 0.07, 0.09)
		var adorno := Color(0.98, 0.78, 0.25)
		var puno := Color(0.96, 0.95, 0.9)
		var ruido := 0.03
		var es_cristal := estilo.contains("cristal")
		if es_cristal:
			base = Color(0.42, 0.72, 0.5)
			adorno = Color(0.85, 1.0, 0.9)
			puno = Color(0.28, 0.5, 0.36)
			ruido = 0.05
		var es_hormigon := estilo.contains("hormigon")
		if es_hormigon:
			# Hormigón: gris moteado, con el puño atado con cinta de obra.
			base = Color(0.6, 0.6, 0.57)
			adorno = Color(0.95, 0.72, 0.12)
			puno = Color(0.36, 0.36, 0.34)
			ruido = 0.14
		var es_garfio := estilo.contains("garfio")
		if es_garfio:
			# Garfio: cuero curtido de pirata, con el garfio de metal delante.
			base = Color(0.42, 0.25, 0.13)
			adorno = Color(0.72, 0.72, 0.76)
			puno = Color(0.22, 0.13, 0.08)
			ruido = 0.07
		if estilo.contains("portero"):
			return _guante_portero(estilo.begins_with("dorado"), derecho)
		if estilo.contains("lana"):
			return _guante_lana(estilo.begins_with("dorado"), derecho)
		if estilo.contains("trueno"):
			return _guante_trueno(estilo.begins_with("dorado"), derecho)
		var es_cadenas := estilo.contains("cadenas")
		if es_cadenas:
			# Cadenas (Fantasma): cuero negro gastado, con una cadena de hierro
			# enrollada por los nudillos y colgando de la muñeca.
			base = Color(0.17, 0.16, 0.18)
			adorno = Color(0.6, 0.62, 0.66)
			puno = Color(0.12, 0.11, 0.13)
			ruido = 0.06
		var es_cuernos := estilo.contains("cuernos")
		if es_cuernos:
			# Cuernos: cuero negro de toro con dos cuernos que salen de los nudillos.
			base = Color(0.16, 0.12, 0.1)
			adorno = Color(0.95, 0.9, 0.78)
			puno = Color(0.55, 0.1, 0.1)
			ruido = 0.06
		if estilo.begins_with("campeon_2"):
			# Guantes del campeón 2.0: negros, con tiras de luces gamer (la
			# luz del momento va en el nombre: campeon_2_rojo/azul/verde).
			base = Color(0.11, 0.11, 0.14)
			adorno = Guantes.color_luz_2(estilo.trim_prefix("campeon_2_")).lightened(0.25) * 1.8
			puno = Color(0.18, 0.18, 0.22)
			ruido = 0.04
		if estilo.begins_with("dorado"):
			base = Color(0.95, 0.72, 0.2)
			adorno = Color(1.0, 0.95, 0.7)
			puno = Color(0.75, 0.5, 0.12)
			if es_hormigon:
				ruido = 0.1
				adorno = Color(0.55, 0.55, 0.52)
		Voxel.caja(v, Vector3i(-4, -4, -9), Vector3i(4, 4, -1), base, ruido, 31)
		if es_hormigon:
			# Más grueso que un guante normal y con grumos en los nudillos.
			Voxel.caja(v, Vector3i(-3, 5, -8), Vector3i(3, 5, -3), base.darkened(0.05), ruido, 37)
			for g in [Vector3i(-2, 5, -9), Vector3i(1, 5, -9), Vector3i(3, 2, -10), Vector3i(-3, -1, -10), Vector3i(0, 3, -10)]:
				v[g] = base.darkened(0.15)
		if es_garfio:
			# El garfio sale de los nudillos y se curva hacia arriba.
			var metal := Color(0.74, 0.75, 0.8) if not estilo.begins_with("dorado") else Color(1.0, 0.9, 0.5)
			for p in [Vector3i(0, 0, -10), Vector3i(0, 0, -11), Vector3i(0, 0, -12), Vector3i(0, 1, -13), Vector3i(0, 2, -14),
					Vector3i(0, 3, -14), Vector3i(0, 4, -14), Vector3i(0, 5, -13), Vector3i(0, 5, -12), Vector3i(0, 4, -11)]:
				v[p] = metal
			v[Vector3i(0, 4, -11)] = metal.lightened(0.3)  # la punta
			# La placa donde se atornilla.
			Voxel.caja(v, Vector3i(-1, -1, -10), Vector3i(1, 1, -10), metal.darkened(0.25), 0.0)
		if es_cuernos:
			# Dos cuernos curvos hacia delante y arriba, con la punta oscura.
			var marfil := Color(0.95, 0.9, 0.78) if not estilo.begins_with("dorado") else Color(1.0, 0.88, 0.45)
			for sx in [-3, 3]:
				var pts := [Vector3i(sx, 2, -10), Vector3i(sx, 2, -11), Vector3i(sx, 3, -12), Vector3i(sx, 3, -13),
					Vector3i(sx + signi(sx), 4, -14), Vector3i(sx + signi(sx), 5, -15), Vector3i(sx + signi(sx), 6, -15)]
				for k in pts.size():
					var p: Vector3i = pts[k]
					v[p] = marfil.darkened(0.05 * k) if k < pts.size() - 1 else Color(0.2, 0.15, 0.12)
					if k < 3:
						v[p + Vector3i(0, -1, 0)] = marfil.darkened(0.1)
		if es_cadenas:
			# Eslabones alrededor del guante (dos vueltas) y un trozo colgando.
			var hierro := Color(0.62, 0.64, 0.68) if not estilo.begins_with("dorado") else Color(1.0, 0.86, 0.4)
			for z in [-7, -4]:
				for k in 18:
					var a := TAU * k / 18.0
					var p := Vector3i(roundi(cos(a) * 5.0), roundi(sin(a) * 5.0), z + (k % 2))
					v[p] = hierro if k % 2 == 0 else hierro.darkened(0.3)
			for k in 5:
				v[Vector3i(2, -5 - k, 2 + (k % 2))] = hierro if k % 2 == 0 else hierro.darkened(0.3)
		# Redondear: quitar aristas
		for x in [-4, 4]:
			for y in [-4, 4]:
				Voxel.quitar(v, Vector3i(x, y, -9), Vector3i(x, y, -1))
		for x in range(-4, 5):
			for y in range(-4, 5):
				if absi(x) + absi(y) >= 6:
					v.erase(Vector3i(x, y, -9))
		for y in range(-3, 4):
			v.erase(Vector3i(-4, y, -9))
			v.erase(Vector3i(4, y, -9))
		# Nudillos más claros arriba-delante
		Voxel.pintar(v, Vector3i(-3, 3, -9), Vector3i(3, 4, -5), base.lightened(0.18), 0.02)
		# Pulgar por el lado interior
		var xi := -5 if derecho else 5
		Voxel.caja(v, Vector3i(xi, -2, -7), Vector3i(xi, 1, -2), base.darkened(0.06), ruido, 33)
		Voxel.caja(v, Vector3i(xi, -1, -8), Vector3i(xi, 0, -8), base.darkened(0.06), 0.0)
		# Costura dorada
		for z in range(-8, 0):
			if v.has(Vector3i(-xi / 5 * 4, 0, z)):
				v[Vector3i(-xi / 5 * 4, 0, z)] = adorno
		if estilo.begins_with("campeon_2"):
			# Luces gamer: una tira por los nudillos, un anillo en la muñeca y
			# puntos que van perdiendo brillo hacia atrás.
			for x in range(-3, 4):
				v[Vector3i(x, 4, -8)] = adorno
				v[Vector3i(x, 5, -6)] = adorno if x % 2 == 0 else adorno.darkened(0.3)
			for k in 16:
				var a := TAU * k / 16.0
				var p := Vector3i(roundi(cos(a) * 4.0), roundi(sin(a) * 4.0), -1)
				if v.has(p):
					v[p] = adorno if k % 2 == 0 else adorno.darkened(0.4)
			for z in range(-7, -1, 2):
				v[Vector3i(0, 5, z)] = adorno.darkened(0.08 * (z + 7))
		# Puño con cordones
		Voxel.caja(v, Vector3i(-3, -3, 0), Vector3i(3, 3, 5), puno, 0.02, 35)
		for z in [1, 3, 5]:
			v[Vector3i(-1, 3, z)] = adorno
			v[Vector3i(0, 4, z)] = adorno if z < 5 else puno
			v[Vector3i(1, 3, z)] = adorno
		v[Vector3i(0, 4, 2)] = adorno
		v[Vector3i(0, 4, 4)] = adorno
		if es_cristal:
			# Brillos de cristal
			for p in [Vector3i(-2, 4, -6), Vector3i(-1, 4, -7), Vector3i(2, 3, -3), Vector3i(-4, 2, -5)]:
				if v.has(p):
					v[p] = Color(0.92, 1.0, 0.95)
			var grietas := 0
			if estilo.ends_with("1"):
				grietas = 1
			elif estilo.ends_with("2"):
				grietas = 2
			elif estilo.ends_with("3"):
				grietas = 3
			var lineas := [
				[Vector3i(0, 4, -8), Vector3i(1, 4, -7), Vector3i(1, 4, -6), Vector3i(2, 4, -5)],
				[Vector3i(-3, 3, -9), Vector3i(-2, 2, -9), Vector3i(-2, 1, -9), Vector3i(-1, 0, -9), Vector3i(-1, -1, -9)],
				[Vector3i(3, 3, -4), Vector3i(4, 2, -4), Vector3i(4, 1, -5), Vector3i(4, 0, -5), Vector3i(3, 4, -3)],
			]
			for g in grietas:
				for p: Vector3i in lineas[g]:
					v[p] = Color(0.12, 0.25, 0.18)
		return Voxel.malla(v, Vector3(0, 0, 0), TAM_GUANTE))


## Guante martillo (Superhéroes, diseño propio): el guante ES la cabeza de un
## martillo, unida a la muñequera. Sin dedos, sin mango y sin mano que lo
## sujete: un bloque de acero con la cara de golpeo delante (-Z), el canto
## reforzado y runas inventadas que brillan. El dorado, en oro con runas blancas.
static func _guante_trueno(dorado: bool, derecho: bool) -> ArrayMesh:
	var v := {}
	var acero := Color(0.5, 0.53, 0.58) if not dorado else Color(0.95, 0.72, 0.2)
	var canto := Color(0.32, 0.34, 0.38) if not dorado else Color(0.75, 0.5, 0.12)
	var runa := Color(0.55, 0.85, 1.0) * 1.6 if not dorado else Color(1.0, 0.98, 0.9) * 1.6
	var cuero := Color(0.3, 0.2, 0.14)
	# La cabeza del martillo: más ancha que alta, con la cara de golpeo delante
	# (del tamaño de un guante normal: no tapa más la vista).
	Voxel.caja(v, Vector3i(-5, -3, -10), Vector3i(4, 3, -2), acero, 0.05, 71)
	# Cantos biselados
	for x in [-5, 4]:
		for y in [-3, 3]:
			Voxel.quitar(v, Vector3i(x, y, -10), Vector3i(x, y, -2))
	# Cara de golpeo con reborde
	Voxel.pintar(v, Vector3i(-5, -3, -10), Vector3i(4, 3, -10), canto, 0.03)
	Voxel.pintar(v, Vector3i(-3, -1, -10), Vector3i(2, 1, -10), acero.lightened(0.12), 0.02)
	# Bandas de refuerzo alrededor
	for z in [-8, -4]:
		Voxel.pintar(v, Vector3i(-5, -3, z), Vector3i(4, 3, z), canto, 0.02)
	# Runas inventadas: trazos rectos y en ángulo arriba y a los lados.
	var arriba := [Vector3i(-3, 3, -7), Vector3i(-2, 3, -6), Vector3i(-3, 3, -5), Vector3i(0, 3, -7), Vector3i(0, 3, -6),
		Vector3i(0, 3, -5), Vector3i(1, 3, -6), Vector3i(2, 3, -7), Vector3i(3, 3, -6), Vector3i(2, 3, -5)]
	for p: Vector3i in arriba:
		v[p] = runa
	for x in [-5, 4]:
		for p: Vector3i in [Vector3i(x, 1, -7), Vector3i(x, 0, -6), Vector3i(x, -1, -7), Vector3i(x, 1, -5), Vector3i(x, -1, -5)]:
			v[p] = runa
	# Cuello que une la cabeza a la muñequera, atado con tiras de cuero.
	Voxel.caja(v, Vector3i(-3, -2, -1), Vector3i(2, 2, -1), canto, 0.02)
	Voxel.caja(v, Vector3i(-3, -3, 0), Vector3i(3, 3, 5), cuero, 0.03, 73)
	for z in [1, 4]:
		Voxel.pintar(v, Vector3i(-3, -3, z), Vector3i(3, 3, z), canto.lightened(0.2), 0.0)
	v[Vector3i(0, 4, 2)] = runa
	if not derecho:
		# El izquierdo, con las runas del lado de dentro cambiadas (espejo).
		var r := {}
		for p: Vector3i in v:
			r[Vector3i(-1 - p.x, p.y, p.z)] = v[p]
		v = r
	return Voxel.malla(v, Vector3(0, 0, 0), TAM_GUANTE)


## Guante de portero de primera persona: mano abierta con los cinco dedos,
## mirando a -Z con el dorso arriba. Palma de látex gris y dorso de color.
static func _guante_portero(dorado: bool, derecho: bool) -> ArrayMesh:
	var v := {}
	var dorso := Color(0.55, 0.88, 0.2) if not dorado else Color(0.95, 0.72, 0.2)
	var palma := Color(0.32, 0.33, 0.35) if not dorado else Color(0.75, 0.5, 0.12)
	var franja := Color(0.1, 0.1, 0.12) if not dorado else Color(1.0, 0.95, 0.7)
	# Palma (ancha y plana)
	Voxel.caja(v, Vector3i(-5, -1, -7), Vector3i(5, 2, -1), dorso, 0.03, 61)
	Voxel.pintar(v, Vector3i(-5, -1, -7), Vector3i(5, -1, -1), palma, 0.03)
	# Cuatro dedos, los del centro más largos
	var dedos := [[-5, -4, 5], [-2, -1, 7], [1, 2, 6], [4, 5, 4]]
	if not derecho:
		dedos = [[-5, -4, 4], [-2, -1, 6], [1, 2, 7], [4, 5, 5]]
	for d in dedos:
		Voxel.caja(v, Vector3i(d[0], -1, -7 - d[2]), Vector3i(d[1], 1, -8), dorso, 0.03, 63)
		Voxel.pintar(v, Vector3i(d[0], -1, -7 - d[2]), Vector3i(d[1], -1, -8), palma, 0.03)
		# Franja de refuerzo en cada dedo
		Voxel.pintar(v, Vector3i(d[0], 1, -9), Vector3i(d[1], 1, -9), franja, 0.0)
	# Pulgar, abierto hacia el lado interior
	var xi := -6 if derecho else 6
	var xo := -7 if derecho else 7
	Voxel.caja(v, Vector3i(mini(xi, xo), -1, -6), Vector3i(maxi(xi, xo), 1, -3), dorso, 0.03, 65)
	Voxel.caja(v, Vector3i(xo, -1, -8), Vector3i(xo, 0, -6), dorso, 0.03, 66)
	# Muñequera con cierre
	Voxel.caja(v, Vector3i(-4, -2, 0), Vector3i(4, 3, 5), franja, 0.02, 67)
	Voxel.pintar(v, Vector3i(-4, 3, 1), Vector3i(4, 3, 3), dorso, 0.02)
	return Voxel.malla(v, Vector3(0, 0, 0), TAM_GUANTE)


## Guante de lana de primera persona: manopla de punto con rayas, pulgar
## aparte y puño de canalé. El dorado, de lana dorada.
static func _guante_lana(dorado: bool, derecho: bool) -> ArrayMesh:
	var v := {}
	var rayas := [Color(0.82, 0.18, 0.22), Color(0.96, 0.94, 0.88), Color(0.2, 0.5, 0.3)]
	if dorado:
		rayas = [Color(0.95, 0.72, 0.2), Color(1.0, 0.92, 0.6), Color(0.82, 0.55, 0.12)]
	for z in range(-10, 0):
		var c: Color = rayas[(int(-z) / 2) % 3]
		for x in range(-5, 5):
			for y in range(-4, 5):
				# Esquinas redondeadas en la punta
				if z <= -9 and (absi(x * 2 + 1) >= 9 or absi(y) >= 4):
					continue
				# Punto: cada vóxel alterna un poco el tono, como la lana
				v[Vector3i(x, y, z)] = c.darkened(0.08) if (x + y + z) % 2 == 0 else c
	# Pulgar hacia el lado interior
	var xp := -6 if derecho else 5
	Voxel.caja(v, Vector3i(xp, -3, -6), Vector3i(xp, 1, -2), rayas[0], 0.04)
	# Puño de canalé
	for z in range(0, 4):
		for x in range(-4, 4):
			for y in range(-3, 4):
				v[Vector3i(x, y, z)] = rayas[1].darkened(0.12) if x % 2 == 0 else rayas[1]
	# Pompón de lana en el puño
	Voxel.caja(v, Vector3i(-1, 4, 1), Vector3i(0, 5, 2), rayas[2].lightened(0.2), 0.05)
	return Voxel.malla(v, Vector3(0, 0, 0), TAM_GUANTE)


## Lana enrollada en el guante (guantes de lana): vueltas alrededor de la
## mano, más cuantas más vueltas (1..5) lleva la carga.
static func lana_guante(vueltas: int) -> ArrayMesh:
	return _guardar("lana_g_%d" % vueltas, func() -> ArrayMesh:
		var v := {}
		var col := Color(0.9, 0.35, 0.45)
		for n in vueltas:
			var z := -3 - n
			for k in 28:
				var a := k * TAU / 28.0
				var p := Vector3i(int(round(cos(a) * 6.0)), int(round(sin(a) * 5.2)), z)
				v[p] = col.lightened(0.2) if (k + n * 3) % 7 == 0 else col.darkened(0.05 * (n % 2))
		return Voxel.malla(v, Vector3.ZERO, TAM_GUANTE))


## Puño desnudo (sin guante), mirando a -Z: cuando se rompe el de cristal.
static func puno_fp(aspecto: Dictionary, derecho: bool) -> ArrayMesh:
	return _guardar("pfp_%d_%s" % [aspecto.hash(), derecho], func() -> ArrayMesh:
		var v := {}
		var piel: Color = aspecto.piel
		Voxel.caja(v, Vector3i(-3, -3, -7), Vector3i(3, 3, 0), piel, 0.03, 43)
		# Dedos doblados: rayas más oscuras entre ellos y nudillos claros.
		for x in [-2, 0, 2]:
			for y in range(-3, 4):
				v[Vector3i(x, y, -7)] = piel.darkened(0.12)
		Voxel.pintar(v, Vector3i(-3, 3, -7), Vector3i(3, 3, -5), piel.lightened(0.08), 0.02)
		# Algún corte de los cristales
		v[Vector3i(1, 3, -6)] = Color(0.75, 0.15, 0.12)
		v[Vector3i(-2, 3, -4)] = Color(0.75, 0.15, 0.12)
		var xi := -4 if derecho else 4
		Voxel.caja(v, Vector3i(xi, -2, -6), Vector3i(xi, 0, -2), piel.darkened(0.06), 0.02, 44)
		return Voxel.malla(v, Vector3.ZERO, TAM_GUANTE))


## Antebrazo del jugador (manga de la skin) detrás del guante.
static func antebrazo_fp(aspecto: Dictionary) -> ArrayMesh:
	return _guardar("afp_%d" % aspecto.hash(), func() -> ArrayMesh:
		var v := {}
		var piel: Color = aspecto.piel
		var manga: Color = aspecto.get("color_manga", aspecto.camiseta)
		var larga: bool = aspecto.get("manga", "corta") == "larga"
		Voxel.caja(v, Vector3i(-2, -2, 6), Vector3i(2, 2, 26), piel, 0.02, 41)
		if larga:
			Voxel.pintar(v, Vector3i(-2, -2, 11), Vector3i(2, 2, 26), manga, 0.03)
			Voxel.caja(v, Vector3i(-3, -3, 11), Vector3i(3, 3, 12), manga.darkened(0.12), 0.02)
		return Voxel.malla(v, Vector3.ZERO, TAM_GUANTE))


static func botella(rota: bool = false) -> ArrayMesh:
	return _guardar("botella_%s" % rota, func() -> ArrayMesh:
		var v := {}
		var verde := Color(0.25, 0.55, 0.3)
		if rota:
			Voxel.caja(v, Vector3i(-1, 0, -1), Vector3i(1, 3, 1), verde, 0.06, 3)
			for p in [Vector3i(-1, 4, -1), Vector3i(1, 5, 0), Vector3i(0, 4, 1), Vector3i(1, 4, 1)]:
				v[p] = verde.lightened(0.2)
		else:
			Voxel.caja(v, Vector3i(-1, 0, -1), Vector3i(1, 2, 1), verde, 0.05, 3)
			Voxel.caja(v, Vector3i(-2, 3, -2), Vector3i(2, 9, 2), verde, 0.05, 4)
			Voxel.pintar(v, Vector3i(-2, 5, -2), Vector3i(2, 7, -2), Color(0.95, 0.9, 0.7))
			v[Vector3i(-1, 8, -2)] = Color(0.75, 1.0, 0.8)
		return Voxel.malla(v, Vector3(0, 0, 0), TAM_OBJ))


static func bandeja() -> ArrayMesh:
	return _guardar("bandeja", func() -> ArrayMesh:
		var v := {}
		for x in range(-6, 7):
			for z in range(-6, 7):
				if x * x + z * z <= 38:
					v[Vector3i(x, 0, z)] = Voxel.variar(Color(0.78, 0.8, 0.84), Vector3i(x, 0, z), 0.03)
					if x * x + z * z >= 28:
						v[Vector3i(x, 1, z)] = Color(0.65, 0.67, 0.72)
		return Voxel.malla(v, Vector3.ZERO, TAM_OBJ))


static func vaso() -> ArrayMesh:
	return _guardar("vaso", func() -> ArrayMesh:
		var v := {}
		Voxel.caja(v, Vector3i(-1, 0, -1), Vector3i(1, 3, 1), Color(0.8, 0.92, 0.95), 0.03)
		Voxel.pintar(v, Vector3i(-1, 0, -1), Vector3i(1, 2, 1), Color(0.95, 0.7, 0.2))
		v[Vector3i(0, 4, 0)] = Color(1, 1, 0.95)
		return Voxel.malla(v, Vector3(0, 0, 0), TAM_OBJ))


## tipo: mala, buena, muy_buena, recuperacion
static func comida(tipo: String) -> ArrayMesh:
	return _guardar("comida_" + tipo, func() -> ArrayMesh:
		var v := {}
		match tipo:
			"mala":  # bocadillo
				Voxel.caja(v, Vector3i(-4, 0, -2), Vector3i(4, 1, 2), Color(0.85, 0.62, 0.32), 0.05)
				Voxel.caja(v, Vector3i(-4, 2, -2), Vector3i(4, 2, 2), Color(0.85, 0.3, 0.3), 0.04)
				Voxel.caja(v, Vector3i(-4, 3, -2), Vector3i(4, 4, 2), Color(0.9, 0.68, 0.36), 0.05)
			"buena":  # porción de pizza
				for z in range(0, 8):
					for x in range(-z / 2, z / 2 + 1):
						v[Vector3i(x, 0, z)] = Color(0.95, 0.8, 0.35)
						if z < 7:
							v[Vector3i(x, 1, z)] = Color(0.9, 0.3, 0.2) if (x + z) % 3 == 0 else Color(0.98, 0.88, 0.45)
				for x in range(-4, 5):
					v[Vector3i(x, 1, 8)] = Color(0.8, 0.55, 0.25)
			"muy_buena":  # tarta
				Voxel.caja(v, Vector3i(-4, 0, -4), Vector3i(4, 3, 4), Color(0.98, 0.9, 0.8), 0.03)
				Voxel.pintar(v, Vector3i(-4, 2, -4), Vector3i(4, 2, 4), Color(0.9, 0.35, 0.5))
				Voxel.caja(v, Vector3i(-4, 4, -4), Vector3i(4, 4, 4), Color(1.0, 0.95, 0.95), 0.02)
				Voxel.caja(v, Vector3i(0, 5, 0), Vector3i(0, 6, 0), Color(0.95, 0.15, 0.2), 0.0)
			_:  # recuperación: plato de lentejas
				Voxel.caja(v, Vector3i(-4, 0, -4), Vector3i(4, 0, 4), Color(0.95, 0.95, 0.95), 0.02)
				Voxel.caja(v, Vector3i(-3, 1, -3), Vector3i(3, 1, 3), Color(0.55, 0.35, 0.2), 0.08)
		return Voxel.malla(v, Vector3(0, 0, 0), TAM_OBJ * 0.8))


static func moneda() -> ArrayMesh:
	return _guardar("moneda", func() -> ArrayMesh:
		var v := {}
		for x in range(-2, 3):
			for y in range(-2, 3):
				if x * x + y * y <= 5:
					v[Vector3i(x, y, 0)] = Color(1.0, 0.8, 0.2) if x * x + y * y < 4 else Color(0.85, 0.6, 0.1)
		return Voxel.malla(v, Vector3.ZERO, TAM_OBJ * 0.6))


static func estrella() -> ArrayMesh:
	return _guardar("estrella", func() -> ArrayMesh:
		var v := {}
		var c := Color(1.0, 0.92, 0.3)
		for p in [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 2, 0), Vector3i(2, 0, 0), Vector3i(-2, 0, 0), Vector3i(1, -2, 0), Vector3i(-1, -2, 0)]:
			v[p] = c
		return Voxel.malla(v, Vector3(0.5, 0.5, 0.5), TAM_OBJ * 0.7))


static func cubito(col: Color) -> ArrayMesh:
	return _guardar("cubito_%s" % col.to_html(), func() -> ArrayMesh:
		var v := {Vector3i.ZERO: col}
		return Voxel.malla(v, Vector3(0.5, 0.5, 0.5), 1.0))


# ---------------------------------------------------------------------
#  Objetos que se pueden romper a golpes
# ---------------------------------------------------------------------

static func bolsa_basura(semilla: int) -> ArrayMesh:
	return _guardar("bolsa_%d" % (semilla % 3), func() -> ArrayMesh:
		var v := {}
		var col: Color = [Color(0.12, 0.12, 0.14), Color(0.15, 0.22, 0.16), Color(0.2, 0.2, 0.3)][semilla % 3]
		for y in range(0, 12):
			var r := 5.0 - absf(y - 4.5) * 0.45 if y < 10 else 1.5
			for x in range(-6, 7):
				for z in range(-6, 7):
					if Vector2(x, z).length() <= r:
						v[Vector3i(x, y, z)] = Voxel.variar(col, Vector3i(x, y, z), 0.06, semilla)
		Voxel.caja(v, Vector3i(-1, 12, -1), Vector3i(1, 13, 1), col.lightened(0.15), 0.02)
		return Voxel.malla(v, Vector3.ZERO, TAM_OBJ * 1.6))


static func caja_carton(semilla: int) -> ArrayMesh:
	return _guardar("caja_%d" % (semilla % 2), func() -> ArrayMesh:
		var v := {}
		var col := Color(0.72, 0.55, 0.32)
		Voxel.caja(v, Vector3i(-6, 0, -5), Vector3i(6, 9, 5), col, 0.05, semilla)
		Voxel.pintar(v, Vector3i(-1, 9, -5), Vector3i(1, 9, 5), Color(0.85, 0.8, 0.6))
		Voxel.pintar(v, Vector3i(-6, 3, -5), Vector3i(6, 3, -5), col.darkened(0.2))
		if semilla % 2 == 1:
			Voxel.caja(v, Vector3i(-5, 10, -4), Vector3i(5, 15, 4), col.lightened(0.05), 0.05, semilla + 1)
		return Voxel.malla(v, Vector3.ZERO, TAM_OBJ * 1.6))


## Objeto especial escondido: una caja de madera con herrajes dorados.
static func caja_escondida() -> ArrayMesh:
	return _guardar("caja_escondida", func() -> ArrayMesh:
		var v := {}
		var madera := Color(0.5, 0.3, 0.15)
		var oro := Color(1.0, 0.8, 0.25)
		Voxel.caja(v, Vector3i(-7, 0, -5), Vector3i(7, 8, 5), madera, 0.06)
		Voxel.caja(v, Vector3i(-7, 9, -5), Vector3i(7, 11, 5), madera.lightened(0.1), 0.05)
		for x in [-7, 7]:
			Voxel.pintar(v, Vector3i(x, 0, -5), Vector3i(x, 11, 5), oro, 0.02)
		Voxel.pintar(v, Vector3i(-7, 8, -5), Vector3i(7, 8, -5), oro, 0.02)
		Voxel.caja(v, Vector3i(-1, 6, -6), Vector3i(1, 9, -6), oro, 0.0)
		return Voxel.malla(v, Vector3.ZERO, TAM_OBJ * 1.6))


# ---------------------------------------------------------------------
#  Obras: lo que cae de arriba
# ---------------------------------------------------------------------

## tipo: ladrillos, cubo, saco, tablon
static func objeto_obra(tipo: String) -> ArrayMesh:
	return _guardar("obra_" + tipo, func() -> ArrayMesh:
		var v := {}
		match tipo:
			"ladrillos":
				var rojo := Color(0.72, 0.32, 0.22)
				for fila in 3:
					for k in 2:
						var x0 := -5 + k * 5 + (2 if fila % 2 == 1 else 0) - 1
						Voxel.caja(v, Vector3i(x0, fila * 2, -2), Vector3i(x0 + 4, fila * 2 + 1, 2), rojo, 0.08, fila * 3 + k)
				Voxel.pintar(v, Vector3i(-6, 1, -2), Vector3i(6, 1, 2), Color(0.8, 0.78, 0.72), 0.03)
				Voxel.pintar(v, Vector3i(-6, 3, -2), Vector3i(6, 3, 2), Color(0.8, 0.78, 0.72), 0.03)
			"cubo":
				var blanco := Color(0.92, 0.92, 0.9)
				for y in 8:
					for x in range(-3, 4):
						for z in range(-3, 4):
							var d := x * x + z * z
							if d <= 10 and (d >= 6 or y == 0):
								v[Vector3i(x, y, z)] = Voxel.variar(blanco, Vector3i(x, y, z), 0.03)
				for x in range(-2, 3):
					for z in range(-2, 3):
						if x * x + z * z <= 5:
							v[Vector3i(x, 6, z)] = Color(0.3, 0.55, 0.85)
				Voxel.pintar(v, Vector3i(-3, 3, -3), Vector3i(3, 4, 3), Color(0.95, 0.6, 0.15))
				for x in range(-3, 4):
					v[Vector3i(x, 9 - absi(x) / 2, 0)] = Color(0.25, 0.25, 0.27)
			"saco":
				var papel := Color(0.78, 0.68, 0.5)
				Voxel.caja(v, Vector3i(-5, 0, -3), Vector3i(5, 3, 3), papel, 0.06, 7)
				Voxel.caja(v, Vector3i(-4, 4, -2), Vector3i(4, 4, 2), papel.darkened(0.05), 0.06, 8)
				Voxel.pintar(v, Vector3i(-2, 1, -3), Vector3i(2, 3, -3), Color(0.25, 0.4, 0.7))
			_:  # tablon
				var madera := Color(0.7, 0.52, 0.3)
				Voxel.caja(v, Vector3i(-10, 0, -2), Vector3i(10, 1, 2), madera, 0.08, 9)
				for x in [-8, 8]:
					v[Vector3i(x, 2, 0)] = Color(0.5, 0.5, 0.52)
		return Voxel.malla(v, Vector3(0, 0, 0), TAM_OBJ))


## Herramientas que llevan en la mano los matones de Obras. El origen es el
## punto por donde se agarran; el mango va a lo largo de +Y.
static func herramienta(tipo: String) -> ArrayMesh:
	return _guardar("herr_" + tipo, func() -> ArrayMesh:
		var v := {}
		var metal := Color(0.55, 0.57, 0.6)
		var madera := Color(0.62, 0.44, 0.25)
		match tipo:
			"martillo":
				Voxel.caja(v, Vector3i(-1, -4, -1), Vector3i(0, 10, 0), madera, 0.06, 1)
				Voxel.pintar(v, Vector3i(-1, -4, -1), Vector3i(0, 0, 0), Color(0.15, 0.15, 0.17))
				Voxel.caja(v, Vector3i(-2, 11, -4), Vector3i(1, 13, 4), metal, 0.05, 2)
				Voxel.caja(v, Vector3i(-1, 10, 5), Vector3i(0, 11, 6), metal.darkened(0.1), 0.0)
				Voxel.caja(v, Vector3i(-2, 11, -5), Vector3i(1, 13, -5), metal.lightened(0.2), 0.0)
			"taladro":
				var amarillo := Color(0.95, 0.75, 0.1)
				var negro := Color(0.12, 0.12, 0.14)
				Voxel.caja(v, Vector3i(-1, -3, -1), Vector3i(1, 3, 1), negro, 0.04, 3)
				Voxel.caja(v, Vector3i(-2, 4, -3), Vector3i(2, 8, 7), amarillo, 0.04, 4)
				Voxel.pintar(v, Vector3i(-2, 4, 4), Vector3i(2, 8, 7), negro, 0.02)
				Voxel.caja(v, Vector3i(-2, -5, -2), Vector3i(2, -4, 2), negro, 0.02)
				Voxel.caja(v, Vector3i(-1, 5, -6), Vector3i(1, 7, -4), metal.darkened(0.2), 0.0)
				Voxel.caja(v, Vector3i(0, 6, -13), Vector3i(0, 6, -7), metal.lightened(0.2), 0.0)
				v[Vector3i(1, 2, -2)] = Color(0.9, 0.2, 0.15)
			"senal":
				var gris := Color(0.6, 0.62, 0.66)
				Voxel.caja(v, Vector3i(-1, -10, -1), Vector3i(0, 26, 0), gris, 0.04, 5)
				# Triángulo de obras: borde rojo, fondo amarillo y un obrero negro.
				for y in range(0, 17):
					var media := 9 - y / 2
					for x in range(-media, media + 1):
						var borde := y < 2 or absi(x) >= media - 1
						v[Vector3i(x, 27 + y, -2)] = Color(0.85, 0.1, 0.1) if borde else Color(0.98, 0.82, 0.15)
				for q in [Vector3i(0, 37, -3), Vector3i(0, 35, -3), Vector3i(0, 34, -3), Vector3i(-1, 33, -3), Vector3i(1, 33, -3), Vector3i(-1, 31, -3), Vector3i(2, 32, -3), Vector3i(1, 31, -3), Vector3i(3, 31, -3), Vector3i(-2, 30, -3), Vector3i(-3, 30, -3)]:
					v[q] = Color(0.08, 0.08, 0.08)
			"carretilla":
				var cuba := Color(0.25, 0.55, 0.35)
				for z in range(-26, -4):
					var prof := 7 if z > -22 else 7 - (-22 - z)
					for x in range(-7, 8):
						for y in range(7 - maxi(prof, 1), 9):
							var lateral := absi(x) == 7 or z == -5 or z == -25 or y == 7 - maxi(prof, 1)
							if lateral:
								v[Vector3i(x, y, z)] = Voxel.variar(cuba, Vector3i(x, y, z), 0.05)
				# Ladrillos dentro
				for z in range(-20, -7, 4):
					for x in [-5, 0]:
						Voxel.caja(v, Vector3i(x, 6, z), Vector3i(x + 4, 7, z + 2), Color(0.72, 0.32, 0.22), 0.08, z + x)
				# Rueda delante, patas y mangos
				Voxel.caja(v, Vector3i(-1, -3, -31), Vector3i(1, 3, -27), Color(0.12, 0.12, 0.12), 0.03)
				Voxel.caja(v, Vector3i(-1, -1, -30), Vector3i(1, 1, -28), metal, 0.0)
				for x in [-6, 6]:
					Voxel.caja(v, Vector3i(x, 0, -24), Vector3i(x, 6, -24), metal, 0.0)
					Voxel.caja(v, Vector3i(x, 1, -8), Vector3i(x, 6, -8), metal, 0.0)
					Voxel.caja(v, Vector3i(x, 5, -6), Vector3i(x, 6, 4), madera, 0.03)
			_:  # ladrillo suelto
				Voxel.caja(v, Vector3i(-3, -1, -2), Vector3i(3, 1, 2), Color(0.72, 0.32, 0.22), 0.08, 11)
				for x in [-1, 1]:
					v[Vector3i(x, 1, 0)] = Color(0.55, 0.22, 0.15)
		return Voxel.malla(v, Vector3(0.5, 0, 0.5), TAM_OBJ))


## Bola de demolición (1 m) con su argolla. Escala 1/16 m.
static func bola_demolicion() -> ArrayMesh:
	return _guardar("bola_demolicion", func() -> ArrayMesh:
		var v := {}
		var metal := Color(0.22, 0.22, 0.24)
		for x in range(-8, 8):
			for y in range(-8, 8):
				for z in range(-8, 8):
					var d := (x + 0.5) * (x + 0.5) + (y + 0.5) * (y + 0.5) + (z + 0.5) * (z + 0.5)
					if d <= 64.0:
						v[Vector3i(x, y, z)] = Voxel.variar(metal, Vector3i(x, y, z), 0.06)
		for y in range(8, 12):
			for x in [-2, 1]:
				v[Vector3i(x, y, 0)] = Color(0.45, 0.45, 0.48)
		for x in range(-2, 2):
			v[Vector3i(x, 12, 0)] = Color(0.45, 0.45, 0.48)
		return Voxel.malla(v, Vector3(0, 0, 0), Voxel.TAM))


## Puerta metálica de la base de la grúa (1,8 × 2,4 m), con ventanuco y
## franjas de peligro. Escala 1/16 m; el origen abajo en el centro.
static func puerta_grua() -> ArrayMesh:
	return _guardar("puerta_grua", func() -> ArrayMesh:
		var v := {}
		var chapa := Color(0.4, 0.45, 0.5)
		Voxel.caja(v, Vector3i(-14, 0, -1), Vector3i(14, 37, 0), chapa, 0.05, 31)
		for y in [8, 20, 31]:
			Voxel.pintar(v, Vector3i(-14, y, -1), Vector3i(14, y, -1), chapa.darkened(0.25))
		Voxel.caja(v, Vector3i(-6, 24, -1), Vector3i(5, 29, -1), Color(0.1, 0.12, 0.16), 0.0)
		for x in range(-14, 15):
			var franja := ((x + 20) / 3) % 2 == 0
			for y in range(1, 5):
				v[Vector3i(x, y, -1)] = Color(0.95, 0.75, 0.1) if franja else Color(0.08, 0.08, 0.08)
		Voxel.caja(v, Vector3i(9, 15, -2), Vector3i(11, 16, -2), Color(0.75, 0.75, 0.78), 0.0)
		return Voxel.malla(v, Vector3(0, 0, 0), Voxel.TAM))


## Cosas de Playa ([DOC] capítulo 3 provisional). Escala 1/32 m; las que se
## cogen tienen el mango en el origen, a lo largo de +Y.
static func playa(tipo: String) -> ArrayMesh:
	return _guardar("playa_" + tipo, func() -> ArrayMesh:
		var v := {}
		var madera := Color(0.7, 0.5, 0.3)
		var metal := Color(0.7, 0.72, 0.76)
		match tipo:
			"tabla_surf":
				# Plana en XY (canto hacia Z), punta arriba, quilla detrás abajo.
				for y in range(-28, 29):
					var u := float(y + 28) / 56.0
					var media := int(round(8.0 * sqrt(maxf(1.0 - pow(absf(u - 0.42) / 0.58, 2.2), 0.0))))
					for x in range(-media, media + 1):
						var c := Color(0.96, 0.95, 0.9)
						if absi(x) <= 1:
							c = Color(0.1, 0.6, 0.65)
						elif absi(x) == media:
							c = Color(0.95, 0.4, 0.2)
						v[Vector3i(x, y, 0)] = Voxel.variar(c, Vector3i(x, y, 0), 0.03)
						v[Vector3i(x, y, 1)] = Voxel.variar(c.darkened(0.08), Vector3i(x, y, 1), 0.03)
				Voxel.caja(v, Vector3i(0, -24, 2), Vector3i(0, -19, 4), Color(0.2, 0.2, 0.22), 0.0)
			"pala":
				Voxel.caja(v, Vector3i(-1, -4, 0), Vector3i(0, 4, 0), Color(0.2, 0.2, 0.25), 0.03, 7)
				for y in range(5, 20):
					for x in range(-7, 7):
						var dx := (x + 0.5) / 6.5
						var dy := (y - 12.0) / 7.5
						if dx * dx + dy * dy <= 1.0:
							var borde := dx * dx + dy * dy > 0.78
							v[Vector3i(x, y, 0)] = Voxel.variar(Color(0.9, 0.2, 0.25) if borde else madera, Vector3i(x, y, 0), 0.04)
			"bola_helado":
				for x in range(-3, 4):
					for y in range(-3, 4):
						for z in range(-3, 4):
							if x * x + y * y + z * z <= 10:
								var c := Color(1.0, 0.72, 0.8) if y < 1 else Color(0.98, 0.94, 0.88)
								if (x + y * 3 + z * 5) % 7 == 0:
									c = Color(0.85, 0.25, 0.35)
								v[Vector3i(x, y, z)] = c
			"nevera":
				Voxel.caja(v, Vector3i(-6, -4, -4), Vector3i(6, 4, 4), Color(0.95, 0.96, 0.98), 0.02, 9)
				Voxel.caja(v, Vector3i(-6, 5, -4), Vector3i(6, 6, 4), Color(0.2, 0.45, 0.85), 0.02)
				Voxel.pintar(v, Vector3i(-6, -1, -4), Vector3i(6, 0, -4), Color(0.2, 0.45, 0.85))
				for x in [-5, 5]:
					Voxel.caja(v, Vector3i(x, 7, 0), Vector3i(x, 9, 0), Color(0.3, 0.3, 0.32), 0.0)
				Voxel.caja(v, Vector3i(-5, 9, 0), Vector3i(5, 9, 0), Color(0.3, 0.3, 0.32), 0.0)
			"cana":
				Voxel.caja(v, Vector3i(-1, -6, -1), Vector3i(0, 4, 0), Color(0.75, 0.6, 0.42), 0.06, 11)
				Voxel.caja(v, Vector3i(0, 5, 0), Vector3i(0, 46, 0), Color(0.15, 0.18, 0.2), 0.02)
				Voxel.caja(v, Vector3i(1, 5, -2), Vector3i(3, 8, 1), metal, 0.03)
				for y in [14, 24, 34, 43]:
					v[Vector3i(-1, y, 0)] = metal
			"anzuelo":
				Voxel.caja(v, Vector3i(0, 0, 0), Vector3i(0, 5, 0), metal, 0.0)
				for q in [Vector3i(1, -1, 0), Vector3i(2, 0, 0), Vector3i(2, 1, 0), Vector3i(-1, 5, 0), Vector3i(1, 5, 0)]:
					v[q] = metal
				Voxel.caja(v, Vector3i(-1, 6, -1), Vector3i(1, 7, 1), Color(0.9, 0.15, 0.15), 0.0)
			"garfio":
				# Manguito de cuero y el gancho hacia delante (-Z), colgando (-Y).
				Voxel.caja(v, Vector3i(-2, -3, -2), Vector3i(1, 1, 1), Color(0.35, 0.2, 0.1), 0.05, 13)
				Voxel.caja(v, Vector3i(-1, -8, -1), Vector3i(0, -4, 0), metal, 0.02)
				for q in [Vector3i(-1, -9, -1), Vector3i(-1, -10, -2), Vector3i(-1, -10, -3), Vector3i(-1, -9, -4), Vector3i(-1, -8, -4), Vector3i(-1, -7, -3)]:
					v[q] = metal.lightened(0.1)
			"pata_palo":
				for y in range(-10, 1):
					var g := 1 if y > -8 else 0
					Voxel.caja(v, Vector3i(-1 - g, y, -1 - g), Vector3i(g, y, g), Voxel.variar(madera.darkened(0.1), Vector3i(0, y, 0), 0.06), 0.0)
				Voxel.caja(v, Vector3i(-2, 0, -2), Vector3i(1, 1, 1), madera.darkened(0.3), 0.02)
			"loro":
				var verde := Color(0.15, 0.7, 0.25)
				Voxel.caja(v, Vector3i(-2, 0, -2), Vector3i(1, 5, 2), verde, 0.05, 17)
				Voxel.caja(v, Vector3i(-2, 6, -3), Vector3i(1, 9, 0), verde.lightened(0.1), 0.04)
				Voxel.caja(v, Vector3i(-1, 6, -5), Vector3i(0, 7, -4), Color(0.98, 0.8, 0.15), 0.0)
				v[Vector3i(-1, 5, -5)] = Color(0.2, 0.2, 0.2)
				for x in [-2, 1]:
					v[Vector3i(x, 8, -3)] = Color(1, 1, 1)
					v[Vector3i(x, 8, -2)] = Color(0.05, 0.05, 0.05)
				Voxel.caja(v, Vector3i(-1, -6, 2), Vector3i(0, -1, 3), Color(0.9, 0.15, 0.12), 0.04)
				Voxel.caja(v, Vector3i(-1, -8, 3), Vector3i(0, -7, 3), Color(0.15, 0.35, 0.9), 0.0)
				Voxel.pintar(v, Vector3i(-2, 1, -2), Vector3i(1, 3, -2), Color(0.95, 0.85, 0.2))
				for x in [-1, 0]:
					v[Vector3i(x, -1, -1)] = Color(0.4, 0.4, 0.42)
			"ala_loro":
				# Origen en el hombro del ala; se extiende hacia +X.
				for x in range(0, 9):
					for z in range(-2, 3 + x / 3):
						var c := Color(0.9, 0.15, 0.12) if x > 2 else Color(0.15, 0.7, 0.25)
						if x > 6:
							c = Color(0.15, 0.35, 0.9)
						v[Vector3i(x, 0, z)] = Voxel.variar(c, Vector3i(x, 0, z), 0.04)
		return Voxel.malla(v, Vector3(0.5, 0, 0.5), TAM_OBJ))


## Objetos del Futbolero: pizarra de tácticas, tarjetas, banderín, cojín.
static func futbol(tipo: String) -> ArrayMesh:
	return _guardar("futbol_" + tipo, func() -> ArrayMesh:
		var v := {}
		var blanco := Color(0.96, 0.96, 0.94)
		match tipo:
			"pizarra":
				# Plana en XY, la cara dibujada mira a -Z (hacia el rival).
				var verde := Color(0.2, 0.55, 0.28)
				var marco := Color(0.55, 0.55, 0.58)
				for x in range(-11, 12):
					for y in range(-15, 16):
						var borde := absi(x) == 11 or absi(y) == 15
						var c := marco if borde else verde
						if not borde:
							if absi(x) == 9 or absi(y) == 13 or y == 0 or (absi(y) == 9 and absi(x) <= 5) or (absi(y) >= 9 and absi(x) == 5):
								c = blanco
							elif Vector2(x, y).length() > 2.5 and Vector2(x, y).length() < 3.6:
								c = blanco
						v[Vector3i(x, y, 0)] = Voxel.variar(c, Vector3i(x, y, 0), 0.02)
						v[Vector3i(x, y, 1)] = marco.darkened(0.2)
				# Fichas: rojas arriba, azules abajo.
				for q in [Vector2i(-5, 10), Vector2i(4, 10), Vector2i(-6, 5), Vector2i(0, 4), Vector2i(6, 5), Vector2i(-2, 1)]:
					Voxel.caja(v, Vector3i(q.x, q.y, -1), Vector3i(q.x + 1, q.y + 1, -1), Color(0.9, 0.15, 0.15), 0.0)
				for q in [Vector2i(-4, -10), Vector2i(3, -10), Vector2i(-7, -5), Vector2i(0, -4), Vector2i(6, -6), Vector2i(2, -2)]:
					Voxel.caja(v, Vector3i(q.x, q.y, -1), Vector3i(q.x + 1, q.y + 1, -1), Color(0.15, 0.3, 0.9), 0.0)
			"tarjeta_amarilla", "tarjeta_roja":
				var c := Color(1.0, 0.85, 0.1) if tipo == "tarjeta_amarilla" else Color(0.9, 0.1, 0.12)
				Voxel.caja(v, Vector3i(-3, -4, 0), Vector3i(2, 4, 0), c, 0.02)
			"banderin":
				Voxel.caja(v, Vector3i(0, -8, 0), Vector3i(0, 22, 0), Color(0.15, 0.15, 0.17), 0.02)
				for y in range(13, 23):
					for x in range(1, 11):
						var c := Color(1.0, 0.85, 0.1) if (x / 3 + y / 3) % 2 == 0 else Color(0.95, 0.2, 0.15)
						v[Vector3i(x, y, 0)] = c
			"cojin":
				Voxel.caja(v, Vector3i(-6, -2, -5), Vector3i(5, 1, 4), Color(0.75, 0.12, 0.15), 0.04)
				Voxel.pintar(v, Vector3i(-6, 1, -5), Vector3i(5, 1, 4), Color(0.85, 0.2, 0.22), 0.03)
				for q in [Vector3i(-6, -2, -5), Vector3i(5, -2, -5), Vector3i(-6, -2, 4), Vector3i(5, -2, 4)]:
					v[q] = Color(0.95, 0.8, 0.3)
			"silbato":
				Voxel.caja(v, Vector3i(-1, -1, -2), Vector3i(1, 1, 2), Color(0.8, 0.8, 0.84), 0.02)
		return Voxel.malla(v, Vector3(0.5, 0, 0.5), TAM_OBJ))


## Objetos de Jubilados ([DOC] capítulo 5 provisional). Los de mano tienen el
## mango a lo largo de +Y, como las herramientas.
## Objetos de Cayetano ([DOC] capítulo 6 provisional).
## Objetos de Superhéroes ([DOC] capítulo 8 provisional). Las piezas de la
## armadura van en la medida de los personajes (1/16 m) y en el espacio de su
## articulación: casco (cabeza), peto (torso) y hombreras (hombro).
static func superheroes(tipo: String) -> ArrayMesh:
	return _guardar("super_" + tipo, func() -> ArrayMesh:
		var v := {}
		var tam := TAM_OBJ
		var pivote := Vector3.ZERO
		var oro := Color(0.95, 0.74, 0.22)
		var w := ModelosPersonajes.ancho_torso(Aspectos.de("morado"))
		match tipo:
			"cinta":
				# Bola de cinta pegajosa gris con la punta suelta.
				for x in range(-3, 4):
					for y in range(-3, 4):
						for z in range(-3, 4):
							if Vector3(x, y, z).length() <= 3.3:
								v[Vector3i(x, y, z)] = Voxel.variar(Color(0.72, 0.72, 0.7) if (x + y) % 3 != 0 else Color(0.55, 0.56, 0.58), Vector3i(x, y, z), 0.04)
				Voxel.caja(v, Vector3i(3, 0, -1), Vector3i(6, 0, 0), Color(0.8, 0.8, 0.78), 0.0)
			"piedra":
				for x in range(-3, 3):
					for y in range(-2, 3):
						for z in range(-3, 3):
							if Vector3(x + 0.5, y * 1.2, z + 0.5).length() <= 3.2 + sin(x * 1.7 + z) * 0.6:
								v[Vector3i(x, y, z)] = Voxel.variar(Color(0.5, 0.47, 0.44), Vector3i(x, y, z), 0.08)
			"silla_ruedas":
				# Silla de ruedas sencilla: asiento, respaldo, dos ruedas grandes
				# con aro y dos pequeñas delante. Medida de personaje (1/16 m).
				tam = 1.0 / 16.0
				var metal := Color(0.7, 0.72, 0.76)
				var tela := Color(0.18, 0.2, 0.24)
				Voxel.caja(v, Vector3i(-4, 7, -4), Vector3i(3, 7, 3), tela, 0.02)
				Voxel.caja(v, Vector3i(-4, 8, 3), Vector3i(3, 16, 3), tela, 0.02)
				for x in [-5, 4]:
					for y in range(0, 15):
						for z in range(-3, 12):
							var d := Vector2(y - 6.5, z - 3.5).length()
							if d <= 6.5 and d >= 5.6:
								v[Vector3i(x + (-1 if x < 0 else 1), y, z - 3)] = Color(0.12, 0.12, 0.12)
							elif d <= 1.0 or (absi(y - 6) <= 0 and d < 5.6) or (absi(z - 3) <= 0 and d < 5.6):
								v[Vector3i(x + (-1 if x < 0 else 1), y, z - 3)] = metal
					Voxel.caja(v, Vector3i(x, 7, -5), Vector3i(x, 7, 3), metal, 0.0)
					Voxel.caja(v, Vector3i(x, 8, 3), Vector3i(x, 17, 3), metal, 0.0)
					Voxel.caja(v, Vector3i(x, 0, -6), Vector3i(x, 2, -6), Color(0.12, 0.12, 0.12), 0.0)
					Voxel.caja(v, Vector3i(x, 3, -6), Vector3i(x, 6, -6), metal, 0.0)
				Voxel.caja(v, Vector3i(-3, 2, -8), Vector3i(2, 2, -7), metal, 0.0)
			"casco":
				# Casco liso y dorado que tapa la cabeza y deja la cara al aire.
				tam = 1.0 / 16.0
				pivote = Vector3(0, 0, 0.5)
				for x in range(-5, 5):
					for y in range(1, 10):
						for z in range(-4, 5):
							var fuera := x in [-5, 4] or y == 9 or z in [-4, 4]
							var cara := z == -4 and y <= 6 and x >= -3 and x <= 2
							if fuera and not cara:
								v[Vector3i(x, y, z)] = Voxel.variar(oro if y != 6 else oro.darkened(0.2), Vector3i(x, y, z), 0.04)
				Voxel.caja(v, Vector3i(-1, 10, -3), Vector3i(0, 10, 4), oro.lightened(0.2), 0.0)
			"peto":
				tam = 1.0 / 16.0
				pivote = Vector3(0, 0, 0.5)
				for x in range(-w - 1, w + 1):
					for y in range(1, 9):
						v[Vector3i(x, y, -4)] = Voxel.variar(oro, Vector3i(x, y, -4), 0.04)
						v[Vector3i(x, y, 3)] = Voxel.variar(oro.darkened(0.1), Vector3i(x, y, 3), 0.04)
				for y in range(1, 9):
					for z in range(-4, 4):
						v[Vector3i(-w - 1, y, z)] = oro.darkened(0.05)
						v[Vector3i(w, y, z)] = oro.darkened(0.05)
				# Placas marcadas en el pecho y en la tripa
				for x in range(-w, w):
					v[Vector3i(x, 5, -5)] = oro.darkened(0.25)
					v[Vector3i(x, 3, -4)] = oro.darkened(0.2)
				for y in range(1, 9):
					v[Vector3i(-1, y, -5)] = oro.lightened(0.15)
			"hombrera_d", "hombrera_i":
				tam = 1.0 / 16.0
				pivote = Vector3(0.5, 0, 0.5)
				for x in range(-2, 4):
					for y in range(-3, 2):
						for z in range(-3, 4):
							var d := Vector3(x - 0.5, (y + 1) * 1.3, z).length()
							if d <= 3.0 and d >= 2.0 and y >= -3:
								v[Vector3i(x if tipo == "hombrera_d" else 1 - x, y, z)] = Voxel.variar(oro, Vector3i(x, y, z), 0.05)
			"martillo_vuelo":
				# El martillo del trueno cuando vuela: el mismo guante, visto entero.
				return guante_fp("trueno", true)
		return Voxel.malla(v, pivote, tam))


## Objetos de Fantasma (capítulo provisional). La pesa del forzudo y las
## velas van en la medida de los objetos (1/32 m); la mesa camilla de la
## Médium, en la de los personajes (1/16 m).
static func fantasma(tipo: String) -> ArrayMesh:
	return _guardar("fantasma_" + tipo, func() -> ArrayMesh:
		var v := {}
		var tam := TAM_OBJ
		var pivote := Vector3.ZERO
		match tipo:
			"pesa":
				# Pesa de circo: dos bolas negras y la barra (sin letras).
				for s in [-1, 1]:
					for x in range(-4, 5):
						for y in range(-4, 5):
							for z in range(-4, 5):
								if Vector3(x, y, z).length() <= 4.3:
									v[Vector3i(x + s * 9, y, z)] = Voxel.variar(Color(0.12, 0.12, 0.14), Vector3i(x, y, z), 0.05)
				Voxel.caja(v, Vector3i(-6, -1, -1), Vector3i(6, 0, 0), Color(0.6, 0.6, 0.62), 0.0)
			"vela":
				# Vela de cera con su llama (fuego normal: no es magia).
				Voxel.caja(v, Vector3i(-1, 0, -1), Vector3i(1, 9, 1), Color(0.95, 0.92, 0.82), 0.03)
				Voxel.caja(v, Vector3i(0, 10, 0), Vector3i(0, 10, 0), Color(0.15, 0.12, 0.1), 0.0)
				Voxel.caja(v, Vector3i(0, 11, 0), Vector3i(0, 13, 0), Color(1.0, 0.75, 0.25) * 1.6, 0.0)
			"casita":
				# La Casa Encantada en pequeño (para su recuadro): fachada morada,
				# tejado de pizarra en escalones, ventanas y la puerta abierta.
				tam = 1.0 / 26.0
				var pared := Color(0.5, 0.4, 0.56)
				for x in range(-6, 6):
					for y in range(-6, 3):
						for z in range(-2, 2):
							v[Vector3i(x, y, z)] = Voxel.variar(pared, Vector3i(x, y, z), 0.05)
				for k in 5:
					for x in range(-7 + k, 7 - k):
						for z in range(-3, 3):
							v[Vector3i(x, 3 + k, z)] = Voxel.variar(Color(0.22, 0.2, 0.28), Vector3i(x, 3 + k, z), 0.06)
				for x in [-4, -3, 2, 3]:
					for y in [-1, 0]:
						v[Vector3i(x, y, -3)] = Color(0.95, 0.85, 0.45)
				v[Vector3i(-3, 1, -3)] = Color(0.2, 0.3, 0.25)
				for y in range(-6, -2):
					for x in [-1, 0]:
						v[Vector3i(x, y, -3)] = Color(0.08, 0.05, 0.08)
				for y in range(4, 9):
					v[Vector3i(4, y, 0)] = Color(0.3, 0.25, 0.3)
			"silla_enea":
				# Silla de madera con asiento de enea, a medida de personaje
				# (1/16 m): asiento a 7, respaldo de travesaños.
				tam = 1.0 / 16.0
				var madera := Color(0.36, 0.22, 0.12)
				var enea := Color(0.78, 0.66, 0.38)
				for x in range(-4, 4):
					for z in range(-4, 4):
						v[Vector3i(x, 7, z)] = Voxel.variar(enea if (x + z) % 2 == 0 else enea.darkened(0.12), Vector3i(x, 7, z), 0.03)
				for x in [-4, 3]:
					for z in [-4, 3]:
						Voxel.caja(v, Vector3i(x, 0, z), Vector3i(x, 6, z), madera, 0.04)
					Voxel.caja(v, Vector3i(x, 8, 3), Vector3i(x, 17, 3), madera, 0.04)
				for y in [11, 14, 17]:
					Voxel.caja(v, Vector3i(-3, y, 3), Vector3i(2, y, 3), madera.lightened(0.08), 0.03)
			"mesa_camilla":
				# Mesa camilla redonda con faldas de cuadros hasta el suelo y
				# una bola de cristal encima (de adorno: no hace nada).
				tam = 1.0 / 16.0
				for x in range(-9, 10):
					for z in range(-9, 10):
						var d := Vector2(x, z).length()
						if d <= 9.2:
							v[Vector3i(x, 12, z)] = Voxel.variar(Color(0.62, 0.16, 0.2) if (x + z) % 4 < 2 else Color(0.9, 0.86, 0.8), Vector3i(x, 12, z), 0.03)
							if d >= 8.3:
								for y in range(1, 12):
									v[Vector3i(x, y, z)] = Voxel.variar(Color(0.62, 0.16, 0.2) if (x + z + y / 3) % 4 < 2 else Color(0.9, 0.86, 0.8), Vector3i(x, y, z), 0.03)
				for x in range(-2, 2):
					for y in range(13, 17):
						for z in range(-2, 2):
							if Vector3(x + 0.5, y - 14.5, z + 0.5).length() <= 2.1:
								v[Vector3i(x, y, z)] = Color(0.7, 0.8, 0.95)
		return Voxel.malla(v, pivote, tam))


## Barrio final: la jeringa del campeón (líquido verde fosforito, sin marca).
static func jeringa() -> ArrayMesh:
	return _guardar("jeringa", func() -> ArrayMesh:
		var v := {}
		Voxel.caja(v, Vector3i(-1, 0, -1), Vector3i(1, 9, 1), Color(0.85, 0.92, 0.95), 0.02)
		Voxel.caja(v, Vector3i(0, 1, 0), Vector3i(0, 7, 0), Color(0.45, 1.0, 0.3) * 1.4, 0.0)
		Voxel.caja(v, Vector3i(-2, 10, -2), Vector3i(2, 10, 2), Color(0.3, 0.3, 0.34), 0.0)
		Voxel.caja(v, Vector3i(0, 11, 0), Vector3i(0, 13, 0), Color(0.3, 0.3, 0.34), 0.0)
		Voxel.caja(v, Vector3i(0, -4, 0), Vector3i(0, -1, 0), Color(0.75, 0.78, 0.8), 0.0)
		return Voxel.malla(v, Vector3.ZERO, TAM_OBJ))


static func cayetano(tipo: String) -> ArrayMesh:
	return _guardar("cayetano_" + tipo, func() -> ArrayMesh:
		var v := {}
		var tam := TAM_OBJ
		match tipo:
			"raqueta":
				var marco := Color(0.95, 0.95, 0.95)
				Voxel.caja(v, Vector3i(-1, -14, -1), Vector3i(0, -3, 0), Color(0.15, 0.3, 0.6), 0.03)
				Voxel.caja(v, Vector3i(-1, -2, -1), Vector3i(0, 0, 0), marco, 0.0)
				for k in 36:
					var a := k * TAU / 36.0
					v[Vector3i(int(round(cos(a) * 5.5)), 8 + int(round(sin(a) * 8.0)), 0)] = marco
				for y in range(1, 16):
					for x in range(-5, 6):
						if Vector2(x / 5.0, (y - 8) / 7.5).length() < 1.0 and (x % 2 == 0 or y % 2 == 0):
							v[Vector3i(x, y, 0)] = Color(0.85, 0.85, 0.3)
			"botella":
				# Botella enorme de espumoso (sin marca): verde oscuro, etiqueta
				# crema y el tapón de corcho con su papel dorado.
				var verde := Color(0.08, 0.28, 0.14)
				for y in range(-12, 13):
					var r := 4.0 if y < 4 else (4.0 - (y - 4) * 0.4 if y < 9 else 1.6)
					for x in range(-5, 6):
						for z in range(-5, 6):
							if Vector2(x, z).length() <= r:
								v[Vector3i(x, y, z)] = Voxel.variar(verde, Vector3i(x, y, z), 0.04)
				Voxel.pintar(v, Vector3i(-5, -6, -5), Vector3i(5, 0, -3), Color(0.95, 0.9, 0.75))
				Voxel.caja(v, Vector3i(-2, 9, -2), Vector3i(1, 12, 1), Color(0.92, 0.75, 0.3), 0.02)
				Voxel.caja(v, Vector3i(-1, 13, -1), Vector3i(0, 14, 0), Color(0.7, 0.5, 0.3), 0.02)
			"corcho":
				Voxel.caja(v, Vector3i(-1, 0, -1), Vector3i(1, 3, 1), Color(0.75, 0.55, 0.32), 0.05)
				Voxel.caja(v, Vector3i(-2, 4, -2), Vector3i(1, 4, 1), Color(0.92, 0.75, 0.3), 0.02)
			"palo_golf":
				var acero := Color(0.75, 0.76, 0.8)
				Voxel.caja(v, Vector3i(0, 6, 0), Vector3i(0, 14, 0), Color(0.12, 0.12, 0.12), 0.02)
				Voxel.caja(v, Vector3i(0, -18, 0), Vector3i(0, 5, 0), acero, 0.02)
				Voxel.caja(v, Vector3i(0, -21, -1), Vector3i(4, -19, 1), acero.darkened(0.2), 0.03)
			"capa":
				# El capote: magenta por fuera y amarillo por dentro, colgando.
				var rosa := Color(0.88, 0.22, 0.45)
				for y in range(-38, 1):
					var ancho := 8 + int((-y) * 0.25)
					for x in range(-ancho, ancho + 1):
						v[Vector3i(x, y, 0)] = Voxel.variar(rosa if (x + y) % 9 != 0 else rosa.darkened(0.12), Vector3i(x, y, 0), 0.03)
						v[Vector3i(x, y, 1)] = Color(0.95, 0.78, 0.2)
			"billete":
				# Billete inventado: verde, con un óvalo claro y un número.
				var verde := Color(0.42, 0.68, 0.45)
				Voxel.caja(v, Vector3i(-8, 0, -4), Vector3i(7, 0, 3), verde, 0.02)
				Voxel.pintar(v, Vector3i(-8, 0, -4), Vector3i(-7, 0, 3), verde.darkened(0.25))
				Voxel.pintar(v, Vector3i(6, 0, -4), Vector3i(7, 0, 3), verde.darkened(0.25))
				for x in range(-3, 3):
					for z in range(-2, 2):
						if Vector2(x + 0.5, (z + 0.5) * 1.5).length() < 3.0:
							v[Vector3i(x, 0, z)] = Color(0.85, 0.95, 0.85)
				for z in range(-2, 2):
					v[Vector3i(4, 0, z)] = verde.darkened(0.4)
			"toro":
				# Toro bravo, de vóxeles grandes: negro, morrillo alto, cuernos
				# blancos con la punta oscura. Mira a -Z.
				tam = Voxel.TAM
				var negro := Color(0.09, 0.08, 0.08)
				for z in range(-14, 16):
					var alto := 13 + (3 if z < -2 else 0) - (1 if z > 10 else 0)
					for y in range(9, 9 + alto):
						for x in range(-6, 7):
							var rr := Vector2(x / 6.5, (y - 9 - alto * 0.5) / (alto * 0.55)).length()
							if rr <= 1.0:
								v[Vector3i(x, y, z)] = Voxel.variar(negro, Vector3i(x, y, z), 0.05)
				for x in [-4, 4]:
					for z in [-11, 12]:
						Voxel.caja(v, Vector3i(x - 1, 0, z - 1), Vector3i(x + 1, 10, z + 1), negro, 0.04)
						Voxel.caja(v, Vector3i(x - 1, 0, z - 1), Vector3i(x + 1, 1, z + 1), Color(0.25, 0.22, 0.2), 0.0)
				# Cabeza baja, embistiendo
				Voxel.caja(v, Vector3i(-4, 12, -22), Vector3i(3, 20, -14), negro, 0.05)
				Voxel.caja(v, Vector3i(-3, 11, -24), Vector3i(2, 16, -22), Color(0.16, 0.13, 0.12), 0.05)
				v[Vector3i(-2, 15, -25)] = Color(0.05, 0.05, 0.05)
				v[Vector3i(1, 15, -25)] = Color(0.05, 0.05, 0.05)
				for x in [-5, 4]:
					v[Vector3i(x, 17, -18)] = Color(0.9, 0.2, 0.15)
				var marfil := Color(0.95, 0.9, 0.78)
				for sx in [-1, 1]:
					var pts := [Vector3i(4, 20, -18), Vector3i(6, 21, -18), Vector3i(8, 22, -19), Vector3i(9, 23, -21), Vector3i(9, 24, -23), Vector3i(8, 25, -25)]
					for k in pts.size():
						var p: Vector3i = pts[k]
						p.x = p.x * sx - (1 if sx < 0 else 0)
						v[p] = marfil.darkened(0.04 * k) if k < pts.size() - 1 else Color(0.2, 0.15, 0.12)
						v[p + Vector3i(0, -1, 0)] = marfil.darkened(0.08)
				# Rabo
				for k in 10:
					v[Vector3i(0, 20 - k, 16 + (1 if k < 3 else 0))] = negro
				Voxel.caja(v, Vector3i(-1, 9, 16), Vector3i(0, 11, 17), negro.lightened(0.1), 0.0)
		return Voxel.malla(v, Vector3(0.5, 0, 0.5), tam))


static func jubilados(tipo: String) -> ArrayMesh:
	return _guardar("jubilados_" + tipo, func() -> ArrayMesh:
		var v := {}
		var metal := Color(0.75, 0.76, 0.8)
		var madera := Color(0.48, 0.3, 0.16)
		match tipo:
			"dentadura":
				# Herradura de encías rosas con dientes blancos, abierta hacia
				# delante (-Z) para morder. Más grande que una de verdad ([DOC]).
				var encia := Color(0.92, 0.45, 0.5)
				var diente := Color(0.97, 0.96, 0.88)
				for x in range(-9, 10):
					for z in range(-9, 4):
						var r := Vector2(x / 9.0, (z + 2.0) / 7.5).length()
						if r < 0.62 or r > 1.0 or z > 2:
							continue
						var borde := r > 0.86
						for y in range(-7, 8):
							var c: Color
							if absi(y) <= 1:
								continue  # la boca abierta
							if absi(y) >= 5:
								c = encia
							elif borde:
								c = diente if (x + 20) % 3 != 0 else diente.darkened(0.12)
							else:
								continue
							v[Vector3i(x, y, z)] = Voxel.variar(c, Vector3i(x, y, z), 0.03)
						# Paladar de encía
						if not borde:
							v[Vector3i(x, 6, z)] = Voxel.variar(encia.darkened(0.1), Vector3i(x, 6, z), 0.03)
							v[Vector3i(x, -6, z)] = Voxel.variar(encia.darkened(0.1), Vector3i(x, -6, z), 0.03)
			"aguja":
				Voxel.caja(v, Vector3i(0, 0, 0), Vector3i(0, 24, 0), metal, 0.02)
				v[Vector3i(0, 25, 0)] = metal.lightened(0.3)
				Voxel.caja(v, Vector3i(-1, -2, -1), Vector3i(1, -1, 1), Color(0.85, 0.2, 0.3), 0.02)
			"ovillo", "ovillo_azul", "ovillo_amarillo":
				var col := Color(0.85, 0.3, 0.42)
				if tipo == "ovillo_azul":
					col = Color(0.35, 0.55, 0.9)
				elif tipo == "ovillo_amarillo":
					col = Color(0.95, 0.8, 0.35)
				for x in range(-4, 5):
					for y in range(-4, 5):
						for z in range(-4, 5):
							if x * x + y * y + z * z <= 18:
								var hebra := (x + y * 2 + z) % 4 == 0
								v[Vector3i(x, y, z)] = col.lightened(0.18) if hebra else col
			"lana_manos":
				# Vueltas de lana alrededor de la muñeca (manos atadas).
				var col := Color(0.9, 0.35, 0.45)
				for k in 16:
					var a := k * TAU / 16.0
					var p := Vector3i(int(round(cos(a) * 3.5)), 0, int(round(sin(a) * 3.5)))
					Voxel.caja(v, p + Vector3i(0, -1, 0), p + Vector3i(0, 1, 0), col if k % 4 != 0 else col.lightened(0.25), 0.03)
			"bolso":
				var piel := Color(0.45, 0.16, 0.2)
				Voxel.caja(v, Vector3i(-6, -10, -2), Vector3i(5, -1, 2), piel, 0.03, 71)
				Voxel.pintar(v, Vector3i(-6, -4, -2), Vector3i(5, -1, -2), piel.darkened(0.15), 0.02)
				v[Vector3i(0, -4, -3)] = Color(0.95, 0.8, 0.3)
				# Asa
				for x in range(-4, 4):
					var y := 0 if absi(x + 0.5) > 2.5 else 2
					Voxel.caja(v, Vector3i(x, 0, 0), Vector3i(x, y + 1, 0), piel.darkened(0.25), 0.0)
			"caramelo_0", "caramelo_1", "caramelo_2", "caramelo_3":
				var cols := [Color(0.95, 0.25, 0.3), Color(0.3, 0.75, 0.4), Color(0.98, 0.8, 0.25), Color(0.55, 0.4, 0.9)]
				var c: Color = cols[int(tipo.substr(9))]
				Voxel.caja(v, Vector3i(-2, -1, -1), Vector3i(1, 1, 1), c, 0.03)
				for x in [-3, 2]:
					Voxel.caja(v, Vector3i(x, -1, 0), Vector3i(x, 1, 0), c.lightened(0.45), 0.0)
				for x in [-4, 3]:
					Voxel.caja(v, Vector3i(x, -2, 0), Vector3i(x, 2, 0), c.lightened(0.45), 0.0)
			"boina":
				var tela := Color(0.18, 0.17, 0.2)
				for x in range(-6, 7):
					for z in range(-7, 6):
						if Vector2(x, z + 0.5).length() <= 6.3:
							v[Vector3i(x, 0, z)] = Voxel.variar(tela, Vector3i(x, 0, z), 0.04)
							if Vector2(x, z + 0.5).length() <= 5.0:
								v[Vector3i(x, 1, z)] = Voxel.variar(tela.lightened(0.05), Vector3i(x, 1, z), 0.04)
				v[Vector3i(0, 2, 0)] = tela
			"bola_petanca":
				for x in range(-3, 4):
					for y in range(-3, 4):
						for z in range(-3, 4):
							if x * x + y * y + z * z <= 10:
								var brillo := x + y - z > 3
								v[Vector3i(x, y, z)] = metal.lightened(0.3) if brillo else (metal if (x + z) % 3 != 0 else metal.darkened(0.2))
			"baston":
				Voxel.caja(v, Vector3i(0, -14, 0), Vector3i(0, 12, 0), madera, 0.04)
				Voxel.caja(v, Vector3i(-1, -15, -1), Vector3i(1, -15, 1), Color(0.15, 0.15, 0.15), 0.0)
				# Mango curvo
				for k in 7:
					var a := k * PI / 6.0
					v[Vector3i(int(round(-3 + cos(a) * 3)), 13 + int(round(sin(a) * 3)), 0)] = madera.darkened(0.1)
				v[Vector3i(-6, 12, 0)] = madera.darkened(0.1)
				v[Vector3i(-6, 11, 0)] = madera.darkened(0.1)
			"andador":
				# Taca-taca: marco de aluminio con dos ruedas delante. Se lleva
				# delante del cuerpo; el frente mira a -Z.
				var al := Color(0.78, 0.8, 0.84)
				for x in [-9, 9]:
					for z in [-12, 0]:
						Voxel.caja(v, Vector3i(x, -26, z), Vector3i(x, 0, z), al, 0.02)
					Voxel.caja(v, Vector3i(x, 0, -12), Vector3i(x, 0, 0), al, 0.02)
					Voxel.caja(v, Vector3i(x, -14, -12), Vector3i(x, -14, 0), al, 0.02)
					Voxel.caja(v, Vector3i(x - 1, -1, -2), Vector3i(x + 1, 1, 1), Color(0.15, 0.15, 0.17), 0.02)
					Voxel.caja(v, Vector3i(x, -29, -14), Vector3i(x, -26, -11), Color(0.12, 0.12, 0.12), 0.0)
				Voxel.caja(v, Vector3i(-9, -14, -12), Vector3i(9, -14, -12), al, 0.02)
				Voxel.caja(v, Vector3i(-9, -1, -12), Vector3i(9, -1, -12), al, 0.02)
				Voxel.caja(v, Vector3i(-8, -12, -11), Vector3i(8, -10, -2), Color(0.3, 0.45, 0.7), 0.04)
			"silla_ruedas":
				# Silla de ruedas en el suelo: asiento a 0,5 m, ruedas grandes.
				var marco := Color(0.25, 0.25, 0.3)
				var rueda := Color(0.1, 0.1, 0.11)
				for x in [-10, 10]:
					for k in 28:
						var a := k * TAU / 28.0
						var q := Vector3i(x, 11 + int(round(sin(a) * 10.0)), 2 + int(round(cos(a) * 10.0)))
						v[q] = rueda
						v[q + Vector3i(signi(x), 0, 0)] = metal.darkened(0.2)
					Voxel.caja(v, Vector3i(x, 11, 2), Vector3i(x, 11, 2), metal, 0.0)
					Voxel.caja(v, Vector3i(x - signi(x) * 2, 15, -8), Vector3i(x - signi(x) * 2, 15, 6), marco, 0.02)
					Voxel.caja(v, Vector3i(x - signi(x) * 2, 15, 6), Vector3i(x - signi(x) * 2, 34, 7), marco, 0.02)
					Voxel.caja(v, Vector3i(x - signi(x) * 2, 0, -9), Vector3i(x - signi(x) * 2, 15, -9), marco, 0.02)
					Voxel.caja(v, Vector3i(x - signi(x) * 2, 0, -12), Vector3i(x - signi(x) * 2, 1, -9), marco, 0.02)
				Voxel.caja(v, Vector3i(-8, 15, -8), Vector3i(8, 16, 5), Color(0.2, 0.3, 0.55), 0.03)
				Voxel.caja(v, Vector3i(-8, 18, 6), Vector3i(8, 32, 6), Color(0.2, 0.3, 0.55), 0.03)
		return Voxel.malla(v, Vector3(0.5, 0, 0.5), TAM_OBJ))
