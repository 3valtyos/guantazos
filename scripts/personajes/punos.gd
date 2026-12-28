class_name Punos
extends Node3D
## Los puños del jugador en primera persona. Animación por tramos con
## anticipación y rebote, vaivén al andar y al mirar, y efectos de
## guante (brillo de contraataque, grietas del cristal, mordiscos).

signal impacto(lado: String)  ## en el instante en que el golpe llega
signal mano_lista(lado: String)

const REPOSO := {
	"d": [Vector3(0.2, -0.2, -0.5), Vector3(52, 16, -14)],
	"i": [Vector3(-0.2, -0.185, -0.54), Vector3(52, -16, 14)],
}

var mano := {}  ## lado -> Node3D pivote
var guante := {}  ## lado -> MeshInstance3D
var brazo := {}
var estilo := {"d": "campeon", "i": "campeon"}
var mat: ShaderMaterial
var mat_guante: ShaderMaterial  ## solo los guantes (La Ola los tiñe de azul)
var movimiento := 1.0  ## Ajustes.movimiento_camara
var velocidad_andar := 0.0
var en_guardia := false
var mostrar := true

var _seq := {"d": [], "i": []}  ## tramos pendientes
var _tramo := {"d": {}, "i": {}}
var _bob := 0.0
var _reloj := 0.0
var _sway := Vector2.ZERO
var _sway_vel := Vector2.ZERO
var _desplazamiento := Vector3.ZERO  ## esquivas: mueve los dos
var _temblor_agarre := 0.0
var _comida_mi: MeshInstance3D
var _fuera := {"d": false, "i": false}  ## mano fuera de pantalla (botella rota)


var _aspecto := {}
var _botella := {}  ## lado -> MeshInstance3D (la botella nueva al cambiar el guante roto)


func construir(aspecto: Dictionary) -> void:
	_aspecto = aspecto
	mat = Materiales.personaje()
	mat.next_pass = Materiales.contorno()
	mat_guante = Materiales.personaje()
	mat_guante.next_pass = mat.next_pass
	for lado in ["d", "i"]:
		var piv := Node3D.new()
		piv.name = "mano_" + lado
		add_child(piv)
		mano[lado] = piv
		var g := Materiales.malla_con(ModelosObjetos.guante_fp(estilo[lado], lado == "d"), mat_guante, false)
		piv.add_child(g)
		guante[lado] = g
		var b := Materiales.malla_con(ModelosObjetos.antebrazo_fp(aspecto), mat, false)
		piv.add_child(b)
		brazo[lado] = b
		piv.position = REPOSO[lado][0]
		piv.rotation_degrees = REPOSO[lado][1]
	_comida_mi = MeshInstance3D.new()
	_comida_mi.material_override = mat
	_comida_mi.visible = false
	mano.i.add_child(_comida_mi)
	_comida_mi.position = Vector3(0.0, 0.07, -0.08)


func poner_estilo(lado: String, e: String) -> void:
	estilo[lado] = e
	if guante.has(lado):
		guante[lado].mesh = ModelosObjetos.guante_fp(e, lado == "d")


## El guante martillo sale volando: la mano se queda vacía (solo la muñeca)
## y no puede pegar hasta que vuelve.
func soltar_guante(lado: String) -> void:
	_fuera[lado] = true
	guante[lado].mesh = ModelosObjetos.puno_fp(_aspecto, lado == "d")


func recoger_guante(lado: String, e: String) -> void:
	_fuera[lado] = false
	_seq[lado].clear()
	_tramo[lado] = {}
	poner_estilo(lado, e)
	guante[lado].scale = Vector3(1.25, 0.8, 1.25)
	create_tween().tween_property(guante[lado], "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func ocupada(lado: String) -> bool:
	return not _seq[lado].is_empty() or not _tramo[lado].is_empty() or _fuera[lado]


# ---------------------------------------------------------------------
#  Animaciones
# ---------------------------------------------------------------------

## velocidad < 1: guantes pesados (hormigón), el golpe tarda más en todo.
func punetazo(lado: String, velocidad: float = 1.0) -> void:
	var s := 1.0 if lado == "d" else -1.0
	var k := 1.0 / maxf(velocidad, 0.1)
	var ida := Numeros.f("punetazo", "duracion_ida") * k
	var vuelta := Numeros.f("punetazo", "duracion_vuelta") * k
	var r: Array = REPOSO[lado]
	# Con peso se carga más atrás antes de soltar.
	var carga := 0.05 if k <= 1.0 else 0.09
	_secuencia(lado, [
		[r[0] + Vector3(s * 0.02, -0.015, carga), r[1] + Vector3(-6, 0, s * 8), 0.045 * k, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[Vector3(s * 0.05, -0.09, -0.86), Vector3(4, s * 4, -s * 70), ida, Tween.TRANS_EXPO, Tween.EASE_OUT, "impacto"],
		[Vector3(s * 0.055, -0.088, -0.84), Vector3(4, s * 4, -s * 72), 0.035 * k, Tween.TRANS_LINEAR, Tween.EASE_IN],
		[r[0], r[1], vuelta, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


## Guantes de portero: tortazo con la mano abierta, de fuera hacia dentro.
## recarga: lo que tarda en volver a estar lista (más que un puñetazo).
func tortazo(lado: String, recarga: float = 1.0) -> void:
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_secuencia(lado, [
		[r[0] + Vector3(s * 0.2, 0.06, 0.04), r[1] + Vector3(0, s * 40, s * 30), 0.07, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[Vector3(s * 0.02, 0.02, -0.78), Vector3(10, -s * 35, -s * 80), Numeros.f("punetazo", "duracion_ida") * 1.1, Tween.TRANS_EXPO, Tween.EASE_OUT, "impacto"],
		[Vector3(-s * 0.02, 0.02, -0.76), Vector3(10, -s * 40, -s * 82), 0.04, Tween.TRANS_LINEAR, Tween.EASE_IN],
		[r[0], r[1], Numeros.f("punetazo", "duracion_vuelta") * recarga, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


## Guantes de garfio: tras acertar, la mano se queda enganchada un rato
## (estirada, con un tirón) antes de volver.
func retener(lado: String, segundos: float) -> void:
	if _seq[lado].is_empty():
		return
	var t: Array = (_seq[lado][0] as Array).duplicate()
	var tiron := t.duplicate()
	tiron[0] = (t[0] as Vector3) + Vector3(0, 0.02, 0.12)
	tiron[2] = 0.12
	tiron[3] = Tween.TRANS_BACK
	tiron[4] = Tween.EASE_OUT
	t[2] = maxf(segundos - 0.12, 0.05)
	t[3] = Tween.TRANS_SINE
	t[4] = Tween.EASE_IN_OUT
	t[0] = tiron[0] + Vector3(0, -0.01, -0.03)
	_seq[lado].insert(1, tiron)
	_seq[lado].insert(2, t)


func gancho(lado: String = "d") -> void:
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_secuencia(lado, [
		[Vector3(s * 0.16, -0.46, -0.32), Vector3(-30, s * 10, -s * 20), 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[Vector3(s * 0.04, 0.12, -0.66), Vector3(78, 0, -s * 10), 0.09, Tween.TRANS_EXPO, Tween.EASE_OUT, "impacto"],
		[Vector3(s * 0.04, 0.16, -0.62), Vector3(82, 0, -s * 10), 0.08, Tween.TRANS_LINEAR, Tween.EASE_IN],
		[r[0], r[1], 0.28, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


## El Clavo: el puño sube por encima de la cabeza y baja de golpe.
func martillazo(lado: String = "d") -> void:
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_secuencia(lado, [
		[Vector3(s * 0.12, 0.32, -0.36), Vector3(140, s * 10, -s * 10), 0.13, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[Vector3(s * 0.03, -0.2, -0.72), Vector3(-20, 0, -s * 8), 0.08, Tween.TRANS_EXPO, Tween.EASE_IN, "impacto"],
		[Vector3(s * 0.03, -0.24, -0.7), Vector3(-26, 0, -s * 8), 0.09, Tween.TRANS_LINEAR, Tween.EASE_IN],
		[r[0], r[1], 0.3, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


## Puño al suelo: sube el puño y lo baja de golpe, muy abajo, contra el suelo.
func puno_suelo(lado: String = "d") -> void:
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_secuencia(lado, [
		[Vector3(s * 0.1, 0.25, -0.3), Vector3(120, s * 8, -s * 10), 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[Vector3(s * 0.02, -0.62, -0.62), Vector3(-60, 0, -s * 8), 0.08, Tween.TRANS_EXPO, Tween.EASE_IN, "impacto"],
		[Vector3(s * 0.02, -0.66, -0.6), Vector3(-64, 0, -s * 8), 0.14, Tween.TRANS_LINEAR, Tween.EASE_IN],
		[r[0], r[1], 0.32, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


## La Ola: barrido con el brazo de lado a lado, hacia donde se ha dibujado.
func barrido(hacia: String) -> void:
	var lado := "i" if hacia == "derecha" else "d"  # barre con el brazo contrario
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_secuencia(lado, [
		[Vector3(s * 0.5, -0.12, -0.42), Vector3(30, s * 60, -s * 80), 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[Vector3(-s * 0.1, -0.1, -0.78), Vector3(20, -s * 10, -s * 85), 0.08, Tween.TRANS_EXPO, Tween.EASE_OUT, "impacto"],
		[Vector3(-s * 0.48, -0.12, -0.5), Vector3(20, -s * 60, -s * 85), 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[r[0], r[1], 0.3, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


## La Ovación: las dos manos se abren arriba y se juntan de golpe en un
## aplauso sobre la cabeza del rival.
func aplauso() -> void:
	for lado in ["d", "i"]:
		var s := 1.0 if lado == "d" else -1.0
		var r: Array = REPOSO[lado]
		var choque := [Vector3(s * 0.05, 0.12, -0.62), Vector3(70, -s * 10, -s * 85), 0.07, Tween.TRANS_EXPO, Tween.EASE_IN]
		if lado == "d":
			choque.append("impacto")
		_secuencia(lado, [
			[Vector3(s * 0.55, 0.3, -0.42), Vector3(80, s * 20, -s * 70), 0.14, Tween.TRANS_QUAD, Tween.EASE_OUT],
			choque,
			[Vector3(s * 0.06, 0.14, -0.6), Vector3(72, -s * 10, -s * 85), 0.1, Tween.TRANS_LINEAR, Tween.EASE_IN],
			[r[0], r[1], 0.3, Tween.TRANS_BACK, Tween.EASE_OUT],
		])


## La Posesión: las dos manos hacia delante, abiertas, y un empujón suave
## («¡uuuh!», como quien asusta a alguien). Sin rayos ni brillos.
func poseer() -> void:
	for lado in ["d", "i"]:
		var s := 1.0 if lado == "d" else -1.0
		var r: Array = REPOSO[lado]
		var empuja := [Vector3(s * 0.14, 0.02, -0.74), Vector3(80, 0, -s * 30), 0.1, Tween.TRANS_EXPO, Tween.EASE_OUT]
		if lado == "d":
			empuja.append("impacto")
		_secuencia(lado, [
			[Vector3(s * 0.26, 0.1, -0.34), Vector3(70, s * 10, -s * 40), 0.16, Tween.TRANS_QUAD, Tween.EASE_OUT],
			[Vector3(s * 0.22, 0.14, -0.4), Vector3(76, -s * 6, -s * 34), 0.12, Tween.TRANS_SINE, Tween.EASE_IN_OUT],
			empuja,
			[Vector3(s * 0.14, 0.04, -0.72), Vector3(82, 0, -s * 30), 0.14, Tween.TRANS_LINEAR, Tween.EASE_IN],
			[r[0], r[1], 0.3, Tween.TRANS_BACK, Tween.EASE_OUT],
		])


## Lluvia de caramelos: la mano baja, coge impulso y lanza el bolso al cielo.
func lanzar_arriba(lado: String = "d") -> void:
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_secuencia(lado, [
		[Vector3(s * 0.2, -0.42, -0.3), Vector3(-40, s * 10, -s * 10), 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[Vector3(s * 0.1, 0.38, -0.5), Vector3(150, 0, -s * 10), 0.1, Tween.TRANS_EXPO, Tween.EASE_OUT, "impacto"],
		[Vector3(s * 0.1, 0.42, -0.48), Vector3(155, 0, -s * 10), 0.12, Tween.TRANS_LINEAR, Tween.EASE_IN],
		[r[0], r[1], 0.32, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


## La Bandeja: lanzamiento de lado, plano, como un frisbi.
func lanzar_plano(lado: String = "d") -> void:
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_secuencia(lado, [
		[Vector3(-s * 0.18, -0.12, -0.22), Vector3(0, s * 70, s * 80), 0.14, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[Vector3(s * 0.2, -0.08, -0.55), Vector3(0, -s * 30, s * 80), 0.09, Tween.TRANS_EXPO, Tween.EASE_OUT, "impacto"],
		[Vector3(s * 0.3, -0.1, -0.45), Vector3(0, -s * 50, s * 70), 0.12, Tween.TRANS_LINEAR, Tween.EASE_IN],
		[r[0], r[1], 0.3, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


## Guantes de lana: cada mano va cargando la lana que atará al rival. Se ve
## como vueltas de lana enrolladas en el guante, más cuanto más carga (0..1).
var _lana := {}


func lana(lado: String, k: float) -> void:
	if not guante.has(lado):
		return
	if not _lana.has(lado):
		var m := Materiales.malla_con(ModelosObjetos.lana_guante(1), mat_guante, false)
		(guante[lado] as Node3D).add_child(m)
		_lana[lado] = m
	var mi: MeshInstance3D = _lana[lado]
	mi.visible = k > 0.0
	if k > 0.0:
		mi.mesh = ModelosObjetos.lana_guante(clampi(int(ceil(k * 5.0)), 1, 5))


## Clic alterno para soltarse de un agarre: tirón corto.
func tiron(lado: String) -> void:
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_secuencia(lado, [
		[r[0] + Vector3(s * 0.08, 0.03, -0.06), r[1] + Vector3(0, 0, -s * 25), 0.05, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[r[0], r[1], 0.1, Tween.TRANS_BACK, Tween.EASE_OUT],
	])


func comer(tipo: String, duracion: float) -> void:
	_comida_mi.mesh = ModelosObjetos.comida(tipo)
	_comida_mi.visible = true
	_comida_mi.scale = Vector3.ONE
	var boca := [Vector3(-0.02, -0.07, -0.24), Vector3(40, -30, 30)]
	var r: Array = REPOSO.i
	var tramos := [[boca[0], boca[1], duracion * 0.25, Tween.TRANS_BACK, Tween.EASE_OUT]]
	for k in 3:
		tramos.append([boca[0] + Vector3(0, 0.01, 0.03), boca[1], duracion * 0.08, Tween.TRANS_QUAD, Tween.EASE_OUT, "mordisco"])
		tramos.append([boca[0], boca[1], duracion * 0.08, Tween.TRANS_QUAD, Tween.EASE_IN])
	tramos.append([r[0], r[1], duracion * 0.27, Tween.TRANS_BACK, Tween.EASE_OUT, "fin_comida"])
	_seq.i.clear()
	_tramo.i = {}
	_secuencia("i", tramos)


func soltar_comida() -> void:
	_comida_mi.visible = false


## El guante de cristal se rompe y se pone otro, todo a la vista: el puño
## se queda desnudo y se sacude, la mano saca una botella nueva, le rompe
## el culo de un golpe, se la encaja en el puño girándola y ¡clinc!, guante
## nuevo. Dura "segundos" ([DOC] unos 10 s sin poder pegar con esa mano).
func cambiar_guante_roto(lado: String, segundos: float, estilo_nuevo: String) -> void:
	var s := 1.0 if lado == "d" else -1.0
	var r: Array = REPOSO[lado]
	_seq[lado].clear()
	_tramo[lado] = {}
	_fuera[lado] = true  # ocupada aunque la secuencia acabe antes
	guante[lado].mesh = ModelosObjetos.puno_fp(_aspecto, lado == "d")
	var b: MeshInstance3D = _botella.get(lado)
	if b == null:
		b = MeshInstance3D.new()
		b.mesh = ModelosObjetos.botella()
		b.material_override = mat
		mano[lado].add_child(b)
		_botella[lado] = b
	b.visible = false
	# Lo que no es fijo se reparte: mirar la botella y encajarla.
	var fijo := 3.9
	var libre := maxf(segundos - fijo, 1.0)
	var mirar := libre * 0.35
	var giro := libre * 0.65 / 4.0
	var abajo := Vector3(s * 0.4, -0.62, 0.05)
	# Siempre con la inclinación de la guardia (r[1]): con el antebrazo más
	# horizontal, el brazo pasa por la cámara.
	var en_alto := Vector3(s * 0.13, -0.14, -0.56)
	var rr: Vector3 = r[1]
	var tramos := [
		# 1. Se sacude el puño (los cristales ya han saltado)
		[r[0] + Vector3(s * 0.04, -0.06, 0.04), rr + Vector3(-10, 0, s * 15), 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[r[0] + Vector3(-s * 0.03, -0.02, 0.0), rr + Vector3(8, 0, -s * 20), 0.14, Tween.TRANS_SINE, Tween.EASE_IN_OUT],
		[r[0] + Vector3(s * 0.03, -0.05, 0.02), rr + Vector3(-6, 0, s * 20), 0.14, Tween.TRANS_SINE, Tween.EASE_IN_OUT],
		[r[0] + Vector3(0, -0.03, 0.0), rr, 0.2, Tween.TRANS_SINE, Tween.EASE_IN_OUT],
		# 2. Baja a por otra botella
		[abajo, Vector3(-40, -s * 50, s * 40), 0.35, Tween.TRANS_BACK, Tween.EASE_IN, func() -> void:
			# Cogida del cuello: el culo hacia delante (hacia arriba en pantalla).
			b.mesh = ModelosObjetos.botella()
			b.position = Vector3(0, 0, -0.42)
			b.rotation_degrees = Vector3(90, 0, 0)
			b.scale = Vector3.ONE * 1.15
			b.visible = true],
		[abajo, Vector3(-40, -s * 50, s * 40), 0.45, Tween.TRANS_LINEAR, Tween.EASE_IN],
		# 3. Sube con ella y la mira, girándola un poco
		[en_alto, rr + Vector3(-6, 0, 0), 0.4, Tween.TRANS_BACK, Tween.EASE_OUT],
		[en_alto + Vector3(0, 0.015, 0), rr + Vector3(-6, -s * 12, s * 12), mirar * 0.5, Tween.TRANS_SINE, Tween.EASE_IN_OUT],
		[en_alto, rr + Vector3(-6, s * 12, -s * 12), mirar * 0.5, Tween.TRANS_SINE, Tween.EASE_IN_OUT],
		# 4. Le rompe el culo de un golpe seco hacia abajo
		[en_alto + Vector3(0, 0.06, 0.02), rr + Vector3(-14, 0, 0), 0.15, Tween.TRANS_QUAD, Tween.EASE_OUT],
		[en_alto + Vector3(0, -0.14, 0.0), rr + Vector3(18, 0, 0), 0.08, Tween.TRANS_EXPO, Tween.EASE_IN, func() -> void:
			Sonido.efecto("cristal_roto", -4.0, 1.3)
			Efectos.cristales(get_tree().current_scene, b.global_position)],
		[en_alto, rr, 0.25, Tween.TRANS_BACK, Tween.EASE_OUT],
		# 5. Le da la vuelta y se la encaja en el puño, girándola
		[en_alto + Vector3(0, -0.16, 0.02), rr + Vector3(25, 0, 0), 0.22, Tween.TRANS_QUAD, Tween.EASE_IN, func() -> void:
			b.position = Vector3(0, 0, -0.2)
			b.rotation_degrees = Vector3(-90, 0, 0)],
		[en_alto, rr, 0.28, Tween.TRANS_BACK, Tween.EASE_OUT],
	]
	for k in 4:
		var hacia := 1.0 if k % 2 == 0 else -1.0
		var z := -0.2 + 0.04 * (k + 1)
		tramos.append([en_alto + Vector3(0, 0, -0.02), rr + Vector3(0, 0, hacia * 28), giro, Tween.TRANS_SINE, Tween.EASE_IN_OUT, func() -> void:
			create_tween().tween_property(b, "position:z", z, 0.15)
			Sonido.efecto("agarre", -12.0, 1.4)])
	tramos.append([en_alto + Vector3(0, 0, -0.05), rr, 0.12, Tween.TRANS_EXPO, Tween.EASE_OUT, func() -> void:
		# ¡Clinc! Guante nuevo.
		b.visible = false
		poner_estilo(lado, estilo_nuevo)
		destello(0.8)
		create_tween().tween_method(destello, 0.8, 0.0, 0.35)
		guante[lado].scale = Vector3(1.3, 0.75, 1.3)
		create_tween().tween_property(guante[lado], "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Sonido.efecto("cristal_grieta", 0.0, 1.8)])
	# 6. Lo enseña y vuelve a la guardia
	tramos.append([en_alto + Vector3(0, 0.04, 0.0), rr + Vector3(-5, -s * 20, -s * 15), 0.4, Tween.TRANS_BACK, Tween.EASE_OUT])
	tramos.append([r[0], r[1], 0.35, Tween.TRANS_BACK, Tween.EASE_OUT, func() -> void: _terminar_cambio(lado, estilo_nuevo)])
	_secuencia(lado, tramos)
	_cambiando[lado] = true
	# Por si algo corta la secuencia: a su hora, guante nuevo y mano libre.
	get_tree().create_timer(segundos + 1.5, false).timeout.connect(func() -> void:
		if _cambiando[lado]:
			_terminar_cambio(lado, estilo_nuevo))


var _cambiando := {"d": false, "i": false}


func cambiando_guante(lado: String) -> bool:
	return _cambiando[lado]


func _terminar_cambio(lado: String, estilo_nuevo: String) -> void:
	_cambiando[lado] = false
	_fuera[lado] = false
	if _botella.has(lado):
		_botella[lado].visible = false
	poner_estilo(lado, estilo_nuevo)


## Los puños entran en pantalla (la primera vez que se pone los guantes).
func entrar() -> void:
	mostrar = true
	visible = true
	for lado in ["d", "i"]:
		var s := 1.0 if lado == "d" else -1.0
		var r: Array = REPOSO[lado]
		mano[lado].position = r[0] + Vector3(s * 0.1, -0.5, 0.2)
		_secuencia(lado, [
			[r[0] + Vector3(0, 0.06, -0.05), r[1] + Vector3(-25, 0, 0), 0.35 + (0.1 if lado == "i" else 0.0), Tween.TRANS_BACK, Tween.EASE_OUT],
			[r[0], r[1], 0.2, Tween.TRANS_QUAD, Tween.EASE_OUT],
		])


## Puños arriba al ganar una pelea.
func celebrar() -> void:
	for lado in ["d", "i"]:
		var s := 1.0 if lado == "d" else -1.0
		var r: Array = REPOSO[lado]
		_secuencia(lado, [
			[Vector3(s * 0.25, 0.08, -0.45), Vector3(70, s * 10, -s * 20), 0.25, Tween.TRANS_BACK, Tween.EASE_OUT],
			[Vector3(s * 0.25, 0.12, -0.45), Vector3(75, s * 10, -s * 20), 0.5, Tween.TRANS_SINE, Tween.EASE_IN_OUT],
			[r[0], r[1], 0.4, Tween.TRANS_BACK, Tween.EASE_OUT],
		])


## Golpe recibido: los dos guantes se apartan de golpe y vuelven con rebote.
func sacudir(desplazamiento: Vector3) -> void:
	var tw := create_tween()
	tw.tween_property(self, "_desplazamiento", desplazamiento * movimiento, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_desplazamiento", Vector3.ZERO, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_sway_vel += Vector2(desplazamiento.x, -desplazamiento.y) * 6.0


func esquivar(desplazamiento: Vector3) -> void:
	var tw := create_tween()
	tw.tween_property(self, "_desplazamiento", desplazamiento, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_desplazamiento", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func agarrado(activo: bool) -> void:
	_temblor_agarre = 1.0 if activo else 0.0


func brillo(valor: float, col: Color = Color(1.0, 0.75, 0.25)) -> void:
	for m in [mat, mat_guante]:
		m.set_shader_parameter("brillo_extra", valor)
		m.set_shader_parameter("color_brillo", col)


func destello(valor: float) -> void:
	for m in [mat, mat_guante]:
		m.set_shader_parameter("destello", valor)


## Carga de La Ola: los guantes se ponen más azules (0 = normal, 1 = al
## máximo). El azul solo se ve cuando la estás usando: en cámara lenta (donde
## se dibujan las técnicas) y mientras se lanza. Fuera de eso, guantes normales.
func azul(k: float) -> void:
	_azul = clampf(k, 0.0, 1.0)


## Enseña el azul un rato aunque no haya cámara lenta (al lanzar La Ola).
func ensenar_azul(segundos: float) -> void:
	_t_ensenar_azul = maxf(_t_ensenar_azul, segundos)


var _azul := 0.0
var _azul_visible := 0.0  ## 0..1, suavizado
var _t_ensenar_azul := 0.0
var _t_gota := 0.0


func _actualizar_azul(delta: float) -> void:
	_t_ensenar_azul = maxf(_t_ensenar_azul - delta, 0.0)
	var usando := _azul > 0.0 and (Tiempo.lento or _t_ensenar_azul > 0.0)
	_azul_visible = move_toward(_azul_visible, 1.0 if usando else 0.0, delta * 4.0)
	var valor := (0.55 + _azul * 0.45) * _azul_visible if _azul > 0.0 else 0.0
	mat_guante.set_shader_parameter("azul", valor)


## Con La Ola cargada (y a la vista) gotea agua de los guantes.
func _gotear(delta: float) -> void:
	_actualizar_azul(delta)
	if _azul <= 0.0 or _azul_visible < 0.5:
		return
	_t_gota -= delta
	if _t_gota > 0.0:
		return
	_t_gota = lerpf(0.9, 0.18, _azul)
	var lado := "d" if randf() < 0.5 else "i"
	Efectos.gotas(get_tree().current_scene, (guante[lado] as Node3D).global_position + Vector3(0, -0.05, 0), 2 + int(_azul * 3))


## Al lanzar La Ola: el agua sale de los puños.
func soltar_agua(dir: Vector3) -> void:
	for lado in ["d", "i"]:
		Efectos.agua(get_tree().current_scene, (guante[lado] as Node3D).global_position, dir, 20)


func empujar_mirada(delta_raton: Vector2) -> void:
	_sway_vel += delta_raton * 0.0009 * movimiento


# ---------------------------------------------------------------------

func _secuencia(lado: String, tramos: Array) -> void:
	_seq[lado].append_array(tramos)
	if _tramo[lado].is_empty():
		_siguiente(lado)


func _siguiente(lado: String) -> void:
	if _seq[lado].is_empty():
		_tramo[lado] = {}
		mano_lista.emit(lado)
		return
	var t: Array = _seq[lado].pop_front()
	var piv: Node3D = mano[lado]
	_tramo[lado] = {
		"desde_p": piv.position, "desde_r": piv.rotation_degrees,
		"hacia_p": t[0], "hacia_r": t[1], "dur": maxf(t[2], 0.001), "t": 0.0,
		"trans": t[3], "ease": t[4], "evento": t[5] if t.size() > 5 else "",
	}


func _process(delta: float) -> void:
	_reloj += delta
	visible = mostrar
	_gotear(delta)
	# Vaivén al mirar: muelle amortiguado
	var pasos := ceili(delta * 120.0)  # pasos cortos: estable con pocos fps
	var h := delta / maxf(pasos, 1)
	for _i in pasos:
		_sway_vel += (-90.0 * _sway - 12.0 * _sway_vel) * h
		_sway += _sway_vel * h
	_sway = _sway.limit_length(0.08)
	# Balanceo al andar (figura de ocho)
	var amp := clampf(velocidad_andar / 4.0, 0.0, 1.6) * movimiento * Numeros.f("efectos", "balanceo_andar")
	_bob += delta * (6.0 + velocidad_andar * 1.4)
	var bob := Vector3(sin(_bob) * 0.012, -absf(cos(_bob)) * 0.016, 0) * amp
	var resp := Vector3(0, sin(_reloj * 2.0) * 0.004, 0)
	if en_guardia:
		resp.y += sin(_reloj * 6.2) * 0.006 * movimiento
	var temblor := Vector3.ZERO
	if _temblor_agarre > 0.0:
		temblor = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.006
	for lado in ["d", "i"]:
		var piv: Node3D = mano[lado]
		var tr: Dictionary = _tramo[lado]
		var base_p: Vector3
		var base_r: Vector3
		if tr.is_empty():
			if _fuera[lado]:
				continue
			base_p = REPOSO[lado][0]
			base_r = REPOSO[lado][1]
		else:
			tr.t = minf(tr.t + delta / tr.dur, 1.0)
			base_p = Tween.interpolate_value(tr.desde_p, tr.hacia_p - tr.desde_p, tr.t, 1.0, tr.trans, tr.ease)
			base_r = Tween.interpolate_value(tr.desde_r, tr.hacia_r - tr.desde_r, tr.t, 1.0, tr.trans, tr.ease)
			if tr.t >= 1.0:
				if tr.evento is Callable:
					(tr.evento as Callable).call()
				else:
					_evento(lado, tr.evento)
				_siguiente(lado)
		var fase := 0.0 if lado == "d" else PI
		var bob_l := Vector3(bob.x * (1 if lado == "d" else -1), bob.y * (1.0 + 0.3 * sin(fase)), 0)
		piv.position = base_p + bob_l + resp + _desplazamiento + temblor + Vector3(-_sway.x, _sway.y, 0)
		piv.rotation_degrees = base_r + Vector3(_sway.y * 120.0, -_sway.x * 120.0, 0)


func _evento(lado: String, ev: String) -> void:
	match ev:
		"impacto":
			impacto.emit(lado)
		"mordisco":
			_comida_mi.scale *= 0.72
			Sonido.efecto("mordisco")
		"fin_comida":
			_comida_mi.visible = false
		"lista":
			guante[lado].scale = Vector3(1.3, 0.75, 1.3)
			create_tween().tween_property(guante[lado], "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
