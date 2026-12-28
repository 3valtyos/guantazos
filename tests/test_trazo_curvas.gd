extends Prueba
## Trazos curvos de las técnicas nuevas: U (La Ovación), U invertida (Lluvia
## de caramelos), 8 (La Bandeja) y zigzag (Puño al suelo). No deben
## confundirse entre sí ni con las líneas rectas de los capítulos 1 a 3.

const TODAS := ["u", "u_invertida", "ocho", "zigzag", "estrella"]


## Trazo de prueba a partir de una función t (0..1) -> punto, con temblor.
static func _trazo(f: Callable, n: int, semilla: int, temblor: float = 4.0) -> PackedVector2Array:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var p := PackedVector2Array()
	for k in n:
		var q: Vector2 = f.call(float(k) / float(n - 1))
		p.append(q + Vector2(r.randf_range(-temblor, temblor), r.randf_range(-temblor, temblor)))
	return p


static func u(ancho: float, alto: float, abajo: bool, al_reves: bool) -> Callable:
	return func(t: float) -> Vector2:
		var tt := 1.0 - t if al_reves else t
		var ang := PI * tt
		var y := sin(ang) * alto
		return Vector2(-cos(ang) * ancho * 0.5, y if abajo else -y)


static func u_patas(ancho: float, alto: float) -> Callable:
	return func(t: float) -> Vector2:
		# Baja recto, curva abajo y sube recto.
		if t < 0.3:
			return Vector2(-ancho * 0.5, alto * (t / 0.3) * 0.6)
		if t > 0.7:
			return Vector2(ancho * 0.5, alto * 0.6 * (1.0 - (t - 0.7) / 0.3))
		var ang := PI * (t - 0.3) / 0.4
		return Vector2(-cos(ang) * ancho * 0.5, alto * (0.6 + sin(ang) * 0.4))


static func ocho(ancho: float, alto: float, inicio: float, sentido: float, deforma: float = 0.0) -> Callable:
	return func(t: float) -> Vector2:
		var a := TAU * (inicio + sentido * t)
		var y := -cos(a) * alto * 0.5
		var x := sin(2.0 * a) * ancho * 0.25 * (1.0 + deforma * (1.0 if y < 0 else -1.0))
		return Vector2(x, y)


## Zigzag de lado a lado con "tramos" tramos (empieza subiendo si "sube").
static func zigzag(ancho: float, alto: float, tramos: int, sube: bool, al_reves: bool) -> Callable:
	return func(t: float) -> Vector2:
		var tt := 1.0 - t if al_reves else t
		var x := tt * tramos
		var k := mini(int(floor(x)), tramos - 1)
		var f := x - k
		var y0 := (1.0 if k % 2 == 0 else -1.0) * (1.0 if sube else -1.0)
		var y := lerpf(y0, -y0, f)
		return Vector2((tt - 0.5) * ancho, -y * alto * 0.5)


## Estrella de cinco puntas con su círculo, de un trazo, dibujada a mano:
## torcida (girada «giro_grados»), aplastada («aplasta» en alto), con las
## puntas movidas al azar («torcer», en radios) y el círculo de otro tamaño.
static func estrella(radio: float, inicio: int, paso: int, sentido_circulo: float, circulo_primero: bool,
		giro_grados: float = 0.0, aplasta: float = 1.0, torcer: float = 0.0, radio_circulo: float = 1.0, semilla: int = 0) -> PackedVector2Array:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var puntas: Array[Vector2] = []
	for k in 5:
		var a := -PI / 2.0 + TAU * k / 5.0
		puntas.append(Vector2(cos(a), sin(a)) + Vector2(r.randf_range(-torcer, torcer), r.randf_range(-torcer, torcer)))
	var ruta := PackedVector2Array()
	var estrella_p := PackedVector2Array()
	for k in 6:
		estrella_p.append(puntas[(inicio + paso * k) % 5])
	var circulo_p := PackedVector2Array()
	var a0 := -PI / 2.0 + TAU * inicio / 5.0
	for k in range(1, 61):
		var a := a0 + sentido_circulo * TAU * k / 60.0
		circulo_p.append(Vector2(cos(a), sin(a)) * radio_circulo)
	if circulo_primero:
		ruta.append(puntas[inicio])
		ruta.append_array(circulo_p)
		ruta.append_array(estrella_p.slice(1))
	else:
		ruta.append_array(estrella_p)
		ruta.append_array(circulo_p)
	# Como lo daría el ratón: muchos puntos, girado, aplastado y con temblor.
	var fino := Trazo._rellenar(ruta)
	var p := PackedVector2Array()
	for q in fino:
		var v := q.rotated(deg_to_rad(giro_grados)) * Vector2(radio, radio * aplasta)
		p.append(v + Vector2(r.randf_range(-5, 5), r.randf_range(-5, 5)))
	return p


static func circulo(r: float) -> Callable:
	return func(t: float) -> Vector2: return Vector2(cos(TAU * t), sin(TAU * t)) * r


func _forma(p: PackedVector2Array, candidatas: Array = TODAS) -> String:
	return Trazo.reconocer(p, Numeros.f("tecnicas", "longitud_minima_trazo"), candidatas)


func test_u() -> void:
	var casos := [u(160, 120, true, false), u(160, 120, true, true), u(260, 70, true, false), u(90, 200, true, false), u_patas(140, 180), u_patas(200, 110)]
	for i in casos.size():
		for sem in 4:
			var f := _forma(_trazo(casos[i], 40, sem * 7 + i))
			comprobar(f == "u", "U %d (semilla %d) -> %s" % [i, sem, f])


func test_u_invertida() -> void:
	var casos := [u(160, 120, false, false), u(160, 120, false, true), u(260, 70, false, false), u(90, 200, false, true)]
	for i in casos.size():
		for sem in 4:
			var f := _forma(_trazo(casos[i], 40, sem * 11 + i))
			comprobar(f == "u_invertida", "U invertida %d (semilla %d) -> %s" % [i, sem, f])


func test_ocho() -> void:
	var casos := [ocho(120, 220, 0.0, 1.0), ocho(120, 220, 0.0, -1.0), ocho(150, 200, 0.5, 1.0), ocho(100, 240, 0.25, -1.0), ocho(140, 220, 0.0, 1.0, 0.35), ocho(160, 160, 0.1, 1.0)]
	for i in casos.size():
		for sem in 4:
			var f := _forma(_trazo(casos[i], 70, sem * 13 + i, 7.0))
			comprobar(f == "ocho", "8 %d (semilla %d) -> %s" % [i, sem, f])


func test_curvas_no_se_confunden() -> void:
	# Cada forma, comparada solo con las otras dos, no se reconoce.
	for sem in 4:
		comprobar(_forma(_trazo(u(160, 120, true, false), 40, sem), ["u_invertida", "ocho"]) == "", "la U no pasa por ∩ ni por 8")
		comprobar(_forma(_trazo(u(160, 120, false, false), 40, sem), ["u", "ocho"]) == "", "la ∩ no pasa por U ni por 8")
		comprobar(_forma(_trazo(ocho(120, 220, 0.0, 1.0), 70, sem, 7.0), ["u", "u_invertida"]) == "", "el 8 no pasa por U ni por ∩")
	# Un círculo no es nada de esto.
	comprobar(_forma(_trazo(circulo(90), 60, 3)) == "", "un círculo no es una técnica")


func test_zigzag() -> void:
	var casos := [zigzag(220, 110, 4, true, false), zigzag(220, 110, 4, false, true), zigzag(180, 90, 3, true, false),
		zigzag(260, 120, 5, false, false), zigzag(300, 100, 6, true, true), zigzag(160, 140, 3, false, true), zigzag(240, 70, 4, true, false)]
	for i in casos.size():
		for sem in 4:
			var f := _forma(_trazo(casos[i], 60, sem * 17 + i, 6.0))
			comprobar(f == "zigzag", "zigzag %d (semilla %d) -> %s" % [i, sem, f])


func test_zigzag_no_se_confunde() -> void:
	for sem in 4:
		# El zigzag no pasa por U, ∩ ni 8; y ellas no pasan por zigzag.
		comprobar(_forma(_trazo(zigzag(220, 110, 4, true, false), 60, sem, 6.0), ["u", "u_invertida", "ocho"]) == "", "el zigzag no es U, ∩ ni 8")
		comprobar(_forma(_trazo(u(160, 120, true, false), 40, sem), ["zigzag"]) == "", "la U no es zigzag")
		comprobar(_forma(_trazo(u(160, 120, false, false), 40, sem), ["zigzag"]) == "", "la ∩ no es zigzag")
		comprobar(_forma(_trazo(ocho(120, 220, 0.0, 1.0), 70, sem, 7.0), ["zigzag"]) == "", "el 8 no es zigzag")
		# Con las cuatro equipadas, cada una es la suya.
		comprobar(_forma(_trazo(u(160, 120, true, false), 40, sem)) == "u", "U con zigzag equipado")
		comprobar(_forma(_trazo(u(160, 120, false, true), 40, sem)) == "u_invertida", "∩ con zigzag equipado")
		comprobar(_forma(_trazo(ocho(120, 220, 0.0, -1.0), 70, sem, 7.0)) == "ocho", "8 con zigzag equipado")
	# Las líneas siguen siendo líneas aunque el zigzag esté equipado.
	comprobar(_forma(PackedVector2Array([Vector2(0, 0), Vector2(60, 4), Vector2(130, 2)]), ["zigzag"]) == "derecha", "línea derecha con zigzag")
	comprobar(_forma(PackedVector2Array([Vector2(0, 0), Vector2(5, -50), Vector2(3, -120)]), ["zigzag"]) == "arriba", "línea arriba con zigzag")
	comprobar(_forma(_trazo(circulo(90), 60, 3), ["zigzag"]) == "", "un círculo no es zigzag")


func test_estrella() -> void:
	# Desde cualquier punta, en los dos sentidos, círculo antes o después.
	var fallos := 0
	var casos := 0
	for inicio in 5:
		for paso in [2, 3]:
			for sentido in [1.0, -1.0]:
				for primero in [false, true]:
					casos += 1
					var f := _forma(estrella(110, inicio, paso, sentido, primero, 0.0, 1.0, 0.0, 1.0, casos))
					if f != "estrella":
						fallos += 1
						comprobar(false, "estrella punta %d paso %d sentido %d círculo_primero %s -> %s" % [inicio, paso, sentido, primero, f])
	comprobar(fallos == 0, "todas las estrellas limpias (%d casos)" % casos)


func test_estrella_torcida() -> void:
	# Torcida: girada, aplastada, con las puntas movidas y el círculo más
	# grande o más pequeño que la estrella ([DOC] «acéptala torcida»).
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for i in 30:
		var p := estrella(r.randf_range(80, 160), r.randi() % 5, [2, 3][r.randi() % 2], [1.0, -1.0][r.randi() % 2], r.randf() < 0.5,
			r.randf_range(-18, 18), r.randf_range(0.8, 1.2), r.randf_range(0.0, 0.14), r.randf_range(0.85, 1.2), i)
		var f := _forma(p)
		comprobar(f == "estrella", "estrella torcida %d -> %s (distancia %.2f)" % [i, f, Trazo.distancia_a(p, "estrella")])


func test_estrella_no_se_confunde() -> void:
	for sem in 4:
		var otras := ["u", "u_invertida", "ocho", "zigzag"]
		comprobar(_forma(estrella(110, sem, 2, 1.0, false, 0.0, 1.0, 0.0, 1.0, sem), otras) == "", "la estrella no es U, ∩, 8 ni zigzag")
		comprobar(_forma(_trazo(u(160, 120, true, false), 40, sem), ["estrella"]) == "", "la U no es la estrella")
		comprobar(_forma(_trazo(ocho(120, 220, 0.0, 1.0), 70, sem, 7.0), ["estrella"]) == "", "el 8 no es la estrella")
		comprobar(_forma(_trazo(zigzag(220, 110, 4, true, false), 60, sem, 6.0), ["estrella"]) == "", "el zigzag no es la estrella")
		comprobar(_forma(_trazo(circulo(100), 80, sem), ["estrella"]) == "", "un círculo solo no es la estrella")
		# Solo la estrella, sin el círculo: no vale.
		var sola := PackedVector2Array()
		for k in 6:
			var a := -PI / 2.0 + TAU * ((sem + 2 * k) % 5) / 5.0
			sola.append(Vector2(cos(a), sin(a)) * 110)
		comprobar(_forma(Trazo._rellenar(sola), ["estrella"]) == "", "la estrella sin círculo no vale")
		# Y las otras siguen saliendo con la estrella equipada.
		comprobar(_forma(_trazo(u(160, 120, true, false), 40, sem)) == "u", "U con la estrella equipada")
		comprobar(_forma(_trazo(ocho(120, 220, 0.0, -1.0), 70, sem, 7.0)) == "ocho", "8 con la estrella equipada")
		comprobar(_forma(_trazo(zigzag(220, 110, 4, true, false), 60, sem, 6.0)) == "zigzag", "zigzag con la estrella equipada")


func test_lineas_siguen_igual() -> void:
	comprobar(_forma(PackedVector2Array([Vector2(0, 0), Vector2(5, -50), Vector2(3, -120)])) == "arriba", "línea arriba con curvas candidatas")
	comprobar(_forma(PackedVector2Array([Vector2(0, 0), Vector2(60, 4), Vector2(130, 2)])) == "derecha", "línea derecha con curvas candidatas")
	# Las curvas solo se buscan entre las candidatas: con técnicas de líneas
	# equipadas, una U no lanza nada.
	comprobar(_forma(_trazo(u(160, 120, true, false), 40, 1), ["arriba", "abajo", "lado"]) == "", "U sin técnica de U equipada")


func test_linea_torcida_no_es_u() -> void:
	# Una línea a un lado algo combada sigue siendo la línea, aunque haya U equipada.
	var p := _trazo(u(260, 28, true, false), 40, 5, 2.0)
	comprobar(_forma(p, ["u", "lado"]) == "derecha", "línea combada sigue siendo línea: " + _forma(p, ["u", "lado"]))

