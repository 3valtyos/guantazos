class_name Edificios
extends RefCounted
## Fachadas de ciudad española hechas con cajas: zócalo, bajos con toldos,
## ventanas con persianas, balcones con geranios, cornisa y azotea.

const FACHADAS := [
	Color(0.88, 0.7, 0.45), Color(0.8, 0.48, 0.34), Color(0.94, 0.88, 0.75),
	Color(0.93, 0.67, 0.55), Color(0.92, 0.9, 0.85), Color(0.94, 0.79, 0.42),
	Color(0.62, 0.76, 0.69), Color(0.85, 0.6, 0.62),
]
const PERSIANAS := [Color(0.25, 0.45, 0.3), Color(0.45, 0.28, 0.18), Color(0.85, 0.85, 0.82), Color(0.3, 0.35, 0.5)]
const TOLDOS := [Color(0.75, 0.15, 0.15), Color(0.15, 0.45, 0.3), Color(0.2, 0.3, 0.6), Color(0.85, 0.55, 0.15)]
const VIDRIO := Color(0.16, 0.2, 0.28)
const HIERRO := Color(0.12, 0.11, 0.12)
const PIEDRA := Color(0.55, 0.52, 0.5)

const ALTO_BAJO := 3.6
const ALTO_PLANTA := 3.0


## Edificio en caja (x0..x1, z0..z1). caras: lista de lados con fachada:
## "n" (-Z), "s" (+Z), "o" (-X), "e" (+X).
static func edificio(mc: MallaCajas, x0: float, z0: float, x1: float, z1: float, plantas: int, caras: Array, semilla: int, paleta: Array = []) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var colores: Array = paleta if not paleta.is_empty() else FACHADAS
	var col: Color = colores[r.randi() % colores.size()]
	var pers: Color = PERSIANAS[r.randi() % PERSIANAS.size()]
	var alto := ALTO_BAJO + plantas * ALTO_PLANTA
	mc.caja(Vector3(x0, 0, z0), Vector3(x1 - x0, alto, z1 - z0), col, true, 0.12)
	# Cornisa y pretil
	mc.caja(Vector3(x0 - 0.15, alto - 0.35, z0 - 0.15), Vector3(x1 - x0 + 0.3, 0.3, z1 - z0 + 0.3), col.lightened(0.15))
	mc.caja(Vector3(x0, alto, z0), Vector3(x1 - x0, 0.6, 0.25), col.darkened(0.08))
	mc.caja(Vector3(x0, alto, z1 - 0.25), Vector3(x1 - x0, 0.6, 0.25), col.darkened(0.08))
	mc.caja(Vector3(x0, alto, z0), Vector3(0.25, 0.6, z1 - z0), col.darkened(0.08))
	mc.caja(Vector3(x1 - 0.25, alto, z0), Vector3(0.25, 0.6, z1 - z0), col.darkened(0.08))
	if r.randf() < 0.5:
		mc.caja(Vector3(lerpf(x0, x1, 0.3), alto, lerpf(z0, z1, 0.4)), Vector3(1.2, 1.4, 1.2), Color(0.8, 0.8, 0.78))
	for lado: String in caras:
		var a: Vector3
		var eje: Vector3
		var n: Vector3
		var largo: float
		match lado:
			"n":
				a = Vector3(x0, 0, z0); eje = Vector3(1, 0, 0); n = Vector3(0, 0, -1); largo = x1 - x0
			"s":
				a = Vector3(x1, 0, z1); eje = Vector3(-1, 0, 0); n = Vector3(0, 0, 1); largo = x1 - x0
			"o":
				a = Vector3(x0, 0, z1); eje = Vector3(0, 0, -1); n = Vector3(-1, 0, 0); largo = z1 - z0
			_:
				a = Vector3(x1, 0, z0); eje = Vector3(0, 0, 1); n = Vector3(1, 0, 0); largo = z1 - z0
		_fachada(mc, a, eje, n, largo, plantas, col, pers, r)


static func _c(mc: MallaCajas, a: Vector3, eje: Vector3, n: Vector3, s0: float, ancho: float, y0: float, alto: float, d0: float, d1: float, col: Color) -> void:
	var p1 := a + eje * s0 + n * d0 + Vector3(0, y0, 0)
	var p2 := a + eje * (s0 + ancho) + n * d1 + Vector3(0, y0 + alto, 0)
	var desde := Vector3(minf(p1.x, p2.x), minf(p1.y, p2.y), minf(p1.z, p2.z))
	mc.caja(desde, (p2 - p1).abs(), col, true)


static func _fachada(mc: MallaCajas, a: Vector3, eje: Vector3, n: Vector3, largo: float, plantas: int, col: Color, pers: Color, r: RandomNumberGenerator) -> void:
	# Zócalo de piedra
	_c(mc, a, eje, n, 0, largo, 0, 0.9, 0, 0.06, PIEDRA)
	# Bajos: escaparates y puertas con toldo
	var huecos := maxi(1, int(largo / 4.2))
	var paso := largo / huecos
	for k in huecos:
		var s := k * paso + paso * 0.18
		var w := paso * 0.64
		_c(mc, a, eje, n, s - 0.12, w + 0.24, 0.0, 3.0, 0, 0.05, col.darkened(0.25))
		_c(mc, a, eje, n, s, w, 0.15, 2.7, 0, 0.07, VIDRIO)
		if r.randf() < 0.55:
			var t: Color = TOLDOS[r.randi() % TOLDOS.size()]
			for f in 4:
				var tc := t if f % 2 == 0 else Color(0.95, 0.93, 0.88)
				_c(mc, a, eje, n, s - 0.1 + f * (w + 0.2) / 4.0, (w + 0.2) / 4.0, 3.05 - 0.1, 0.12, 0.05, 1.1, tc)
			_c(mc, a, eje, n, s - 0.1, w + 0.2, 2.8, 0.25, 1.0, 1.15, t.darkened(0.1))
	# Plantas: ventanas con persianas y balcones
	for p in plantas:
		var y := ALTO_BAJO + p * ALTO_PLANTA
		_c(mc, a, eje, n, 0, largo, y - 0.12, 0.14, 0, 0.1, col.lightened(0.1))
		var nv := maxi(1, int(largo / 3.1))
		var pv := largo / nv
		for k in nv:
			var s := k * pv + pv * 0.28
			var w := pv * 0.44
			_c(mc, a, eje, n, s - 0.1, w + 0.2, y + 0.45, 1.95, 0, 0.04, col.lightened(0.2))
			_c(mc, a, eje, n, s, w, y + 0.55, 1.75, 0, 0.06, VIDRIO)
			var bajada := r.randf()
			if bajada < 0.6:
				_c(mc, a, eje, n, s, w, y + 0.55 + 1.75 * (1.0 - bajada), 1.75 * bajada, 0, 0.08, pers)
			if r.randf() < 0.4:
				# Luz encendida dentro
				_c(mc, a, eje, n, s + w * 0.2, w * 0.6, y + 0.8, 0.4, 0, 0.07, Color(1.0, 0.85, 0.5) * 1.6)
			if r.randf() < 0.45:
				_c(mc, a, eje, n, s - 0.25, w + 0.5, y + 0.3, 0.12, 0, 0.6, PIEDRA.lightened(0.1))
				_c(mc, a, eje, n, s - 0.25, w + 0.5, y + 0.42, 0.06, 0.55, 0.6, HIERRO)
				_c(mc, a, eje, n, s - 0.25, w + 0.5, y + 1.15, 0.06, 0.55, 0.6, HIERRO)
				for b in int((w + 0.5) / 0.22):
					_c(mc, a, eje, n, s - 0.25 + b * 0.22, 0.04, y + 0.42, 0.75, 0.56, 0.6, HIERRO)
				if r.randf() < 0.7:
					for m in 2:
						var ms := s + m * (w * 0.6)
						_c(mc, a, eje, n, ms, 0.25, y + 0.42, 0.2, 0.3, 0.5, Color(0.7, 0.35, 0.22))
						_c(mc, a, eje, n, ms - 0.03, 0.31, y + 0.62, 0.16, 0.28, 0.52, Color(0.25, 0.55, 0.25))
						_c(mc, a, eje, n, ms + 0.05, 0.15, y + 0.74, 0.08, 0.32, 0.46, Color(0.9, 0.15, 0.2))


# ---------------------------------------------------------------------
#  Mobiliario urbano
# ---------------------------------------------------------------------

static func farola(mc: MallaCajas, p: Vector3) -> void:
	mc.caja(p + Vector3(-0.12, 0, -0.12), Vector3(0.24, 0.3, 0.24), HIERRO)
	mc.caja(p + Vector3(-0.06, 0, -0.06), Vector3(0.12, 3.6, 0.12), HIERRO)
	mc.caja(p + Vector3(-0.22, 3.6, -0.22), Vector3(0.44, 0.08, 0.44), HIERRO)
	mc.caja(p + Vector3(-0.17, 3.68, -0.17), Vector3(0.34, 0.42, 0.34), Color(1.0, 0.88, 0.55) * 2.2)
	mc.caja(p + Vector3(-0.25, 4.1, -0.25), Vector3(0.5, 0.1, 0.5), HIERRO)


static func banco(mc: MallaCajas, p: Vector3, girado: bool) -> void:
	var w := Vector3(1.8, 0, 0.5) if not girado else Vector3(0.5, 0, 1.8)
	var madera := Color(0.6, 0.38, 0.2)
	mc.caja(p + Vector3(0, 0.42, 0), Vector3(w.x, 0.08, w.z), madera)
	if not girado:
		mc.caja(p + Vector3(0, 0.55, w.z - 0.08), Vector3(w.x, 0.4, 0.08), madera)
		mc.caja(p + Vector3(0.1, 0, 0.1), Vector3(0.08, 0.42, 0.3), HIERRO)
		mc.caja(p + Vector3(w.x - 0.18, 0, 0.1), Vector3(0.08, 0.42, 0.3), HIERRO)
	else:
		mc.caja(p + Vector3(w.x - 0.08, 0.55, 0), Vector3(0.08, 0.4, w.z), madera)
		mc.caja(p + Vector3(0.1, 0, 0.1), Vector3(0.3, 0.42, 0.08), HIERRO)
		mc.caja(p + Vector3(0.1, 0, w.z - 0.18), Vector3(0.3, 0.42, 0.08), HIERRO)


static func arbol(mc: MallaCajas, p: Vector3, semilla: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	mc.caja(p + Vector3(-0.6, 0, -0.6), Vector3(1.2, 0.12, 1.2), Color(0.35, 0.25, 0.18))
	mc.caja(p + Vector3(-0.15, 0, -0.15), Vector3(0.3, 2.4, 0.3), Color(0.42, 0.3, 0.2))
	var verde := Color(0.32, 0.55, 0.28).lerp(Color(0.45, 0.62, 0.3), r.randf())
	mc.caja(p + Vector3(-1.2, 2.2, -1.2), Vector3(2.4, 1.6, 2.4), verde)
	mc.caja(p + Vector3(-0.8, 3.8, -0.8), Vector3(1.6, 0.8, 1.6), verde.lightened(0.1))
	mc.caja(p + Vector3(-1.5, 2.6, -0.6), Vector3(3.0, 0.9, 1.2), verde.darkened(0.08))


static func coche(mc: MallaCajas, p: Vector3, girado: bool, semilla: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var cols := [Color(0.8, 0.15, 0.15), Color(0.9, 0.9, 0.88), Color(0.2, 0.35, 0.6), Color(0.15, 0.15, 0.17), Color(0.95, 0.75, 0.2)]
	var c: Color = cols[r.randi() % cols.size()]
	var largo := 4.0
	var ancho := 1.7
	var tam := Vector3(largo, 0, ancho) if not girado else Vector3(ancho, 0, largo)
	mc.caja(p + Vector3(0, 0.3, 0), Vector3(tam.x, 0.7, tam.z), c, true, 0.2)
	var techo_off := Vector3(0.9, 0, 0.12) if not girado else Vector3(0.12, 0, 0.9)
	var techo_tam := Vector3(2.0, 0, ancho - 0.24) if not girado else Vector3(ancho - 0.24, 0, 2.0)
	mc.caja(p + techo_off + Vector3(0, 1.0, 0), Vector3(techo_tam.x, 0.55, techo_tam.z), VIDRIO)
	mc.caja(p + techo_off + Vector3(0.05, 1.5, 0.05), Vector3(techo_tam.x - 0.1, 0.1, techo_tam.z - 0.1), c)
	for k in 4:
		var fx := 0.5 if k % 2 == 0 else largo - 1.1
		var fz := -0.05 if k < 2 else ancho - 0.25
		var rp := Vector3(fx, 0, fz) if not girado else Vector3(fz, 0, fx)
		var rt := Vector3(0.6, 0.6, 0.3) if not girado else Vector3(0.3, 0.6, 0.6)
		mc.caja(p + rp, rt, Color(0.08, 0.08, 0.08))


static func contenedor(mc: MallaCajas, p: Vector3) -> void:
	mc.caja(p, Vector3(1.6, 1.2, 1.0), Color(0.25, 0.42, 0.28), true, 0.2)
	mc.caja(p + Vector3(-0.05, 1.2, -0.05), Vector3(1.7, 0.12, 1.1), Color(0.2, 0.34, 0.22))


## Edificio a medio construir (Obras): forjados de hormigón, pilares,
## algún tramo de ladrillo y la red verde de seguridad.
static func en_obras(mc: MallaCajas, x0: float, z0: float, x1: float, z1: float, plantas: int, semilla: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var hormigon := Color(0.62, 0.6, 0.57)
	var ladrillo := Color(0.72, 0.38, 0.26)
	var red := Color(0.2, 0.5, 0.3)
	var alto := ALTO_BAJO + plantas * ALTO_PLANTA
	# Núcleo cerrado (para que no se vea a través) algo metido hacia dentro
	mc.caja(Vector3(x0 + 0.8, 0, z0 + 0.8), Vector3(maxf(x1 - x0 - 1.6, 0.2), alto - 0.4, maxf(z1 - z0 - 1.6, 0.2)), ladrillo.darkened(0.35))
	var y := 0.0
	for p in plantas + 1:
		y = 0.0 if p == 0 else ALTO_BAJO + (p - 1) * ALTO_PLANTA
		mc.caja(Vector3(x0, y, z0), Vector3(x1 - x0, 0.3, z1 - z0), hormigon, false)
	# Pilares
	var x := x0
	while x <= x1 + 0.01:
		for z in [z0, z1 - 0.35]:
			mc.caja(Vector3(minf(x, x1 - 0.35), 0, z), Vector3(0.35, alto, 0.35), hormigon.darkened(0.1))
		x += 4.0
	var z2 := z0
	while z2 <= z1 + 0.01:
		for xx in [x0, x1 - 0.35]:
			mc.caja(Vector3(xx, 0, minf(z2, z1 - 0.35)), Vector3(0.35, alto, 0.35), hormigon.darkened(0.1))
		z2 += 4.0
	# Tramos de ladrillo y red de seguridad en las fachadas
	for p in plantas:
		var yb := ALTO_BAJO + p * ALTO_PLANTA if p > 0 else 0.3
		var h := ALTO_PLANTA - 0.3 if p > 0 else ALTO_BAJO - 0.3
		if r.randf() < 0.5:
			mc.caja(Vector3(x0 + 0.1, yb, z0 + 0.1), Vector3((x1 - x0) * r.randf_range(0.3, 0.8), h * r.randf_range(0.4, 1.0), 0.2), ladrillo)
		if r.randf() < 0.5:
			mc.caja(Vector3(x0 + 0.1, yb, z1 - 0.3), Vector3((x1 - x0) * r.randf_range(0.3, 0.8), h * r.randf_range(0.4, 1.0), 0.2), ladrillo)
		if r.randf() < 0.35:
			mc.caja(Vector3(x0 - 0.15, yb, z0 - 0.15), Vector3(x1 - x0 + 0.3, h, 0.05), red)
