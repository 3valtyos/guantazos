class_name Transparencia
extends Node
## Regla de Fantasma ([DOC]): a ratos los fantasmas son transparentes y los
## golpes los atraviesan; solo se les puede pegar cuando se vuelven sólidos
## para atacar.
##   - Sólido desde que empieza el gesto del golpe hasta 1,2 s después de
##     pegar (también aturdido tras una esquiva).
##   - Luego, transparente al menos 3 s: no vuelve a atacar hasta entonces.
##   - Un poseído es siempre sólido.
## Siempre parecen fantasmas: medio transparentes, flotando y balanceándose,
## con los pies desvanecidos. Cómo se distingue (también a cámara lenta):
## transparente = casi invisible, azul pálido, flota alto, contorno pálido;
## sólido = casi opaco, sus colores, contorno negro, baja casi al suelo,
## «plop» y un salto al volverse sólido.

## Pruebas (F6): "" normal, "transparentes" siempre, "solidos" siempre.
static var forzado := ""
## Estadísticas (pruebas)
static var veces_solido := 0
static var atravesados := 0
static var golpes_en_solido := 0
static var ventanas: Array[float] = []  ## lo que duró cada rato sólido (s)

const ESTADOS_SOLIDO := ["aviso", "golpe", "recuperar", "aturdido", "empujar", "barrido", "clavado", "volando", "rodilla", "ko"]

var e: Enemigo
var solido := false
var poseido := false
## false: el tipo mueve el cuerpo en altura él mismo (el del ascensor).
var flotar := true
## true: el tipo decide (p. ej. escondido bajo el suelo); ver forzar_solido.
var forzar_solido := false
var _desde_ataque := 99.0
var _mezcla := 1.0  ## 1 = transparente del todo
var _contorno: ShaderMaterial
var _reloj := 0.0
var _altura := 0.0
var _t_solido := 0.0
var _cola := 1.0


static func poner(en: Enemigo) -> Transparencia:
	var t := Transparencia.new()
	t.name = "Transparencia"
	en.fantasma = t
	en.add_child(t)
	t.montar(en)
	return t


func montar(en: Enemigo) -> void:
	e = en
	_reloj = randf() * 10.0
	# Contorno propio (el común lo comparten todos los personajes)
	_contorno = Materiales.hacer_fantasma(e.cuerpo.mat)
	var prof := Materiales.profundidad_fantasma(e.cuerpo.mat)
	for mi in e.cuerpo.mallas:
		if mi.material_override == e.cuerpo.mat:
			mi.material_override = prof
	# Empieza transparente y con un rato antes de poder atacar.
	e.descanso = maxf(e.descanso, Numeros.f("fantasmas", "segundos_transparente") * randf_range(0.3, 0.8))
	_aplicar(1.0)


func _physics_process(delta: float) -> void:
	if e == null or not is_instance_valid(e):
		return
	_reloj += delta
	var atacando := e.ataque != null or e.estado in ESTADOS_SOLIDO or forzar_solido
	if atacando:
		_desde_ataque = 0.0
	else:
		_desde_ataque += delta
	var antes := solido
	match forzado:
		"transparentes":
			solido = poseido
		"solidos":
			solido = true
		_:
			solido = poseido or _desde_ataque <= Numeros.f("fantasmas", "segundos_solido_tras_golpe")
	if solido:
		_t_solido += delta
	if solido and not antes:
		_t_solido = 0.0
		_al_volverse_solido()
	elif antes and not solido:
		ventanas.append(_t_solido)
		# Se vuelve transparente: tarda al menos 3 s en volver a atacar.
		e.descanso = maxf(e.descanso, Numeros.f("fantasmas", "segundos_transparente"))
		Sonido.efecto("fantasma_atraviesa", -18.0, 0.8)
	var objetivo := 0.0 if solido else 1.0
	var vel := Numeros.f("fantasmas", "velocidad_cambio")
	_mezcla = move_toward(_mezcla, objetivo, delta * vel)
	_aplicar(_mezcla)
	var ko := e.estado == "ko"
	if flotar and not ko:
		var alto := lerpf(Numeros.f("fantasmas", "altura_flotar_solido"), Numeros.f("fantasmas", "altura_flotar"), _mezcla)
		alto += sin(_reloj * 2.6) * Numeros.f("fantasmas", "balanceo")
		_altura = lerpf(_altura, alto, 1.0 - exp(-10.0 * delta))
		e.cuerpo.position.y = _altura
	elif flotar:
		e.cuerpo.position.y = lerpf(e.cuerpo.position.y, 0.0, 1.0 - exp(-10.0 * delta))
	# Tumbado (KO) se le ve entero: si no, se borraría con los pies.
	_cola = move_toward(_cola, 0.0 if ko else 1.0, delta * 3.0)
	Materiales.pies_fantasma(e.cuerpo.mat, e.cuerpo.global_position.y, _cola)


## Le pega uno de los suyos (un poseído): se vuelve sólido ya, como al atacar.
func tocar() -> void:
	_desde_ataque = 0.0
	if not solido:
		solido = true
		_t_solido = 0.0
		_al_volverse_solido()


func _al_volverse_solido() -> void:
	veces_solido += 1
	_mezcla = minf(_mezcla, 0.35)  # el cambio se nota de golpe, no poco a poco
	e.cuerpo.aplastar(-3.0)
	e.cuerpo.destellar(0.6)
	Sonido.efecto("fantasma_solido", -6.0, randf_range(0.9, 1.1))


func _aplicar(v: float) -> void:
	e.cuerpo.mat.set_shader_parameter("transparencia", v)
	_contorno.set_shader_parameter("transparencia", v)
	# La sombra siempre: separada de los pies, se ve que flotan.


## El jugador le ha dado mientras era transparente: el puño lo atraviesa.
func atravesado() -> void:
	atravesados += 1
	e.cuerpo.aplastar(2.0)
	Sonido.efecto("fantasma_atraviesa", -4.0, randf_range(0.95, 1.15))


## Para las pruebas (F6): normal → siempre transparentes → siempre sólidos.
static func siguiente_modo() -> String:
	forzado = {"": "transparentes", "transparentes": "solidos"}.get(forzado, "")
	return forzado
