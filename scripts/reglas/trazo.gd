class_name Trazo
extends RefCounted
## Reconoce trazos simples del ratón (en píxeles de pantalla) para lanzar
## técnicas en cámara lenta. Lógica pura para poder probarla.
## Formas que reconoce: líneas («arriba», «abajo», «izquierda», «derecha») y
## curvas («u», «u_invertida», «ocho», «zigzag», «estrella»: estrella de cinco
## puntas con su círculo, de un solo trazo).
## Las curvas solo se comparan con las formas candidatas (las de las técnicas
## equipadas), para que no se confundan con otras que no se pueden lanzar.

const MAL_HECHO := "?"

var puntos: PackedVector2Array = PackedVector2Array()
var ultimo: PackedVector2Array = PackedVector2Array()  ## el último trazo cerrado
var clics: Array[String] = []
var _pos := Vector2.ZERO


func empezar() -> void:
	puntos.clear()
	clics.clear()
	_pos = Vector2.ZERO


func activo() -> bool:
	return puntos.size() > 1


## Añade movimiento del ratón. Solo se dibuja con el clic pulsado; el
## trazo se cierra al soltarlo. Devuelve la forma reconocida al cerrarse,
## "" si sigue abierto (o no hay trazo), o MAL_HECHO si se ha dibujado algo
## de verdad pero no es ninguna forma. candidatas: las formas con las que se
## compara (vacío = todas).
func mover(delta_raton: Vector2, pulsado: bool, candidatas: Array = []) -> String:
	if pulsado:
		if puntos.is_empty():
			puntos.append(_pos)
		if delta_raton.length() > 0.5:
			_pos += delta_raton
			puntos.append(_pos)
		return ""
	if puntos.size() < 2:
		empezar()  # clic sin arrastrar: no cuenta
		return ""
	ultimo = puntos.duplicate()
	var forma := reconocer(puntos, Numeros.f("tecnicas", "longitud_minima_trazo"), candidatas)
	var largo := puntos[puntos.size() - 1].distance_to(puntos[0])
	var recorrido := 0.0
	for k in range(1, puntos.size()):
		recorrido += puntos[k].distance_to(puntos[k - 1])
	empezar()
	if forma == "" and maxf(largo, recorrido) >= Numeros.f("tecnicas", "trazo_minimo_para_avisar"):
		return MAL_HECHO
	return forma


func clic(lado: String) -> void:
	clics.append(lado)


static func reconocer(p: PackedVector2Array, longitud_minima: float, candidatas: Array = []) -> String:
	# Primero las curvas candidatas: una U muy abierta también es casi una línea
	# a un lado, y si hay una técnica de U equipada se entiende que es la U.
	var curva := reconocer_curva(p, longitud_minima, candidatas)
	if curva != "":
		return curva
	return _reconocer_linea(p, longitud_minima)


static func _reconocer_linea(p: PackedVector2Array, longitud_minima: float) -> String:
	if p.size() < 2:
		return ""
	var total := p[p.size() - 1] - p[0]
	if total.length() < longitud_minima:
		return ""
	# Debe ser bastante recto: el recorrido no puede ser mucho mayor que la distancia.
	var recorrido := 0.0
	for k in range(1, p.size()):
		recorrido += p[k].distance_to(p[k - 1])
	if recorrido > total.length() * 1.6:
		return ""
	if absf(total.y) > absf(total.x) * 1.5:
		return "arriba" if total.y < 0.0 else "abajo"
	if absf(total.x) > absf(total.y) * 1.5:
		return "derecha" if total.x > 0.0 else "izquierda"
	return ""



# --- Curvas -----------------------------------------------------------------
const CURVAS := ["u", "u_invertida", "ocho", "zigzag", "estrella"]
const MUESTRAS := 48
const MUESTRAS_ESTRELLA := 120  ## la estrella con círculo es muy larga: más puntos


static func _muestras(forma: String) -> int:
	return MUESTRAS_ESTRELLA if forma == "estrella" else MUESTRAS

static var _plantillas := {}


## Compara el trazo con las curvas candidatas (o con todas) y devuelve la que
## más se parece, si se parece lo bastante. Se compara la forma ajustada a una
## caja (ancho y alto por separado) y en los dos sentidos de dibujo.
static func reconocer_curva(p: PackedVector2Array, longitud_minima: float, candidatas: Array = []) -> String:
	if p.size() < 4:
		return ""
	var caja := Rect2(p[0], Vector2.ZERO)
	for q in p:
		caja = caja.expand(q)
	# Una línea algo torcida no es una curva: la caja debe tener algo de alto y de ancho.
	if maxf(caja.size.x, caja.size.y) < longitud_minima or minf(caja.size.x, caja.size.y) < longitud_minima * 0.25 \
			or minf(caja.size.x, caja.size.y) < maxf(caja.size.x, caja.size.y) * Numeros.f("tecnicas", "proporcion_minima_curva"):
		return ""
	var remuestreados := {}
	var lista: Array = CURVAS if candidatas.is_empty() else candidatas.filter(func(c: String) -> bool: return c in CURVAS)
	var mejor := ""
	var mejor_d := INF
	for forma: String in lista:
		var n := _muestras(forma)
		if not remuestreados.has(n):
			remuestreados[n] = _normalizar(_remuestrear(p, n))
		var d := distancia_a(remuestreados[n], forma)
		if d < _tolerancia(forma) and d < mejor_d:
			mejor = forma
			mejor_d = d
	return mejor


static func _tolerancia(forma: String) -> float:
	# El 8 es más difícil de dibujar: se le deja más margen ([DOC] «sé tolerante»).
	if forma == "zigzag":
		return Numeros.f("tecnicas", "tolerancia_zigzag")
	if forma == "estrella":
		return Numeros.f("tecnicas", "tolerancia_estrella")
	return Numeros.f("tecnicas", "tolerancia_ocho") if forma == "ocho" else Numeros.f("tecnicas", "tolerancia_curva")


## Distancia media (en la caja normalizada de -1 a 1) a la plantilla más
## parecida de esa forma. r: el trazo ya remuestreado (con _muestras(forma)) y
## normalizado; si trae otro número de puntos, se remuestrea aquí.
static func distancia_a(r: PackedVector2Array, forma: String) -> float:
	if r.size() != _muestras(forma):
		r = _normalizar(_remuestrear(r, _muestras(forma)))
	var mejor := INF
	for t: PackedVector2Array in _plantillas_de(forma):
		mejor = minf(mejor, _distancia(r, t))
	return mejor


static func _distancia(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var d := 0.0
	for k in a.size():
		d += a[k].distance_to(b[k])
	return d / a.size()


static func _plantillas_de(forma: String) -> Array:
	if _plantillas.has(forma):
		return _plantillas[forma]
	var base: Array = []
	match forma:
		"u", "u_invertida":
			var s := 1.0 if forma == "u" else -1.0
			# U redonda (media elipse), U de patas rectas y U en forma de V suave.
			var redonda := PackedVector2Array()
			var patas := PackedVector2Array()
			var parabola := PackedVector2Array()
			for k in 64:
				var t := float(k) / 63.0
				var ang := PI * t
				redonda.append(Vector2(-cos(ang), s * (sin(ang) * 2.0 - 1.0)))
				parabola.append(Vector2(t * 2.0 - 1.0, s * (1.0 - 2.0 * pow(t * 2.0 - 1.0, 2.0))))
			patas.append(Vector2(-1, -s))
			patas.append(Vector2(-1, s * 0.2))
			for k in 32:
				var ang := PI * float(k) / 31.0
				patas.append(Vector2(-cos(ang), s * (0.2 + sin(ang) * 0.8)))
			patas.append(Vector2(1, -s))
			base = [redonda, patas, parabola]
		"zigzag":
			# Zigzag de lado a lado: de 3 a 6 tramos, empezando hacia arriba o
			# hacia abajo (y los dos sentidos, más abajo). También la Z.
			for tramos in [3, 4, 5, 6]:
				for sube in [1.0, -1.0]:
					var z := PackedVector2Array()
					for k in tramos + 1:
						z.append(Vector2(-1.0 + 2.0 * k / tramos, sube * (1.0 if k % 2 == 0 else -1.0)))
					base.append(z)
			base.append(PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]))
			base.append(PackedVector2Array([Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]))
		"ocho":
			# Ocho vertical empezando arriba; se prueban todos los puntos de
			# partida y los dos sentidos, porque cada uno lo dibuja a su manera.
			var o := PackedVector2Array()
			for k in 96:
				var t := TAU * float(k) / 96.0
				o.append(Vector2(sin(2.0 * t) * 0.5, -cos(t)))
			for inicio in range(0, 96, 12):
				var rot := PackedVector2Array()
				for k in 97:
					rot.append(o[(inicio + k) % 96])
				base.append(rot)
				var esp := PackedVector2Array()
				for q in rot:
					esp.append(Vector2(-q.x, q.y))
				base.append(esp)
		"estrella":
			# Estrella de cinco puntas y su círculo, de un trazo ([DOC] Fantasma):
			# desde cualquier punta, la estrella en los dos sentidos y el
			# círculo en los dos sentidos, primero la estrella o primero el
			# círculo (al revés de dibujo se añade más abajo).
			var puntas: Array[Vector2] = []
			for k in 5:
				var a := -PI / 2.0 + TAU * k / 5.0
				puntas.append(Vector2(cos(a), sin(a)))
			for inicio in 5:
				for paso in [2, 3]:  # saltando una punta, hacia un lado o hacia el otro
					for giro_radio in [[1.0, 1.0], [-1.0, 1.0], [1.0, 0.85], [-1.0, 0.85], [1.0, 1.15], [-1.0, 1.15]]:
						# (el círculo a mano sale más pequeño o más grande que la estrella)
						var giro: float = giro_radio[0]
						var radio: float = giro_radio[1]
						var estrella := PackedVector2Array()
						for k in 6:
							estrella.append(puntas[(inicio + paso * k) % 5])
						var a0 := -PI / 2.0 + TAU * inicio / 5.0
						var circulo := PackedVector2Array()
						for k in range(1, 41):
							var a: float = a0 + giro * TAU * k / 40.0
							circulo.append(Vector2(cos(a), sin(a)) * radio)
						var una := estrella.duplicate()
						una.append_array(circulo)
						# Primero el círculo (desde esa punta) y luego la estrella.
						var otra := PackedVector2Array([puntas[inicio]])
						otra.append_array(circulo)
						otra.append_array(estrella.slice(1))
						# Y algo girada, como sale a mano.
						for grados in [0.0, 12.0, -12.0]:
							for ruta: PackedVector2Array in [una, otra]:
								var girada := PackedVector2Array()
								for q in ruta:
									girada.append(q.rotated(deg_to_rad(grados)))
								base.append(_rellenar(girada))
	var lista: Array = []
	for b: PackedVector2Array in base:
		var r := _normalizar(_remuestrear(b, _muestras(forma)))
		lista.append(r)
		var inv := r.duplicate()
		inv.reverse()
		lista.append(inv)
	_plantillas[forma] = lista
	return lista


## Pone puntos intermedios en los tramos rectos largos (para que la
## plantilla se reparta bien al remuestrear).
static func _rellenar(p: PackedVector2Array) -> PackedVector2Array:
	var r := PackedVector2Array([p[0]])
	for k in range(1, p.size()):
		var n := maxi(int(p[k].distance_to(p[k - 1]) / 0.05), 1)
		for s in range(1, n + 1):
			r.append(p[k - 1].lerp(p[k], float(s) / n))
	return r


## Reparte n puntos a la misma distancia a lo largo del trazo.
static func _remuestrear(p: PackedVector2Array, n: int) -> PackedVector2Array:
	var total := 0.0
	for k in range(1, p.size()):
		total += p[k].distance_to(p[k - 1])
	var paso := total / float(n - 1)
	var r := PackedVector2Array([p[0]])
	var acum := 0.0
	var prev := p[0]
	var k := 1
	while k < p.size() and r.size() < n:
		var d := prev.distance_to(p[k])
		if d > 0.0 and acum + d >= paso:
			var q := prev + (p[k] - prev) * ((paso - acum) / d)
			r.append(q)
			prev = q
			acum = 0.0
		else:
			acum += d
			prev = p[k]
			k += 1
	while r.size() < n:
		r.append(p[p.size() - 1])
	return r


## Ajusta el trazo a la caja de -1 a 1 (ancho y alto por separado).
static func _normalizar(p: PackedVector2Array) -> PackedVector2Array:
	var caja := Rect2(p[0], Vector2.ZERO)
	for q in p:
		caja = caja.expand(q)
	var c := caja.get_center()
	var tx := maxf(caja.size.x * 0.5, 0.001)
	var ty := maxf(caja.size.y * 0.5, 0.001)
	var r := PackedVector2Array()
	for q in p:
		r.append(Vector2((q.x - c.x) / tx, (q.y - c.y) / ty))
	return r
