class_name ModelosPersonajes
extends RefCounted
## Construye las piezas vóxel de un personaje a partir de su «aspecto»
## (diccionario con colores y rasgos, ver aspectos.gd).
## Medidas en vóxeles (1/16 m): piernas 11, pelvis 2, torso 9, cabeza 8.
## El personaje mira hacia -Z; su derecha es +X.

const NEGRO := Color(0.08, 0.07, 0.09)
const BLANCO_OJO := Color(0.96, 0.95, 0.9)

static var _cache := {}


## Devuelve {nombre_pieza: ArrayMesh}. Se guarda en caché por aspecto.
static func piezas(a: Dictionary) -> Dictionary:
	var clave := str(a.hash())
	if _cache.has(clave):
		return _cache[clave]
	var p := {
		"cabeza": Voxel.malla(_danar(_l(cabeza(a), a, true), a, "cabeza"), Vector3(0, 0, 0.5)),
		"torso": Voxel.malla(_danar(_l(torso(a), a), a, "torso"), Vector3(0, 0, 0.5)),
		"pelvis": Voxel.malla(_danar(_l(pelvis(a), a), a, "pelvis"), Vector3(0, 0, 0.5)),
		"brazo_d": Voxel.malla(_danar(_l(brazo(a, true), a), a, "brazo_d"), Vector3(0.5, 0, 0.5)),
		"brazo_i": Voxel.malla(_danar(_l(brazo(a, false), a), a, "brazo_i"), Vector3(0.5, 0, 0.5)),
		"antebrazo_d": Voxel.malla(_danar(_l(antebrazo(a), a), a, "antebrazo_d"), Vector3(0.5, 0, 0.5)),
		"antebrazo_i": Voxel.malla(_danar(_l(antebrazo(a), a), a, "antebrazo_i"), Vector3(0.5, 0, 0.5)),
		"mano_d": Voxel.malla(_danar(_l(mano(a, true), a), a, "mano_d"), Vector3(0, 0, 0)),
		"mano_i": Voxel.malla(_danar(_l(mano(a, false), a), a, "mano_i"), Vector3(0, 0, 0)),
		"muslo": Voxel.malla(_danar(_l(muslo(a), a), a, "muslo"), Vector3(0.5, 0, 0.5)),
		"espinilla": Voxel.malla(_danar(_l(espinilla(a), a), a, "espinilla"), Vector3(0.5, 0, 0.5)),
	}
	if a.has("zapatos_i"):
		# Una bota de cada color (El Regates): cada pierna con su espinilla.
		p["espinilla_d"] = p.espinilla
		p["espinilla_i"] = Voxel.malla(_danar(_l(espinilla(a, false), a), a, "espinilla_i"), Vector3(0.5, 0, 0.5))
	_cache[clave] = p
	return p


## Daños de los maestros según la fase (aspecto con "danos" = 1 o 2):
## moratones, arañazos, ojo morado, labio partido, ropa rota y manchas.
## Cada fase añade lo suyo a lo de la anterior.
const DANOS := {
	"cabeza": [["moraton", "aranazo", "aranazo"], ["ojo", "labio", "moraton", "aranazo", "chichon"]],
	"torso": [["roto", "roto", "mancha", "mancha"], ["roto_grande", "roto_grande", "roto", "aranazo", "aranazo", "mancha"]],
	"pelvis": [["mancha"], ["roto", "mancha"]],
	"brazo": [["mancha", "roto"], ["roto_grande", "aranazo"]],
	"antebrazo": [["mancha"], ["roto_grande", "aranazo"]],
	"mano": [["aranazo"], ["moraton", "aranazo"]],
	"muslo": [["roto", "mancha"], ["roto_grande", "mancha"]],
	"espinilla": [["mancha"], ["roto", "roto", "mancha"]],
}
const MORADO := Color(0.42, 0.22, 0.45)
const SANGRE := Color(0.72, 0.12, 0.12)


static func _danar(v: Dictionary, a: Dictionary, pieza: String) -> Dictionary:
	var n := int(a.get("danos", 0))
	if n <= 0 or v.is_empty():
		return v
	var piel: Color = a.piel
	var r := v.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pieza + str(a.get("camiseta", "")) + str(piel))
	var base := pieza.trim_suffix("_d").trim_suffix("_i")
	var listas: Array = DANOS.get(base, [])
	# Superficie: vóxeles con algún vecino vacío (lo que se ve).
	var es_piel := func(c: Color) -> bool:
		return absf(c.r - piel.r) < 0.09 and absf(c.g - piel.g) < 0.09 and absf(c.b - piel.b) < 0.09
	var piel_sup: Array[Vector3i] = []
	var tela_sup: Array[Vector3i] = []
	for p: Vector3i in v:
		var fuera := false
		for d in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]:
			if not v.has(p + d):
				fuera = true
				break
		if not fuera:
			continue
		var c: Color = v[p]
		if c.get_luminance() < 0.1 or c.is_equal_approx(BLANCO_OJO):
			continue
		if base == "cabeza":
			# En la cara: solo la parte delantera, por debajo del pelo.
			if p.z != -3 or p.y > 6 or not es_piel.call(c):
				continue
			piel_sup.append(p)
		elif es_piel.call(c):
			piel_sup.append(p)
		else:
			tela_sup.append(p)
	var pintar := func(centro: Vector3i, radio: float, col_dentro: Callable, borde: float, col_borde: Callable) -> void:
		var ri := int(ceil(radio + borde))
		for dx in range(-ri, ri + 1):
			for dy in range(-ri, ri + 1):
				for dz in range(-ri, ri + 1):
					var q := centro + Vector3i(dx, dy, dz)
					if not r.has(q):
						continue
					var dist := Vector3(dx, dy, dz).length()
					if dist <= radio:
						r[q] = col_dentro.call(r[q], dist)
					elif dist <= radio + borde:
						r[q] = col_borde.call(r[q], dist)
	var cuenta := 0
	for f in mini(n, listas.size()):
		for que: String in listas[f]:
			cuenta += 1
			# Los rotos y manchas, uno por delante y otro por detrás.
			var lado_tela := tela_sup.filter(func(q: Vector3i) -> bool: return q.z <= -2 if cuenta % 2 == 1 else q.z >= 2)
			if lado_tela.is_empty():
				lado_tela = tela_sup
			var tipo := que
			if tipo.begins_with("roto") and tela_sup.is_empty():
				tipo = "moraton"
			if tipo in ["moraton", "aranazo", "ojo", "labio"] and piel_sup.is_empty():
				tipo = "mancha" if tipo != "aranazo" else "rasgon"
			match tipo:
				"moraton":
					if piel_sup.is_empty():
						continue
					var c0: Vector3i = piel_sup[rng.randi() % piel_sup.size()]
					pintar.call(c0, 1.6, func(c: Color, d: float) -> Color: return c.lerp(MORADO, 0.85 - d * 0.22), 0.0, func(c: Color, _d: float) -> Color: return c)
				"ojo":
					# Ojo morado: alrededor de un ojo.
					var x0 := -3 if rng.randf() < 0.5 else 1
					for x in range(x0 - 1, x0 + 3):
						for y in range(3, 7):
							var q := Vector3i(x, y, -3)
							if r.has(q) and es_piel.call(r[q]):
								r[q] = r[q].lerp(MORADO.darkened(0.3), 0.9 if (y == 3 or y == 6) else 0.75)
				"chichon":
					# Chichón: un bulto rojizo en la frente.
					var cx := rng.randi_range(-3, 1)
					for q in [Vector3i(cx, 6, -4), Vector3i(cx + 1, 6, -4), Vector3i(cx, 7, -4)]:
						r[q] = piel.lerp(SANGRE, 0.35)
				"labio":
					for q in [Vector3i(-1, 1, -3), Vector3i(0, 0, -3), Vector3i(0, 1, -4), Vector3i(-1, 1, -4)]:
						if r.has(q):
							r[q] = SANGRE
				"aranazo", "rasgon":
					var lista := piel_sup if tipo == "aranazo" else tela_sup
					if lista.is_empty():
						continue
					var c0: Vector3i = lista[rng.randi() % lista.size()]
					var paso := Vector3i(1, -1, 0) if rng.randf() < 0.5 else Vector3i(-1, -1, 0)
					if base != "cabeza" and absi(c0.x) < 2:
						paso = Vector3i(0, -1, 1 if rng.randf() < 0.5 else -1)
					for k in 3:
						var q := c0 + paso * k
						if r.has(q):
							r[q] = SANGRE.lightened(0.1 * k) if tipo == "aranazo" else (r[q] as Color).darkened(0.5)
				"roto", "roto_grande":
					if tela_sup.is_empty():
						continue
					var c0: Vector3i = lado_tela[rng.randi() % lado_tela.size()]
					var rad := 2.5 if tipo == "roto_grande" else 1.7
					# Dentro se ve la piel; el borde, deshilachado y más oscuro.
					pintar.call(c0, rad, func(c: Color, _d: float) -> Color: return piel.darkened(0.06) if not es_piel.call(c) else c, 1.0,
						func(c: Color, d: float) -> Color: return c if es_piel.call(c) else (c.darkened(0.6) if int(d * 7.0) % 2 == 0 else c.darkened(0.3)))
				"mancha":
					var lista2: Array = lado_tela if not lado_tela.is_empty() else piel_sup
					if lista2.is_empty():
						continue
					var c0: Vector3i = lista2[rng.randi() % lista2.size()]
					pintar.call(c0, 1.9, func(c: Color, d: float) -> Color: return c.lerp(Color(0.3, 0.23, 0.16), 0.6 - d * 0.15), 0.0, func(c: Color, _d: float) -> Color: return c)
	return r


## Muñecos de Doña Puntada (aspecto con "lana"): todo el cuerpo hecho de
## hebras enrolladas, como un ovillo. Los ojos quedan como botones y la
## cabeza se redondea y lleva una hebra suelta.
static func _l(v: Dictionary, a: Dictionary, cabeza_ovillo: bool = false) -> Dictionary:
	if not a.has("lana"):
		return v
	var r := {}
	var lo := Vector3i(999, 999, 999)
	var hi := Vector3i(-999, -999, -999)
	for p: Vector3i in v:
		lo = Vector3i(mini(lo.x, p.x), mini(lo.y, p.y), mini(lo.z, p.z))
		hi = Vector3i(maxi(hi.x, p.x), maxi(hi.y, p.y), maxi(hi.z, p.z))
	var lana: Color = a.lana
	if cabeza_ovillo:
		# Solo la bola de la cabeza: fuera pelo, nariz y orejas.
		lo = Vector3i(-4, 0, -3)
		hi = Vector3i(3, 7, 3)
	for p: Vector3i in v:
		var c: Color = v[p]
		if cabeza_ovillo:
			if p.x < lo.x or p.x > hi.x or p.y < lo.y or p.y > hi.y or p.z < lo.z or p.z > hi.z:
				continue
			# Ovillo: fuera las aristas de la caja.
			var bordes := int(p.x <= lo.x or p.x >= hi.x) + int(p.y <= lo.y or p.y >= hi.y) + int(p.z <= lo.z or p.z >= hi.z)
			if bordes >= 2:
				continue
			# Ojos de botón (donde estaban las pupilas); lo demás, lana.
			if p.z == lo.z and c.is_equal_approx(NEGRO) and p.y >= 2:
				r[p] = Color(0.1, 0.07, 0.06)
				continue
			c = lana
		elif c.is_equal_approx(NEGRO) or c.get_luminance() < 0.12:
			r[p] = Color(0.12, 0.08, 0.07)  # botón
			continue
		if c.is_equal_approx(BLANCO_OJO):
			r[p] = Color(0.93, 0.9, 0.82)  # fieltro del ojo
			continue
		# Hebras: en el cuerpo, vueltas horizontales algo inclinadas; en la
		# cabeza, cruzadas en diagonal, como un ovillo.
		var h := (p.x + p.z + 2 * p.y) if cabeza_ovillo else (p.y * 2 + (p.x + p.z) / 3)
		var paso := posmod(h, 3)
		var f := 0.0
		if paso == 0:
			f = -0.24  # surco entre vueltas
		elif paso == 2:
			f = 0.12
		if paso == 0:
			f = -0.34
		var col := c.darkened(-f) if f < 0.0 else c.lightened(f)
		r[p] = Voxel.variar(col, p, 0.03, 7)
	if cabeza_ovillo:
		# Boca cosida: puntadas oscuras en forma de sonrisa.
		for q in [Vector2i(-2, 2), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 2)]:
			r[Vector3i(q.x, q.y, lo.z)] = Color(0.18, 0.1, 0.1)
		# Hebra suelta que sale de arriba y cae por detrás.
		for k in 5:
			r[Vector3i(1 + (1 if k > 1 else 0), hi.y + (1 if k < 2 else 2 - k + 1), 1 + k)] = lana.darkened(0.1)
	return r


static func ancho_torso(a: Dictionary) -> int:
	return 5 + int(a.get("ancho", 0))


# ---------------------------------------------------------------------
static func cabeza(a: Dictionary) -> Dictionary:
	var v := {}
	var piel: Color = a.piel
	var pelo: Color = a.get("pelo", NEGRO)
	Voxel.caja(v, Vector3i(-4, 0, -3), Vector3i(3, 7, 3), piel, 0.02, 1)
	# Mandíbula algo más estrecha: las esquinas de abajo se recortan.
	for x in [-4, 3]:
		v.erase(Vector3i(x, 0, -3))
		v.erase(Vector3i(x, 0, 3))
	# Orejas
	for x in [-5, 4]:
		Voxel.caja(v, Vector3i(x, 3, 0), Vector3i(x, 4, 1), piel.darkened(0.08), 0.0)
	# Mejillas (rosadas si va bebido o tiene calor)
	var mejilla: Color = a.get("mejillas", piel.darkened(0.04))
	Voxel.pintar(v, Vector3i(-4, 2, -3), Vector3i(-3, 2, -3), mejilla)
	Voxel.pintar(v, Vector3i(2, 2, -3), Vector3i(3, 2, -3), mejilla)
	_ojos(v, a, piel, pelo)
	_nariz_y_boca(v, a, piel)
	_pelo(v, a, pelo, piel)
	_barba(v, a, pelo, piel)
	_extras_cabeza(v, a)
	_mascara(v, a)
	return v


## Superhéroes: capucha entera con visera negra, o pasamontañas con una
## rendija para los ojos. Cubren la cabeza entera (orejas y boca incluidas).
static func _mascara(v: Dictionary, a: Dictionary) -> void:
	var tipo: String = a.get("peinado", "")
	if tipo not in ["capucha_visor", "pasamontanas"]:
		return
	var col: Color = a.get("color_gorro", Color(0.1, 0.1, 0.1))
	for q: Vector3i in v.keys():
		var ojos := q.z == -3 and q.y >= 3 and q.y <= 5 and q.x >= -3 and q.x <= 2
		if tipo == "pasamontanas" and ojos:
			continue
		v[q] = Voxel.variar(col, q, 0.03)
	if tipo == "capucha_visor":
		# Visera negra brillante de lado a lado, a la altura de los ojos.
		Voxel.caja(v, Vector3i(-4, 3, -4), Vector3i(3, 5, -4), Color(0.06, 0.06, 0.08), 0.0)
		for x in range(-3, 3):
			v[Vector3i(x, 5, -4)] = Color(0.35, 0.4, 0.5)
		# Costura central de arriba abajo
		for y in range(0, 9):
			if v.has(Vector3i(-1, y, -3)) and y < 3:
				v[Vector3i(-1, y, -3)] = col.darkened(0.3)


static func _ojos(v: Dictionary, a: Dictionary, piel: Color, pelo: Color) -> void:
	var tipo: String = a.get("ojos", "normal")
	var ceja := pelo.darkened(0.2)
	match tipo:
		"cerrados":
			for x in [-3, -2, 1, 2]:
				v[Vector3i(x, 4, -3)] = NEGRO
		"en_blanco":
			# Poseído (Fantasma): los ojos en blanco, sin pupilas.
			for x in [-3, -2, 1, 2]:
				v[Vector3i(x, 4, -3)] = BLANCO_OJO
				v[Vector3i(x, 5, -3)] = BLANCO_OJO
		"gafas_sol":
			for x in range(-4, 4):
				v[Vector3i(x, 4, -4)] = Color(0.1, 0.1, 0.12)
				v[Vector3i(x, 5, -4)] = Color(0.18, 0.18, 0.22) if x in [-3, 2] else Color(0.1, 0.1, 0.12)
		_:
			for x in [-3, -2, 1, 2]:
				v[Vector3i(x, 4, -3)] = BLANCO_OJO
				v[Vector3i(x, 5, -3)] = BLANCO_OJO
			var mira := int(a.get("mirada", 0))  # -1 izquierda, 1 derecha
			var pi := -2 + mira if mira <= 0 else -2
			var pd := 1 if mira <= 0 else 1 + mira
			v[Vector3i(pi, 4, -3)] = NEGRO
			v[Vector3i(pd, 4, -3)] = NEGRO
			v[Vector3i(pi, 5, -3)] = NEGRO.lightened(0.1)
			v[Vector3i(pd, 5, -3)] = NEGRO.lightened(0.1)
			if tipo == "entornados":
				for x in [-3, -2, 1, 2]:
					v[Vector3i(x, 5, -3)] = piel.darkened(0.18)
	# Cejas: rectas, enfadadas (bajan hacia dentro) o tristes.
	var cejas: String = a.get("cejas", "rectas")
	if tipo == "gafas_sol":
		return
	for x in [-3, -2, 1, 2]:
		var y := 6
		if cejas == "enfadadas" and x in [-2, 1]:
			v[Vector3i(x, 6, -3)] = piel
			y = 5
			v[Vector3i(x, 5, -4)] = ceja
			continue
		if cejas == "tristes" and x in [-3, 2]:
			y = 5
			v[Vector3i(x, 5, -4)] = ceja
			continue
		v[Vector3i(x, y, -4)] = ceja


static func _nariz_y_boca(v: Dictionary, a: Dictionary, piel: Color) -> void:
	var roja: bool = a.get("nariz_roja", false)
	var nariz := Color(0.85, 0.3, 0.28) if roja else piel.darkened(0.06)
	v[Vector3i(-1, 3, -4)] = nariz
	v[Vector3i(0, 3, -4)] = nariz
	v[Vector3i(-1, 4, -4)] = nariz.lightened(0.05)
	v[Vector3i(0, 4, -4)] = nariz.lightened(0.05)
	if a.get("nariz_grande", false):
		v[Vector3i(-1, 3, -5)] = nariz
		v[Vector3i(0, 3, -5)] = nariz
		v[Vector3i(-2, 3, -4)] = nariz.darkened(0.05)
		v[Vector3i(1, 3, -4)] = nariz.darkened(0.05)
	var labio := Color(0.42, 0.14, 0.14)
	match a.get("boca", "normal"):
		"sonrisa":
			for x in range(-2, 2):
				v[Vector3i(x, 1, -3)] = labio
			v[Vector3i(-3, 2, -3)] = labio
			v[Vector3i(2, 2, -3)] = labio
		"abierta":
			for x in range(-2, 2):
				v[Vector3i(x, 1, -3)] = Color(0.25, 0.06, 0.08)
				v[Vector3i(x, 2, -3)] = BLANCO_OJO
		"mueca":
			for x in range(-2, 2):
				v[Vector3i(x, 1 if x < 0 else 2, -3)] = labio
		"triste":
			for x in range(-2, 2):
				v[Vector3i(x, 2, -3)] = labio
			v[Vector3i(-3, 1, -3)] = labio
			v[Vector3i(2, 1, -3)] = labio
		_:
			for x in range(-2, 2):
				v[Vector3i(x, 1, -3)] = labio


static func _pelo(v: Dictionary, a: Dictionary, pelo: Color, piel: Color) -> void:
	var tipo: String = a.get("peinado", "corto")
	var g: Color = a.get("color_gorro", Color(0.2, 0.3, 0.6))
	match tipo:
		"calvo":
			Voxel.pintar(v, Vector3i(-4, 7, -3), Vector3i(3, 7, 3), piel.lightened(0.06))
		"capucha_visor", "pasamontanas":
			# La cabeza entera se tapa al final (_mascara); aquí, el volumen de arriba.
			Voxel.caja(v, Vector3i(-4, 8, -3), Vector3i(3, 8, 3), g, 0.03)
		"coronilla":
			Voxel.pintar(v, Vector3i(-4, 3, -1), Vector3i(-4, 6, 3), pelo)
			Voxel.pintar(v, Vector3i(3, 3, -1), Vector3i(3, 6, 3), pelo)
			Voxel.pintar(v, Vector3i(-4, 3, 3), Vector3i(3, 6, 3), pelo)
			Voxel.pintar(v, Vector3i(-4, 7, -3), Vector3i(3, 7, 3), piel.lightened(0.08))
			for x in [-5, 4]:
				Voxel.caja(v, Vector3i(x, 5, -1), Vector3i(x, 6, 2), pelo, 0.05)
		"gorro":
			Voxel.caja(v, Vector3i(-4, 6, -4), Vector3i(3, 9, 4), g, 0.03)
			Voxel.caja(v, Vector3i(-5, 6, -3), Vector3i(4, 6, 3), g.lightened(0.15), 0.02)
			Voxel.caja(v, Vector3i(-3, 10, -2), Vector3i(2, 10, 2), g, 0.03)
			Voxel.quitar(v, Vector3i(-5, 6, -4), Vector3i(-5, 6, -4))
		"gorra", "gorra_atras":
			_pelo_corto(v, pelo)
			Voxel.caja(v, Vector3i(-4, 8, -3), Vector3i(3, 9, 3), g, 0.02)
			var z0 := -6 if tipo == "gorra" else 4
			var z1 := -4 if tipo == "gorra" else 6
			Voxel.caja(v, Vector3i(-3, 8, z0), Vector3i(2, 8, z1), g.darkened(0.2), 0.02)
		"casco":
			# Casco de obra: cúpula con cresta y ala alrededor.
			Voxel.pintar(v, Vector3i(-4, 4, -1), Vector3i(-4, 6, 3), pelo, 0.05)
			Voxel.pintar(v, Vector3i(3, 4, -1), Vector3i(3, 6, 3), pelo, 0.05)
			Voxel.caja(v, Vector3i(-5, 7, -5), Vector3i(4, 7, 4), g.darkened(0.08), 0.02)
			Voxel.caja(v, Vector3i(-4, 8, -4), Vector3i(3, 9, 3), g, 0.02)
			Voxel.caja(v, Vector3i(-3, 10, -3), Vector3i(2, 10, 3), g, 0.02)
			Voxel.caja(v, Vector3i(-1, 10, -4), Vector3i(0, 11, 4), g.lightened(0.2), 0.0)
		"pirata":
			# Sombrero de tres picos negro con calavera, melena debajo.
			Voxel.caja(v, Vector3i(-5, 0, -1), Vector3i(-5, 7, 4), pelo, 0.05)
			Voxel.caja(v, Vector3i(4, 0, -1), Vector3i(4, 7, 4), pelo, 0.05)
			Voxel.caja(v, Vector3i(-4, 0, 4), Vector3i(3, 7, 4), pelo, 0.05)
			var negro := Color(0.08, 0.07, 0.07)
			Voxel.caja(v, Vector3i(-7, 8, -6), Vector3i(6, 8, 5), negro, 0.03)
			Voxel.caja(v, Vector3i(-4, 9, -3), Vector3i(3, 11, 3), negro, 0.03)
			for x in [-7, 6]:
				Voxel.caja(v, Vector3i(x, 9, -5), Vector3i(x, 10, 4), negro, 0.03)
			Voxel.caja(v, Vector3i(-6, 9, -6), Vector3i(5, 10, -6), negro, 0.03)
			Voxel.pintar(v, Vector3i(-7, 8, -6), Vector3i(6, 8, -6), Color(0.85, 0.7, 0.25))
			for q in [Vector3i(-1, 10, -7), Vector3i(0, 10, -7), Vector3i(-1, 9, -7), Vector3i(0, 9, -7)]:
				v[q] = Color(0.95, 0.95, 0.9)
		"moño":
			_pelo_corto(v, pelo)
			Voxel.caja(v, Vector3i(-2, 9, 0), Vector3i(1, 11, 3), pelo, 0.05)
		"boina":
			# Boina plana, algo caída hacia delante, con su rabito.
			Voxel.pintar(v, Vector3i(-4, 4, -1), Vector3i(-4, 6, 3), pelo, 0.05)
			Voxel.pintar(v, Vector3i(3, 4, -1), Vector3i(3, 6, 3), pelo, 0.05)
			Voxel.pintar(v, Vector3i(-4, 3, 3), Vector3i(3, 6, 3), pelo, 0.05)
			Voxel.caja(v, Vector3i(-5, 8, -5), Vector3i(4, 8, 4), g, 0.04)
			Voxel.caja(v, Vector3i(-4, 9, -4), Vector3i(3, 9, 3), g.lightened(0.06), 0.04)
			v[Vector3i(0, 10, 0)] = g.darkened(0.2)
		"rulos":
			_pelo_corto(v, pelo)
			for x in [-3, 0, 2]:
				for z in [-2, 1]:
					Voxel.caja(v, Vector3i(x, 9, z), Vector3i(x + 1, 9, z + 1), Color(0.95, 0.5, 0.7), 0.0)
		"melena":
			_pelo_corto(v, pelo)
			Voxel.caja(v, Vector3i(-5, 0, -1), Vector3i(-5, 8, 4), pelo, 0.05)
			Voxel.caja(v, Vector3i(4, 0, -1), Vector3i(4, 8, 4), pelo, 0.05)
			Voxel.caja(v, Vector3i(-4, -1, 4), Vector3i(3, 8, 4), pelo, 0.05)
		"alborotado":
			_pelo_corto(v, pelo)
			for p in [Vector3i(-3, 9, -1), Vector3i(0, 9, 1), Vector3i(2, 9, -2), Vector3i(-1, 9, -3), Vector3i(1, 10, 0), Vector3i(-4, 8, -4), Vector3i(3, 8, 2)]:
				v[p] = pelo.lightened(0.05)
		"repeinado":
			_pelo_corto(v, pelo)
			for z in range(-3, 4):
				v[Vector3i(-1, 8, z)] = pelo.lightened(0.35)
		"coleta":
			# Coleta de caballo alta, larga, que cuelga por detrás (Cayetano).
			_pelo_corto(v, pelo)
			Voxel.caja(v, Vector3i(-1, 7, 4), Vector3i(0, 8, 5), g, 0.0)
			Voxel.caja(v, Vector3i(-1, 0, 5), Vector3i(0, 7, 6), pelo, 0.05)
			Voxel.caja(v, Vector3i(-1, -3, 6), Vector3i(0, 0, 6), pelo.lightened(0.06), 0.05)
		"engominado":
			# Pelo hacia atrás, brillante de gomina, con la onda delante.
			_pelo_corto(v, pelo)
			for z in range(-3, 4):
				for x in [-3, -1, 1, 3]:
					v[Vector3i(x, 8, z)] = pelo.lightened(0.3)
			Voxel.caja(v, Vector3i(-3, 9, -3), Vector3i(2, 9, -2), pelo.lightened(0.15), 0.0)
		"visera":
			# Visera de golf (sin marca) con el pelo corto asomando.
			_pelo_corto(v, pelo)
			for x in range(-5, 5):
				for z in range(-4, 5):
					if x in [-5, 4] or z in [-4, 4]:
						v[Vector3i(x, 7, z)] = g
			Voxel.caja(v, Vector3i(-4, 7, -7), Vector3i(3, 7, -5), g.darkened(0.15), 0.02)
		"montera":
			# Montera de torero: negra, con las dos borlas a los lados.
			var negro := Color(0.1, 0.09, 0.1)
			_pelo_corto(v, pelo)
			Voxel.caja(v, Vector3i(-5, 8, -3), Vector3i(4, 9, 3), negro, 0.03)
			Voxel.caja(v, Vector3i(-3, 10, -2), Vector3i(2, 10, 2), negro, 0.03)
			for x in [-6, 5]:
				Voxel.caja(v, Vector3i(x, 8, -1), Vector3i(x, 9, 0), negro.lightened(0.15), 0.0)
		_:
			_pelo_corto(v, pelo)


static func _pelo_corto(v: Dictionary, pelo: Color) -> void:
	Voxel.caja(v, Vector3i(-4, 8, -3), Vector3i(3, 8, 3), pelo, 0.05, 3)
	Voxel.pintar(v, Vector3i(-4, 7, -3), Vector3i(3, 7, 3), pelo, 0.05)
	Voxel.pintar(v, Vector3i(-4, 4, -1), Vector3i(-4, 7, 3), pelo, 0.05)
	Voxel.pintar(v, Vector3i(3, 4, -1), Vector3i(3, 7, 3), pelo, 0.05)
	Voxel.pintar(v, Vector3i(-4, 3, 3), Vector3i(3, 7, 3), pelo, 0.05)
	v[Vector3i(-4, 6, -3)] = pelo
	v[Vector3i(3, 6, -3)] = pelo


static func _barba(v: Dictionary, a: Dictionary, pelo: Color, piel: Color) -> void:
	var tipo: String = a.get("barba", "")
	var b: Color = a.get("color_barba", pelo)
	match tipo:
		"bigote":
			for x in range(-3, 3):
				v[Vector3i(x, 2, -4)] = b
			v[Vector3i(-3, 1, -4)] = b
			v[Vector3i(2, 1, -4)] = b
		"barba":
			for x in range(-4, 4):
				for y in range(0, 3):
					if y == 1 and x in [-2, -1, 0, 1]:
						continue
					v[Vector3i(x, y, -4)] = Voxel.variar(b, Vector3i(x, y, 0), 0.05)
			Voxel.caja(v, Vector3i(-3, -1, -4), Vector3i(2, -1, -1), b, 0.05)
			Voxel.pintar(v, Vector3i(-4, 0, -3), Vector3i(-4, 3, 2), b)
			Voxel.pintar(v, Vector3i(3, 0, -3), Vector3i(3, 3, 2), b)
		"bigotazo":
			# Bigote enorme que sobresale por los lados de la cara (Don Palco).
			for x in range(-6, 6):
				v[Vector3i(x, 2, -4)] = Voxel.variar(b, Vector3i(x, 2, 0), 0.04)
			for x in range(-4, 4):
				v[Vector3i(x, 3, -4)] = b
			for x in [-7, -6, 5, 6]:
				v[Vector3i(x, 1, -4)] = b
			v[Vector3i(-7, 2, -4)] = b
			v[Vector3i(6, 2, -4)] = b
		"barba_corta":
			var sombra := piel.lerp(b, 0.35)
			Voxel.pintar(v, Vector3i(-4, 0, -3), Vector3i(3, 1, -3), sombra, 0.04)
			Voxel.pintar(v, Vector3i(-4, 0, -2), Vector3i(-4, 2, 1), sombra, 0.04)
			Voxel.pintar(v, Vector3i(3, 0, -2), Vector3i(3, 2, 1), sombra, 0.04)
			for x in range(-2, 2):
				v[Vector3i(x, 1, -3)] = Color(0.42, 0.14, 0.14)


static func _extras_cabeza(v: Dictionary, a: Dictionary) -> void:
	var extras: Array = a.get("extras", [])
	if "gafas_en_la_cabeza" in extras:
		for x in range(-4, 4):
			v[Vector3i(x, 9, -2)] = Color(0.1, 0.1, 0.12)
		v[Vector3i(-3, 9, -3)] = Color(0.2, 0.35, 0.45)
		v[Vector3i(2, 9, -3)] = Color(0.2, 0.35, 0.45)
	if "gafas_proteccion" in extras:
		for x in range(-4, 4):
			v[Vector3i(x, 5, -4)] = Color(0.15, 0.15, 0.17)
		for x in [-3, -2, 1, 2]:
			v[Vector3i(x, 4, -4)] = Color(0.6, 0.85, 0.95)
			v[Vector3i(x, 5, -4)] = Color(0.75, 0.92, 1.0)
	if "parche" in extras:
		for x in range(-4, 4):
			v[Vector3i(x, 6, -4)] = Color(0.08, 0.06, 0.05)
		Voxel.caja(v, Vector3i(-3, 4, -4), Vector3i(-2, 5, -4), Color(0.08, 0.06, 0.05), 0.0)
	if "gafas_sol" in extras:
		for x in range(-4, 4):
			v[Vector3i(x, 5, -4)] = Color(0.1, 0.1, 0.12)
		Voxel.caja(v, Vector3i(-3, 4, -4), Vector3i(-2, 4, -4), Color(0.1, 0.1, 0.12), 0.0)
		Voxel.caja(v, Vector3i(1, 4, -4), Vector3i(2, 4, -4), Color(0.1, 0.1, 0.12), 0.0)
	if "gafas_lectura" in extras:
		# Gafas de leer en la punta de la nariz, con su cadenita.
		for x in [-3, -2, 1, 2]:
			v[Vector3i(x, 3, -5)] = Color(0.7, 0.85, 0.95)
		for x in [-4, -1, 0, 3]:
			v[Vector3i(x, 3, -5)] = Color(0.75, 0.6, 0.2)
		v[Vector3i(-4, 2, -4)] = Color(0.75, 0.6, 0.2)
		v[Vector3i(3, 2, -4)] = Color(0.75, 0.6, 0.2)
	if "silbato" in extras:
		v[Vector3i(1, 0, -4)] = Color(0.8, 0.8, 0.82)
	if a.has("cinta"):
		# Cinta enorme en el pelo, con el nudo detrás.
		var ci: Color = a.cinta
		for x in range(-5, 5):
			for z in range(-4, 5):
				if x in [-5, 4] or z in [-4, 4]:
					Voxel.caja(v, Vector3i(x, 7, z), Vector3i(x, 8, z), ci, 0.02)
		Voxel.caja(v, Vector3i(-1, 6, 5), Vector3i(0, 9, 5), ci.darkened(0.1), 0.02)
		Voxel.caja(v, Vector3i(-2, 4, 5), Vector3i(-2, 6, 5), ci.darkened(0.15), 0.0)
		Voxel.caja(v, Vector3i(1, 3, 5), Vector3i(1, 6, 5), ci.darkened(0.15), 0.0)
	if "tiritas" in extras:
		# La frente llena de tiritas cruzadas.
		var t := Color(0.96, 0.82, 0.66)
		for q in [Vector3i(-3, 6, -4), Vector3i(-2, 7, -4), Vector3i(-4, 7, -4), Vector3i(0, 6, -4), Vector3i(1, 7, -4), Vector3i(2, 6, -4), Vector3i(-1, 7, -4)]:
			v[q] = t


# ---------------------------------------------------------------------
static func torso(a: Dictionary) -> Dictionary:
	var v := {}
	var w := ancho_torso(a)
	var ropa: Color = a.camiseta
	var piel: Color = a.piel
	Voxel.caja(v, Vector3i(-w, 0, -3), Vector3i(w - 1, 8, 2), ropa, 0.03, 2)
	# Hombros redondeados
	for x in [-w, w - 1]:
		v.erase(Vector3i(x, 8, -3))
		v.erase(Vector3i(x, 8, 2))
	# Cuello
	Voxel.caja(v, Vector3i(-2, 9, -1), Vector3i(1, 9, 1), piel.darkened(0.06), 0.0)
	var barriga := int(a.get("barriga", 0))
	if barriga >= 1:
		Voxel.caja(v, Vector3i(-w + 1, 0, -4), Vector3i(w - 2, 5, -4), ropa, 0.03, 5)
	if barriga >= 2:
		Voxel.caja(v, Vector3i(-w + 2, 1, -5), Vector3i(w - 3, 4, -5), ropa, 0.03, 6)
	if barriga >= 3:
		Voxel.caja(v, Vector3i(-w + 2, 0, 3), Vector3i(w - 3, 3, 3), ropa, 0.03, 8)
	var zf := -3 - mini(barriga, 2)
	match a.get("ropa", "camiseta"):
		"sin_camiseta":
			# Torso desnudo con pectorales y abdominales marcados.
			for x in [-3, 2]:
				Voxel.caja(v, Vector3i(mini(x, x + 1), 5, -4), Vector3i(maxi(x, x + 1), 7, -4), piel.darkened(0.04), 0.02)
			for y in [1, 3]:
				for x in [-2, 1]:
					v[Vector3i(x, y, -4)] = piel.darkened(0.08)
			Voxel.pintar(v, Vector3i(-1, 0, -3), Vector3i(0, 6, -3), piel.darkened(0.1))
		"anillos":
			# Traje ceñido (Superhéroes, diseño propio): anillos negros
			# concéntricos en el pecho, dos líneas que se cruzan en el centro y
			# los costados de otro color.
			var lados: Color = a.get("color_lados", ropa.darkened(0.3))
			Voxel.pintar(v, Vector3i(-w, 0, -3), Vector3i(-w + 1, 8, 2), lados)
			Voxel.pintar(v, Vector3i(w - 2, 0, -3), Vector3i(w - 1, 8, 2), lados)
			var negro := Color(0.06, 0.06, 0.08)
			for x in range(-w + 2, w - 2):
				for y in range(0, 9):
					var dx := absf(x + 0.5)
					var dy := absf(y - 5.0)
					var anillo := int(round(maxf(dx, dy)))
					if anillo in [1, 3]:
						v[Vector3i(x, y, -3)] = negro
			for y in range(0, 9):
				v[Vector3i(-1, y, -3)] = negro
			for x in range(-w + 2, w - 2):
				v[Vector3i(x, 5, -3)] = negro
			for y in range(0, 9):
				v[Vector3i(-1, y, 2)] = negro
		"tirantes":
			# Camiseta de tirantes: hombros y escote al aire.
			for x in range(-w, w):
				if absi(x * 2 + 1) > 4:
					Voxel.pintar(v, Vector3i(x, 7, -3), Vector3i(x, 8, 2), piel)
			Voxel.pintar(v, Vector3i(-2, 6, -3), Vector3i(1, 8, -3), piel)
		"polo":
			Voxel.pintar(v, Vector3i(-1, 6, -3), Vector3i(0, 8, -3), ropa.darkened(0.15))
			for x in range(-3, 3):
				v[Vector3i(x, 9, -2)] = ropa.lightened(0.15)
			v[Vector3i(-1, 5, -4 if barriga == 0 else zf - 1)] = Color(0.9, 0.9, 0.9)
		"chaleco":
			var chal: Color = a.get("color_chaleco", Color(0.12, 0.12, 0.14))
			Voxel.pintar(v, Vector3i(-w, 0, -6), Vector3i(w - 1, 8, 3), chal, 0.02)
			Voxel.pintar(v, Vector3i(-1, 2, -6), Vector3i(0, 8, -3), ropa)
			for y in [2, 4, 6]:
				v[Vector3i(-1, y, zf - 1)] = Color(0.85, 0.75, 0.3)
		"sudadera":
			Voxel.caja(v, Vector3i(-3, 7, 3), Vector3i(2, 9, 3), ropa.darkened(0.1), 0.03)
			Voxel.pintar(v, Vector3i(-3, 1, zf), Vector3i(2, 3, zf), ropa.darkened(0.12))
			v[Vector3i(-1, 7, -4)] = Color(0.9, 0.9, 0.9)
			v[Vector3i(0, 7, -4)] = Color(0.9, 0.9, 0.9)
		"rayas":
			for y in range(0, 9, 2):
				Voxel.pintar(v, Vector3i(-w, y, -6), Vector3i(w - 1, y, 3), a.get("color_rayas", Color(0.95, 0.95, 0.95)))
		"rayas_verticales":
			for x in range(-w, w):
				if (x + w) % 4 < 2:
					Voxel.pintar(v, Vector3i(x, 0, -6), Vector3i(x, 8, 3), a.get("color_rayas", Color(0.95, 0.95, 0.95)))
		"chandal":
			Voxel.pintar(v, Vector3i(-w, 0, -6), Vector3i(-w, 8, 3), Color(0.95, 0.95, 0.95))
			Voxel.pintar(v, Vector3i(w - 1, 0, -6), Vector3i(w - 1, 8, 3), Color(0.95, 0.95, 0.95))
			Voxel.pintar(v, Vector3i(-1, 0, -6), Vector3i(-1, 8, -3), ropa.darkened(0.3))
		"camisa_abierta":
			var int_col: Color = a.get("color_interior", Color(0.92, 0.92, 0.88))
			Voxel.pintar(v, Vector3i(-2, 0, -6), Vector3i(1, 8, -3), int_col)
		"traje":
			# Chaqueta (color de la ropa) abierta en V: camisa blanca y corbata.
			var camisa := Color(0.96, 0.96, 0.95)
			var corbata: Color = a.get("color_corbata", Color(0.6, 0.12, 0.16))
			for y in range(2, 9):
				var anchura := 1 if y < 5 else 2
				Voxel.pintar(v, Vector3i(-anchura, y, -6), Vector3i(anchura - 1, y, -3), camisa)
			Voxel.pintar(v, Vector3i(-1, 2, -6), Vector3i(0, 8, -3), corbata)
			for y in [1, 3]:
				v[Vector3i(-2, y, zf)] = ropa.lightened(0.35)
			Voxel.pintar(v, Vector3i(w - 3, 6, zf), Vector3i(w - 2, 6, zf), Color(0.95, 0.85, 0.3))
		"luces":
			# Traje de luces (inventado): chaquetilla corta bordada en oro,
			# hombreras y la pañoleta al cuello.
			var oro := Color(0.95, 0.78, 0.3)
			for y in range(0, 9):
				for x in range(-w, w):
					if (x + y) % 3 == 0:
						v[Vector3i(x, y, zf)] = oro
			Voxel.pintar(v, Vector3i(-1, 3, -6), Vector3i(0, 8, -3), Color(0.96, 0.95, 0.92))
			Voxel.pintar(v, Vector3i(-1, 7, -6), Vector3i(0, 8, -3), Color(0.75, 0.12, 0.15))
			for x in [-w, w - 1]:
				Voxel.caja(v, Vector3i(x, 8, -3), Vector3i(x, 9, 2), oro, 0.02)
		"chaleco_obra":
			# Chaleco de obra reflectante sobre la camiseta.
			var chal: Color = a.get("color_chaleco", Color(1.0, 0.5, 0.1))
			Voxel.pintar(v, Vector3i(-w, 0, -6), Vector3i(w - 1, 7, 3), chal, 0.02)
			Voxel.pintar(v, Vector3i(-1, 0, -6), Vector3i(0, 7, -3), ropa)
			for y in [2, 5]:
				for x in range(-w, w):
					for z in range(-6, 4):
						var q := Vector3i(x, y, z)
						if v.has(q) and v[q] != ropa:
							v[q] = Color(0.85, 0.88, 0.9)
	var extras: Array = a.get("extras", [])
	if "jersey_hombros" in extras:
		# Jersey anudado sobre los hombros, con las mangas cruzadas delante.
		var je: Color = a.get("color_jersey", Color(0.85, 0.75, 0.45))
		for x in range(-w, w):
			for z in range(-4, 4):
				v[Vector3i(x, 8, z)] = je if (x + z) % 3 != 0 else je.darkened(0.08)
		Voxel.caja(v, Vector3i(-w, 7, 3), Vector3i(w - 1, 7, 3), je.darkened(0.06), 0.0)
		for y in range(5, 8):
			v[Vector3i(-2 + (7 - y), y, zf - 1)] = je
			v[Vector3i(1 - (7 - y), y, zf - 1)] = je.darkened(0.1)
	if "capa" in extras:
		# Capa larga por la espalda, desde los hombros hasta las corvas.
		var cp: Color = a.get("color_capa", Color(0.8, 0.1, 0.12))
		for x in range(-w - 1, w + 1):
			for y in range(-9, 9):
				v[Vector3i(x, y, 3)] = Voxel.variar(cp if (x + w + 1) % 3 != 0 else cp.darkened(0.08), Vector3i(x, y, 3), 0.02)
		for x in range(-w, w):
			v[Vector3i(x, 9, 2)] = cp.darkened(0.12)
		for z in range(-2, 3):
			v[Vector3i(-w - 1, 8, z)] = cp.darkened(0.1)
			v[Vector3i(w, 8, z)] = cp.darkened(0.1)
	if "pajarita" in extras:
		v[Vector3i(-2, 8, -4)] = Color(0.7, 0.1, 0.12)
		v[Vector3i(1, 8, -4)] = Color(0.7, 0.1, 0.12)
		v[Vector3i(-1, 8, -4)] = Color(0.5, 0.05, 0.08)
		v[Vector3i(0, 8, -4)] = Color(0.5, 0.05, 0.08)
	if "delantal" in extras:
		Voxel.caja(v, Vector3i(-w + 1, 0, zf - 1), Vector3i(w - 2, 4, zf - 1), Color(0.93, 0.93, 0.9), 0.02)
	if "cadena" in extras:
		for x in range(-2, 2):
			v[Vector3i(x, 7, -4 if barriga < 2 else -4)] = Color(0.95, 0.78, 0.25)
		v[Vector3i(-3, 8, -4)] = Color(0.95, 0.78, 0.25)
		v[Vector3i(2, 8, -4)] = Color(0.95, 0.78, 0.25)
	if "trapo_hombro" in extras:
		Voxel.caja(v, Vector3i(w - 3, 7, -4), Vector3i(w - 1, 9, 3), Color(0.9, 0.9, 0.95), 0.02)
		for z in range(-4, 4, 2):
			v[Vector3i(w - 2, 9, z)] = Color(0.3, 0.45, 0.8)
	if "mancha" in extras:
		for p in [Vector3i(1, 3, zf), Vector3i(2, 2, zf), Vector3i(1, 2, zf), Vector3i(-2, 5, zf)]:
			if v.has(p):
				v[p] = ropa.darkened(0.3).lerp(Color(0.55, 0.45, 0.2), 0.4)
	if "dorsal" in extras:
		Voxel.pintar(v, Vector3i(-2, 3, 2), Vector3i(1, 6, 2), Color(0.95, 0.95, 0.95))
	if a.has("numero"):
		_numero(v, str(a.numero), a.get("color_numero", Color(0.95, 0.95, 0.95)), w)
	if a.has("bufanda"):
		# Bufanda de su equipo (inventado): de rayas, al cuello, con una punta
		# colgando por delante.
		var c1: Color = a.bufanda
		var c2: Color = a.get("bufanda_2", Color(0.96, 0.96, 0.94))
		for x in range(-w + 1, w - 1):
			for z in range(-5, 3):
				var q := Vector3i(x, 9, z)
				if absi(x) >= 2 or z <= -4 or z >= 2:
					v[q] = c1 if (x + z) % 3 != 0 else c2
		for y in range(1, 9):
			for x in [-3, -2]:
				v[Vector3i(x, y, -4 - mini(int(a.get("barriga", 0)), 2))] = c1 if (y / 2) % 2 == 0 else c2
	return v


## Cifras de 3x5 vóxeles para los números de las camisetas.
const CIFRAS := {
	"0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
	"2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "011", "001", "111"],
	"4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"],
	"6": ["111", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "111"],
}


## Número grande a la espalda y pequeño delante (en el pecho, a un lado).
static func _numero(v: Dictionary, n: String, col: Color, w: int) -> void:
	var ancho := n.length() * 4 - 1
	var x0 := -int(ancho / 2)
	for k in n.length():
		var f: Array = CIFRAS.get(n[k], CIFRAS["0"])
		for fila in 5:
			for c in 3:
				if str(f[fila])[c] != "1":
					continue
				var x := x0 + k * 4 + c
				var y := 6 - fila
				# Espalda: la cara de atrás (z = 2); vista desde detrás, +X queda a la derecha.
				var qb := Vector3i(x, y, 2)
				if v.has(qb):
					v[qb] = col
	# Delante, el número en pequeño sobre el pecho.
	var xs := w - 3
	for k in n.length():
		for y in [6, 7]:
			for z in range(-7, 0):
				var q := Vector3i(xs - k, y, z)
				if v.has(q):
					v[q] = col
					break


static func pelvis(a: Dictionary) -> Dictionary:
	var v := {}
	var w := ancho_torso(a) - 1
	var pant: Color = a.pantalon
	Voxel.caja(v, Vector3i(-w, 0, -2), Vector3i(w - 1, 1, 2), pant, 0.03, 4)
	var cinturon: Color = a.get("cinturon", pant.darkened(0.35))
	Voxel.pintar(v, Vector3i(-w, 1, -2), Vector3i(w - 1, 1, 2), cinturon)
	if a.get("hebilla", true):
		v[Vector3i(-1, 1, -3)] = Color(0.85, 0.75, 0.35)
		v[Vector3i(0, 1, -3)] = Color(0.85, 0.75, 0.35)
	if "delantal" in a.get("extras", []):
		var z := -3 - mini(int(a.get("barriga", 0)), 2) - 1
		Voxel.caja(v, Vector3i(-w + 1, -4, z), Vector3i(w - 2, 1, z), Color(0.93, 0.93, 0.9), 0.02)
	if a.get("camiseta_larga", false):
		_tela_larga(v, a, w + 1)
	return v


## La camiseta que llega a los pies (El Tapón): la tela tapa pelvis y piernas.
static func _tela_larga(v: Dictionary, a: Dictionary, w: int) -> void:
	var ropa: Color = a.camiseta
	var rayas: Color = a.get("color_rayas", ropa)
	for q: Vector3i in v.keys():
		var c := ropa
		if a.get("ropa", "") == "rayas_verticales" and (q.x + w) % 4 < 2:
			c = rayas
		v[q] = Voxel.variar(c, q, 0.02)


static func brazo(a: Dictionary, derecho: bool) -> Dictionary:
	var v := {}
	var piel: Color = a.piel
	var manga: Color = a.get("color_manga", a.camiseta)
	var tipo: String = a.get("manga", "corta")
	var grosor := 1 if int(a.get("ancho", 0)) < 2 else 2
	Voxel.caja(v, Vector3i(-1, -5, -1), Vector3i(grosor, -1, 1), piel, 0.02, 9)
	match tipo:
		"larga":
			Voxel.pintar(v, Vector3i(-1, -5, -1), Vector3i(grosor, -1, 1), manga, 0.03)
		"corta":
			Voxel.pintar(v, Vector3i(-1, -2, -1), Vector3i(grosor, -1, 1), manga, 0.03)
			Voxel.pintar(v, Vector3i(-1, -3, -1), Vector3i(grosor, -3, 1), manga.darkened(0.1), 0.0)
	if "tatuaje" in a.get("extras", []) and derecho:
		v[Vector3i(grosor, -4, 0)] = Color(0.2, 0.3, 0.55)
		v[Vector3i(grosor, -3, 0)] = Color(0.2, 0.3, 0.55)
	return v


static func antebrazo(a: Dictionary) -> Dictionary:
	var v := {}
	var piel: Color = a.piel
	var grosor := 1 if int(a.get("ancho", 0)) < 2 else 2
	Voxel.caja(v, Vector3i(-1, -4, -1), Vector3i(grosor, -1, 1), piel, 0.02, 11)
	if a.get("manga", "corta") == "larga":
		var manga: Color = a.get("color_manga", a.camiseta)
		Voxel.pintar(v, Vector3i(-1, -3, -1), Vector3i(grosor, -1, 1), manga, 0.03)
		Voxel.pintar(v, Vector3i(-1, -3, -1), Vector3i(grosor, -3, 1), manga.darkened(0.15))
	return v


## Puño desnudo o guante, de 4×4×4, colgando de la muñeca (pivote arriba).
static func mano(a: Dictionary, derecho: bool) -> Dictionary:
	var v := {}
	var col: Color = a.get("color_guante", a.piel)
	var es_guante := a.has("color_guante")
	if not derecho and a.has("guante_solo"):
		# Un solo guante (El del Golf), en la mano izquierda.
		col = a.guante_solo
		es_guante = true
	if derecho and a.has("guante_derecho"):
		# Un puño dorado y más grande (el jefe de Superhéroes), con remaches.
		var oro: Color = a.guante_derecho
		Voxel.caja(v, Vector3i(-3, -5, -3), Vector3i(2, 0, 2), oro, 0.04, 13)
		Voxel.caja(v, Vector3i(-3, 0, -3), Vector3i(2, 1, 2), oro.darkened(0.2), 0.02)
		for x in [-2, 0, 2]:
			v[Vector3i(x, -5, -4)] = oro.lightened(0.35)
		return v
	Voxel.caja(v, Vector3i(-2, -4, -2), Vector3i(1, -1, 1), col, 0.03, 13)
	if es_guante:
		Voxel.caja(v, Vector3i(-2, -1, -2), Vector3i(1, 0, 1), Color(0.95, 0.95, 0.92), 0.02)
		Voxel.caja(v, Vector3i(-3 if not derecho else 2, -3, -2), Vector3i(-3 if not derecho else 2, -2, -1), col.darkened(0.08), 0.02)
	else:
		# Nudillos y pulgar
		for x in range(-2, 2):
			v[Vector3i(x, -4, -2)] = col.darkened(0.12) if x % 2 == 0 else col
		var xp := 2 if derecho else -3
		Voxel.caja(v, Vector3i(xp, -3, -2), Vector3i(xp, -2, -1), col.darkened(0.05), 0.0)
	return v


static func muslo(a: Dictionary) -> Dictionary:
	var v := {}
	var pant: Color = a.pantalon
	var gr := 1 if int(a.get("ancho", 0)) < 2 else 2
	Voxel.caja(v, Vector3i(-1, -5, -1), Vector3i(gr, -1, 1), pant, 0.03, 15)
	if a.get("pantalon_corto", false):
		Voxel.pintar(v, Vector3i(-1, -5, -1), Vector3i(gr, -4, 1), a.piel, 0.02)
	if a.get("minifalda", false):
		# Minifalda: solo el arranque del muslo, algo más ancho; el resto, pierna.
		Voxel.pintar(v, Vector3i(-1, -5, -1), Vector3i(gr, -2, 1), a.piel, 0.02)
		Voxel.caja(v, Vector3i(-2, -2, -2), Vector3i(gr + 1, -1, 2), a.pantalon, 0.02)
	if a.has("cuadros"):
		# Manta de cuadros sobre las rodillas (el maestro de Superhéroes).
		var cu: Color = a.cuadros
		for q: Vector3i in v.keys():
			if (q.y + 10) % 3 == 0 or (q.x + q.z + 4) % 3 == 0:
				v[q] = cu
	if a.get("pantalon_roto", false):
		# Pantalón hecho jirones por abajo.
		for x in range(-1, gr + 1):
			if x % 2 == 0:
				for z in range(-1, 2):
					v.erase(Vector3i(x, -5, z))
	if a.get("camiseta_larga", false):
		# Faldón ancho: la camiseta cae por fuera de las piernas.
		Voxel.caja(v, Vector3i(-2, -5, -2), Vector3i(gr + 1, -1, 2), a.camiseta, 0.02)
		_tela_larga(v, a, 3)
	return v


static func espinilla(a: Dictionary, derecha: bool = true) -> Dictionary:
	var v := {}
	var pant: Color = a.pantalon
	var zap: Color = a.get("zapatos", Color(0.15, 0.12, 0.1))
	if not derecha:
		zap = a.get("zapatos_i", zap)
	var gr := 1 if int(a.get("ancho", 0)) < 2 else 2
	Voxel.caja(v, Vector3i(-1, -6, -1), Vector3i(gr, -1, 1), pant, 0.03, 17)
	if a.get("pantalon_corto", false) or a.get("minifalda", false) or a.get("pantalon_roto", false):
		Voxel.pintar(v, Vector3i(-1, -6, -1), Vector3i(gr, -1, 1), a.piel, 0.02)
	if a.get("botas", false):
		# Botas altas hasta media espinilla.
		Voxel.pintar(v, Vector3i(-1, -6, -1), Vector3i(gr, -3, 1), zap, 0.02)
		Voxel.caja(v, Vector3i(-1, -3, -2), Vector3i(gr, -3, 2), zap.darkened(0.1), 0.0)
	if a.has("medias"):
		# Medias de fútbol hasta debajo de la rodilla.
		Voxel.pintar(v, Vector3i(-1, -6, -1), Vector3i(gr, -2, 1), a.medias, 0.02)
		Voxel.pintar(v, Vector3i(-1, -2, -1), Vector3i(gr, -2, 1), (a.medias as Color).darkened(0.2), 0.0)
	if a.get("camiseta_larga", false):
		Voxel.caja(v, Vector3i(-2, -4, -2), Vector3i(gr + 1, -1, 2), a.camiseta, 0.02)
		var vv := {}
		for q: Vector3i in v.keys():
			if q.y >= -4:
				vv[q] = v[q]
		_tela_larga(vv, a, 3)
		for q: Vector3i in vv.keys():
			v[q] = vv[q]
	if a.get("rodilleras", false):
		# Rodilleras gigantes de portero.
		Voxel.caja(v, Vector3i(-2, -3, -3), Vector3i(gr + 1, 0, -2), Color(0.92, 0.92, 0.9), 0.03)
		Voxel.pintar(v, Vector3i(-2, -2, -3), Vector3i(gr + 1, -2, -3), Color(0.2, 0.2, 0.22), 0.0)
	# Zapato con puntera hacia delante
	Voxel.caja(v, Vector3i(-1, -6, -3), Vector3i(gr, -5, 1), zap, 0.02, 19)
	Voxel.pintar(v, Vector3i(-1, -6, -3), Vector3i(gr, -6, 1), zap.darkened(0.35))
	if a.get("chanclas", false):
		Voxel.pintar(v, Vector3i(-1, -5, -3), Vector3i(gr, -5, -2), a.piel)
	return v
