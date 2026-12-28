class_name ControlesTactiles
extends CanvasLayer
## Controles para jugar con el móvil en horizontal.
##
## - Pulgar izquierdo: joystick que aparece donde se pone el dedo (mitad
##   izquierda). Empujado hasta el borde fuera de una pelea, corre. En cámara
##   lenta, deslizar el pulgar hacia la flecha es la esquiva (W/A/S/D).
## - Pulgar derecho: arrastrar para mirar. En cámara lenta, arrastrar dibuja
##   la técnica (como dejar pulsado el clic y mover el ratón).
## - Botones: los dos puños (grandes, abajo a la derecha; deslizando el dedo
##   que pega también se mira), Concentración
##   (se toca una vez para entrar en cámara lenta y otra para salir: así no
##   hace falta un tercer dedo), Comer, Usar, y arriba Pausa, Mapa y Mochila.
## - Con un menú abierto: una X arriba a la derecha que hace de Esc.
##
## Los botones mandan las mismas acciones que el teclado: el juego no sabe
## si vienen del dedo o de una tecla. Números en [movil] de config/numeros.cfg.

## Nombre que se muestra en las ayudas en vez de la tecla (Ajustes.nombre_tecla).
const NOMBRES := {
	"punetazo_izquierdo": "TACTIL_IZQ", "punetazo_derecho": "TACTIL_DER",
	"concentrar": "TACTIL_CONCENTRAR", "comer": "TACTIL_COMER", "interactuar": "TACTIL_USAR",
	"inventario": "TACTIL_MOCHILA", "mapa": "TACTIL_MAPA", "menu": "TACTIL_PAUSA",
	"limpiar_arena": "TACTIL_AGITAR",
}
const MOVER := ["mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras"]

var _lienzo: Control
var _botones: Array[Dictionary] = []
var _modo := ""  ## "juego", "menu" o ""
var _dedo_joy := -1
var _joy_base := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _dedo_mira := -1
## Última posición de cada dedo. El desplazamiento se calcula aquí: en el
## navegador, Godot 4.3 lo calcula restando la posición de otro dedo cuando
## solo se mueve uno (DisplayServerWeb::_touch_callback usa el hueco del
## evento, no el dedo), y la cámara pegaba saltos al mover y mirar a la vez.
var _ultima := {}
var _trazando := false
var _fuerza := {}  ## acción de moverse -> fuerza mandada
var _corriendo := false
var _conc := false  ## Concentración encendida con el botón
var _conc_t := 0.0
var _conc_visto_lento := false


static func N(clave: String) -> float:
	return Numeros.f("movil", clave)


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lienzo = Control.new()
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lienzo)
	_lienzo.draw.connect(_dibujar)
	for a in MOVER:
		_fuerza[a] = 0.0


func _jugador() -> Node:
	return get_tree().get_first_node_in_group("jugador") if is_inside_tree() else null


func _en_pelea() -> bool:
	var j := _jugador()
	return j != null and j.has_method("en_pelea") and j.en_pelea()


func _calcular_modo() -> String:
	if Entrada.bloqueada or get_tree().paused:
		return "menu"
	var j := _jugador()
	if j != null and bool(j.get("control")):
		return "juego"
	if j != null:
		return "espera"  # presentaciones y escenas: tocar = «clic para pelear»
	return ""


# ---------------------------------------------------------------------
#  Botones (se recolocan cada fotograma: el tamaño de pantalla cambia al girar)
# ---------------------------------------------------------------------
func _colocar(s: Vector2) -> void:
	var k := N("tamano_botones")
	var pelea := _en_pelea()
	var b: Array[Dictionary] = []
	if _modo == "juego":
		b.append({"id": "der", "accion": "punetazo_derecho", "c": Vector2(s.x - 115 * k, s.y - 120 * k), "r": 74 * k, "texto": "TACTIL_DER"})
		b.append({"id": "izq", "accion": "punetazo_izquierdo", "c": Vector2(s.x - 280 * k, s.y - 92 * k), "r": 66 * k, "texto": "TACTIL_IZQ"})
		if pelea:
			b.append({"id": "conc", "accion": "concentrar", "c": Vector2(s.x - 150 * k, s.y - 285 * k), "r": 56 * k, "texto": "TACTIL_CONCENTRAR", "alternar": true})
		else:
			b.append({"id": "usar", "accion": "interactuar", "c": Vector2(s.x - 150 * k, s.y - 285 * k), "r": 52 * k, "texto": "TACTIL_USAR", "tocar": true})
		b.append({"id": "comer", "accion": "comer", "c": Vector2(s.x - 315 * k, s.y - 240 * k), "r": 48 * k, "texto": "TACTIL_COMER", "tocar": true})
		# Arriba, a la izquierda del minimapa (hud.gd: ocupa los 214 px de la derecha)
		b.append({"id": "pausa", "accion": "menu", "c": Vector2(s.x - 266 * k, 62 * k), "r": 40 * k, "texto": "", "icono": "pausa", "tocar": true})
		b.append({"id": "mochila", "accion": "inventario", "c": Vector2(s.x - 360 * k, 62 * k), "r": 40 * k, "texto": "TACTIL_MOCHILA", "tocar": true})
		if not pelea:
			b.append({"id": "mapa", "accion": "mapa", "c": Vector2(s.x - 454 * k, 62 * k), "r": 40 * k, "texto": "TACTIL_MAPA", "tocar": true})
	elif _modo == "menu":
		b.append({"id": "volver", "accion": "menu", "c": Vector2(s.x - 52 * k, 52 * k), "r": 40 * k, "texto": "", "icono": "x", "tocar": true})
	# Conserva qué dedo pulsa cada botón
	for nb in b:
		nb["dedo"] = -1
		for viejo in _botones:
			if viejo.id == nb.id:
				nb["dedo"] = viejo.dedo
	_botones = b


func _process(delta: float) -> void:
	if not visible:
		return
	var nuevo := _calcular_modo()
	if nuevo != _modo:
		_soltar_todo()
		_modo = nuevo
	_colocar(_lienzo.size)
	_joystick()
	_concentracion(delta)
	_lienzo.queue_redraw()


func _soltar_todo() -> void:
	for bt in _botones:
		if bt.dedo >= 0 and not bt.get("alternar", false):
			_mandar(bt.accion, false)
	_botones.clear()
	_dedo_joy = -1
	_dedo_mira = -1
	if _trazando:
		Input.action_release("punetazo_izquierdo")
		_trazando = false
	for a in MOVER:
		if _fuerza[a] > 0.0:
			Input.action_release(a)
			_fuerza[a] = 0.0
	if _corriendo or _conc:
		Input.action_release("concentrar")
	_corriendo = false
	_conc = false


## Manda la acción como si viniera del teclado (también la ven los
## _unhandled_input de los menús: Esc, Tab, M).
func _mandar(accion: String, pulsado: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = accion
	ev.pressed = pulsado
	ev.strength = 1.0 if pulsado else 0.0
	Input.parse_input_event(ev)


# ---------------------------------------------------------------------
#  Dedos
# ---------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if not visible or _modo == "":
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_ultima[t.index] = t.position
			_tocar(t.index, t.position)
		else:
			_ultima.erase(t.index)
			_levantar(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		var mov: Vector2 = d.position - _ultima.get(d.index, d.position)
		_ultima[d.index] = d.position
		if d.index == _dedo_joy:
			_joy_pos = d.position
		elif d.index == _dedo_mira or _dedo_en_puno(d.index):
			# El pulgar que pega también apunta si se desliza (como el botón
			# de disparo de los juegos de móvil).
			Entrada.sumar_mirada(mov * N("sensibilidad_mirar"))


func _dedo_en_puno(dedo: int) -> bool:
	for bt in _botones:
		if bt.dedo == dedo and (bt.id == "der" or bt.id == "izq"):
			return true
	return false


func _tocar(dedo: int, p: Vector2) -> void:
	for bt in _botones:
		if p.distance_to(bt.c) <= bt.r * 1.2 and bt.dedo < 0:
			bt.dedo = dedo
			if bt.get("alternar", false):
				_conc = not _conc
				_conc_t = 0.0
				_conc_visto_lento = false
				if _conc:
					_corriendo = false
				if _conc:
					Input.action_press(bt.accion)
				else:
					Input.action_release(bt.accion)
			else:
				_mandar(bt.accion, true)
			get_viewport().set_input_as_handled()
			return
	if _modo == "espera":
		_mandar("punetazo_derecho", true)
		_mandar.call_deferred("punetazo_derecho", false)
		return
	if _modo != "juego":
		return
	if p.x < _lienzo.size.x * N("zona_joystick"):
		if _dedo_joy < 0:
			_dedo_joy = dedo
			_joy_base = p
			_joy_pos = p
	elif _dedo_mira < 0:
		_dedo_mira = dedo
		if Tiempo.lento:
			# Dibujar la técnica: el dedo hace de clic mantenido
			_trazando = true
			Input.action_press("punetazo_izquierdo")
	get_viewport().set_input_as_handled()


func _levantar(dedo: int) -> void:
	for bt in _botones:
		if bt.dedo == dedo:
			bt.dedo = -1
			if not bt.get("alternar", false):
				_mandar(bt.accion, false)
			return
	if dedo == _dedo_joy:
		_dedo_joy = -1
	elif dedo == _dedo_mira:
		_dedo_mira = -1
		if _trazando:
			_trazando = false
			Input.action_release("punetazo_izquierdo")


# ---------------------------------------------------------------------
#  Joystick y concentración
# ---------------------------------------------------------------------
func _vector_joystick() -> Vector2:
	if _dedo_joy < 0:
		return Vector2.ZERO
	return ((_joy_pos - _joy_base) / N("radio_joystick")).limit_length(1.0)


func _joystick() -> void:
	var v := _vector_joystick()
	var quiere := {"mover_izquierda": 0.0, "mover_derecha": 0.0, "mover_adelante": 0.0, "mover_atras": 0.0}
	if Tiempo.lento:
		# Esquiva: solo cuenta la dirección dominante, y con el pulgar bien movido.
		if v.length() >= N("umbral_esquiva"):
			if absf(v.x) > absf(v.y):
				quiere["mover_derecha" if v.x > 0 else "mover_izquierda"] = 1.0
			else:
				quiere["mover_atras" if v.y > 0 else "mover_adelante"] = 1.0
	else:
		var m := N("muerta_joystick")
		var l := v.length()
		if l > m:
			var w := v.normalized() * ((l - m) / (1.0 - m))
			quiere["mover_derecha"] = maxf(w.x, 0.0)
			quiere["mover_izquierda"] = maxf(-w.x, 0.0)
			quiere["mover_atras"] = maxf(w.y, 0.0)
			quiere["mover_adelante"] = maxf(-w.y, 0.0)
	for a: String in quiere:
		var f: float = quiere[a]
		if f > 0.0 and absf(f - _fuerza[a]) > 0.02:
			Input.action_press(a, f)
			_fuerza[a] = f
		elif f <= 0.0 and _fuerza[a] > 0.0:
			Input.action_release(a)
			_fuerza[a] = 0.0
	# Correr: joystick al borde fuera de las peleas (en la calle, «concentrar» corre)
	var correr := not _en_pelea() and not _conc and v.length() >= N("correr_desde")
	if correr != _corriendo:
		_corriendo = correr
		if correr:
			Input.action_press("concentrar")
		else:
			Input.action_release("concentrar")


func _concentracion(_delta: float) -> void:
	if not _conc:
		return
	_conc_t += Tiempo.real_delta
	if Tiempo.lento:
		_conc_visto_lento = true
	# Se apaga sola al salir de la cámara lenta (sin concentración, fallo,
	# fin de la pelea) para no quedarse pulsada.
	if not _en_pelea() or (not Tiempo.lento and (_conc_visto_lento or _conc_t > N("segundos_sin_lento"))):
		_conc = false
		Input.action_release("concentrar")


# ---------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------
func _dibujar() -> void:
	if _modo == "":
		return
	var alfa := N("opacidad")
	var f := Estilo.fuente_titulo()
	for bt in _botones:
		var pulsado: bool = bt.dedo >= 0 or (bt.get("alternar", false) and _conc)
		var fondo := Color(1, 0.85, 0.3, 0.75) if pulsado else Color(0.5, 0.5, 0.55, alfa * 0.5)
		_lienzo.draw_circle(bt.c, bt.r, fondo)
		_lienzo.draw_arc(bt.c, bt.r, 0, TAU, 40, Color(1, 1, 1, minf(alfa + 0.3, 1.0)), 3.0, true)
		var col := Estilo.TINTA if pulsado else Color(1, 1, 1, 0.95)
		match bt.get("icono", ""):
			"pausa":
				var h: float = bt.r * 0.45
				_lienzo.draw_rect(Rect2(bt.c + Vector2(-h * 0.7, -h), Vector2(h * 0.45, h * 2)), col)
				_lienzo.draw_rect(Rect2(bt.c + Vector2(h * 0.25, -h), Vector2(h * 0.45, h * 2)), col)
			"x":
				var h: float = bt.r * 0.42
				_lienzo.draw_line(bt.c + Vector2(-h, -h), bt.c + Vector2(h, h), col, 6.0, true)
				_lienzo.draw_line(bt.c + Vector2(-h, h), bt.c + Vector2(h, -h), col, 6.0, true)
			_:
				var txt := tr(str(bt.texto))
				var fs := int(clampf(bt.r * 0.42, 12, 34))
				var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				if w > bt.r * 1.7:
					fs = int(fs * bt.r * 1.7 / w)
					w = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				_lienzo.draw_string(f, bt.c + Vector2(-w * 0.5, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if _modo != "juego":
		return
	# Joystick: donde está el pulgar, o una pista tenue donde suele ir.
	var rj := N("radio_joystick")
	# (la pista va por encima del guante de la vida y las monedas)
	var base := _joy_base if _dedo_joy >= 0 else Vector2(rj + 140, _lienzo.size.y * 0.66)
	var a2 := alfa if _dedo_joy >= 0 else alfa * 0.45
	_lienzo.draw_circle(base, rj, Color(0.08, 0.06, 0.1, a2 * 0.8))
	_lienzo.draw_arc(base, rj, 0, TAU, 48, Color(1, 1, 1, a2 + 0.15), 3.0, true)
	var punta := base + _vector_joystick() * rj
	_lienzo.draw_circle(punta, rj * 0.42, Color(1, 1, 1, minf(a2 + 0.35, 1.0)))
	if Tiempo.lento:
		# En cámara lenta el joystick es para esquivar: flechas alrededor.
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_flecha(base + d * (rj + 26), d, 16.0, Color(1, 0.85, 0.3, 0.9))


func _flecha(c: Vector2, d: Vector2, t: float, col: Color) -> void:
	var p := Vector2(-d.y, d.x)
	_lienzo.draw_colored_polygon(PackedVector2Array([c + d * t, c - d * t * 0.6 + p * t * 0.9, c - d * t * 0.6 - p * t * 0.9]), col)


## Flecha grande para las indicaciones de esquiva (en el móvil sustituye a
## la letra de la tecla). La usa ui/indicaciones.gd.
static func dibujar_flecha(lienzo: CanvasItem, c: Vector2, tecla: String, t: float, col: Color) -> void:
	var d: Vector2 = {"A": Vector2.LEFT, "D": Vector2.RIGHT, "W": Vector2.UP}.get(tecla, Vector2.DOWN)
	var p := Vector2(-d.y, d.x)
	lienzo.draw_colored_polygon(PackedVector2Array([c + d * t * 0.75, c + p * t * 0.6, c - p * t * 0.6]), col)
	var a := c - d * t * 0.7
	lienzo.draw_colored_polygon(PackedVector2Array([a + p * t * 0.22, c + p * t * 0.22, c - p * t * 0.22, a - p * t * 0.22]), col)
