class_name Telefono
extends Control
## El móvil del protagonista. Por él llega todo lo que se le cuenta al
## jugador: los mensajes del «entrenador» ([DOC] apartado 2: le escribe
## haciéndose pasar por el entrenador, cariñoso de más, y el jugador no puede
## responder) y también las explicaciones y ayudas (la regla del barrio, poca
## vida, cuidado que caen cosas...).
##
## El móvil baja arriba en el centro y vibra. Al abrirse el mensaje se aparta
## a la izquierda y le sale el bocadillo a la derecha (el conjunto queda
## centrado). Al rato el bocadillo se recoge, el móvil vuelve al centro y
## sube. Si llegan varios, van en cola. Los mensajes de la historia esperan a
## que acabe la pelea; las ayudas salen al momento (si hace falta, cortan lo
## que hubiera y lo de la historia vuelve a salir después). Funciona en
## tiempo real: igual en cámara lenta. Textos en datos/mensajes.cfg, números
## en [telefono] de config/numeros.cfg.

signal leido(clave: String)

const ANCHO_MOVIL := 46.0
const ALTO_MOVIL := 80.0
const Y_ARRIBA := -120.0
const Y_ABAJO := 10.0
const HUECO := 14.0

var hud: Hud
var _cola: Array[Dictionary] = []
var _m := {}  ## el mensaje a la vista: {clave, texto, remitente, ayuda, segundos}
var _estado := "oculto"  ## oculto, baja, vibra, abre, escribe, lee, cierra, sube
var _te := 0.0  ## segundos en el estado
var _y_movil := Y_ARRIBA
var _desp := 0.0  ## 0: móvil en el centro; 1: apartado a la izquierda
var _abierto := 0.0  ## 0..1: el bocadillo
var _t := 0.0
var _bocadillo: PanelContainer
var _remitente: Label
var _texto: Label
var _en_linea: Control  ## puntito verde junto al nombre
var _puntos: Label


static func N(clave: String) -> float:
	return Numeros.f("telefono", clave)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bocadillo = PanelContainer.new()
	var caja := Estilo.caja(Color(0.98, 0.97, 0.94, 0.97), Color(0.07, 0.05, 0.08, 0.9), 14, 2)
	caja.content_margin_left = 12
	caja.content_margin_right = 12
	caja.content_margin_top = 6
	caja.content_margin_bottom = 8
	_bocadillo.add_theme_stylebox_override("panel", caja)
	_bocadillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bocadillo)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_bocadillo.add_child(v)
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 4)
	v.add_child(cab)
	_remitente = _limpia(Estilo.etiqueta("", 15, Color(0.13, 0.45, 0.28), true))
	cab.add_child(_remitente)
	_en_linea = Control.new()
	_en_linea.custom_minimum_size = Vector2(12, 14)
	_en_linea.draw.connect(func() -> void: _en_linea.draw_circle(Vector2(6, 9), 4.0, Color(0.25, 0.8, 0.4)))
	cab.add_child(_en_linea)
	# Texto sin borde ni sombra: oscuro sobre el bocadillo claro, que se lea bien.
	_texto = _limpia(Estilo.etiqueta("", int(N("tamano_letra")), Color(0.1, 0.09, 0.12)))
	_texto.add_theme_constant_override("line_spacing", 2)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.visible_ratio = 0.0
	v.add_child(_texto)
	_puntos = Estilo.etiqueta("•••", 18, Color(0.45, 0.42, 0.48), true)
	v.add_child(_puntos)
	_bocadillo.visible = false
	_ajustar_bocadillo()


## Un mensaje de la historia (clave de texto). Espera turno y a que no haya pelea.
func recibir(clave: String, remitente: String = "TELEFONO_ENTRENADOR") -> void:
	_cola.append({"clave": clave, "texto": tr(clave), "remitente": remitente, "ayuda": false, "segundos": -1.0})


## Una explicación o ayuda (texto ya traducido). Sale al momento, también en
## pelea, y se queda «segundos» a la vista (o hasta ocultar_ayuda()).
func ayuda(texto: String, segundos: float, remitente: String = "TELEFONO_ENTRENADOR") -> void:
	var m := {"clave": "", "texto": texto, "remitente": remitente, "ayuda": true, "segundos": segundos}
	if _estado in ["vibra", "abre", "escribe", "lee"]:
		# Corta lo que haya. Si era de la historia, vuelve a salir luego.
		if not bool(_m.ayuda):
			_cola.push_front(_m)
		_empezar(m, "vibra")
		return
	# Las ayudas van delante de los mensajes de la historia.
	var i := 0
	while i < _cola.size() and bool(_cola[i].ayuda):
		i += 1
	_cola.insert(i, m)


## Quita la ayuda a la vista (el jugador ya ha hecho lo que se le pedía).
func ocultar_ayuda() -> void:
	_cola = _cola.filter(func(x: Dictionary) -> bool: return not bool(x.ayuda))
	if not _m.is_empty() and bool(_m.ayuda) and _estado in ["vibra", "abre", "escribe", "lee"]:
		_cambiar("cierra")


func ocupado() -> bool:
	return _estado != "oculto" or not _cola.is_empty()


## Texto de la ayuda a la vista ("" si no hay): para las pruebas.
func ayuda_a_la_vista() -> String:
	if not _m.is_empty() and bool(_m.ayuda) and _estado != "oculto":
		return str(_m.texto)
	return ""


## Abajo del todo: bajo la barra del jefe si está a la vista.
func _y_abajo() -> float:
	if hud and hud.caja_jefe and hud.caja_jefe.visible:
		return Y_ABAJO + N("bajar_con_jefe")
	return Y_ABAJO


func _puede(m: Dictionary) -> bool:
	return bool(m.ayuda) or hud == null or not hud.en_pelea


func _cambiar(e: String) -> void:
	_estado = e
	_te = 0.0


func _empezar(m: Dictionary, desde: String) -> void:
	_m = m
	_remitente.text = tr(str(m.remitente))
	_en_linea.visible = str(m.remitente) == "TELEFONO_ENTRENADOR"
	_texto.text = str(m.texto)
	_texto.visible_ratio = 0.0
	_texto.visible = false
	_puntos.visible = not bool(m.ayuda)
	_bocadillo.visible = false
	_abierto = 0.0
	_desp = 0.0
	_cambiar(desde)
	if desde == "vibra":
		Sonido.efecto("vibrar", -6.0, 1.0, 0.0)


func _segundos_vibrar() -> float:
	return N("segundos_vibrar_ayuda") if bool(_m.get("ayuda", false)) else N("segundos_vibrar")


func _process(delta: float) -> void:
	# En tiempo real (igual en cámara lenta).
	var dt := delta / maxf(Engine.time_scale, 0.01)
	_t += dt
	_te += dt
	match _estado:
		"oculto":
			if not _cola.is_empty() and _puede(_cola[0]):
				_empezar(_cola.pop_front(), "baja")
		"baja":
			_y_movil = lerpf(Y_ARRIBA, _y_abajo(), _salto(clampf(_te / 0.35, 0.0, 1.0)))
			if _te >= 0.35:
				_cambiar("vibra")
				Sonido.efecto("vibrar", -6.0, 1.0, 0.0)
		"vibra":
			_y_movil = _y_abajo()
			if _te >= _segundos_vibrar():
				Sonido.efecto("notificacion", -8.0, 1.0, 0.0)
				_ajustar_bocadillo()
				_bocadillo.visible = true
				_cambiar("abre")
		"abre":
			var k := clampf(_te / 0.3, 0.0, 1.0)
			_desp = _suave(k)
			_abierto = _salto(k)
			if _te >= 0.3:
				_abierto = 1.0
				_cambiar("lee" if bool(_m.ayuda) else "escribe")
				if bool(_m.ayuda):
					_mostrar_texto()
		"escribe":
			_puntos.text = "•".repeat(maxi(int(_t * 4.0) % 4, 1))
			if _te >= N("segundos_escribiendo"):
				_mostrar_texto()
				_cambiar("lee")
		"lee":
			var largo := maxf(float(str(_m.texto).length()), 1.0)
			var lps := N("letras_por_segundo") * (2.0 if bool(_m.ayuda) else 1.0)
			var escribir := largo / lps
			_texto.visible_ratio = clampf(_te / escribir, 0.0, 1.0)
			var leer: float = float(_m.segundos) if float(_m.segundos) > 0.0 else maxf(N("segundos_minimos"), largo * N("segundos_por_letra"))
			if _te >= escribir + leer:
				_cambiar("cierra")
		"cierra":
			var k := clampf(_te / 0.25, 0.0, 1.0)
			_abierto = 1.0 - k
			_desp = 1.0 - _suave(k)
			if _te >= 0.25:
				_bocadillo.visible = false
				_abierto = 0.0
				_desp = 0.0
				var clave := str(_m.get("clave", ""))
				if not _cola.is_empty() and _puede(_cola[0]):
					# Otro detrás: el móvil se queda abajo y vuelve a vibrar.
					_empezar(_cola.pop_front(), "vibra")
				else:
					_cambiar("sube")
				if clave != "":
					leido.emit(clave)
		"sube":
			_y_movil = lerpf(_y_abajo(), Y_ARRIBA, clampf(_te / 0.3, 0.0, 1.0) ** 2)
			if _te >= 0.3:
				_m = {}
				_cambiar("oculto")
	_colocar()
	queue_redraw()


func _mostrar_texto() -> void:
	_puntos.visible = false
	_texto.visible = true
	_texto.visible_ratio = 0.0
	_bocadillo.reset_size()


func _ajustar_bocadillo() -> void:
	var ancho := N("ancho_bocadillo")
	if _entre_botones():
		ancho = minf(_libre_tactil() - ANCHO_MOVIL - HUECO - 24.0, ancho)
	_texto.custom_minimum_size.x = ancho
	_texto.add_theme_font_size_override("font_size", int(N("tamano_letra_tactil" if Entrada.tactil else "tamano_letra")))
	_bocadillo.reset_size()


## Con controles táctiles, el hueco entre el nombre del barrio y los botones de arriba.
func _libre_tactil() -> float:
	return get_tree().root.get_visible_rect().size.x - N("tactil_derecha") - N("tactil_izquierda")


func _entre_botones() -> bool:
	return Entrada.tactil and _libre_tactil() >= N("tactil_hueco_minimo")


## Centro de la pantalla; al abrirse, el móvil se aparta a la izquierda lo
## justo para que móvil y bocadillo queden centrados juntos.
func _x_movil() -> float:
	var cx := get_tree().root.get_visible_rect().size.x * 0.5
	var grupo := ANCHO_MOVIL + HUECO + _texto.custom_minimum_size.x + 24.0
	var abierto := cx - grupo * 0.5
	if _entre_botones():
		abierto = N("tactil_izquierda") + maxf(_libre_tactil() - grupo, 0.0) * 0.5
	return roundf(lerpf(cx - ANCHO_MOVIL * 0.5, abierto, _desp))


func _colocar() -> void:
	position = Vector2.ZERO
	# Con controles táctiles en pantallas estrechas no cabe entre los botones:
	# el bocadillo baja por debajo de ellos.
	var bajar := N("tactil_bajar_bocadillo") if Entrada.tactil and not _entre_botones() else 4.0
	_bocadillo.position = Vector2(_x_movil() + ANCHO_MOVIL + HUECO, _y_movil + bajar)
	_bocadillo.pivot_offset = Vector2(0, 20)
	_bocadillo.scale = Vector2.ONE * maxf(lerpf(0.2, 1.0, _abierto), 0.05)
	_bocadillo.modulate.a = clampf(_abierto * 1.6, 0.0, 1.0)


static func _suave(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


## Curva con un pequeño rebote al final.
static func _salto(k: float) -> float:
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(k - 1.0, 3) + c * pow(k - 1.0, 2)


func _draw() -> void:
	if _y_movil < -100.0:
		return
	var vibrando := _estado == "vibra"
	var sacudida := Vector2(sin(_t * 90.0) * 3.0, 0) * (1.0 if vibrando else 0.0)
	var o := Vector2(_x_movil(), _y_movil) + sacudida
	var r := Rect2(o, Vector2(ANCHO_MOVIL, ALTO_MOVIL))
	if _bocadillo.visible and _bocadillo.modulate.a > 0.05:
		# Piquito del bocadillo hacia el móvil
		var b := _bocadillo.position
		var s := _bocadillo.scale.x
		var al := Color(0.98, 0.97, 0.94, 0.97 * _bocadillo.modulate.a)
		var pico := PackedVector2Array([b + Vector2(2, 8 * s), b + Vector2(2, 24 * s), o + Vector2(ANCHO_MOVIL + 3, 26)])
		draw_colored_polygon(pico, al)
		draw_polyline(PackedVector2Array([pico[0], pico[2], pico[1]]), Color(0.07, 0.05, 0.08, 0.9 * _bocadillo.modulate.a), 2.0)
	# Ondas de vibración
	if vibrando:
		for k in 2:
			var a := 0.5 * (1.0 - fmod(_t * 3.0 + k * 0.5, 1.0))
			var gx := 6.0 + fmod(_t * 3.0 + k * 0.5, 1.0) * 10.0
			draw_line(o + Vector2(-gx, 22), o + Vector2(-gx, 58), Color(1, 1, 1, a), 2.0)
			draw_line(o + Vector2(ANCHO_MOVIL + gx, 22), o + Vector2(ANCHO_MOVIL + gx, 58), Color(1, 1, 1, a), 2.0)
	# Carcasa, pantalla y botón
	_redondeado(r.grow(2), 9.0, Color(0.07, 0.05, 0.08))
	_redondeado(r, 8.0, Color(0.2, 0.19, 0.24))
	var pantalla := Rect2(o + Vector2(4, 9), Vector2(ANCHO_MOVIL - 8, ALTO_MOVIL - 20))
	var encendida := _estado in ["vibra", "abre", "escribe", "lee", "cierra"]
	var es_ayuda := bool(_m.get("ayuda", false))
	var color_luz := Color(0.5, 0.75, 0.98) if es_ayuda else Color(0.3, 0.75, 0.45)
	_redondeado(pantalla, 3.0, color_luz if encendida else Color(0.1, 0.12, 0.16))
	draw_rect(Rect2(o + Vector2(ANCHO_MOVIL * 0.5 - 6, 4), Vector2(12, 2)), Color(0.05, 0.05, 0.06))
	draw_circle(o + Vector2(ANCHO_MOVIL * 0.5, ALTO_MOVIL - 6), 3.0, Color(0.12, 0.11, 0.14))
	if encendida:
		var c := pantalla.get_center()
		if es_ayuda:
			# Ayuda: una «i» grande
			draw_circle(c + Vector2(0, -12), 3.5, Color.WHITE)
			draw_rect(Rect2(c + Vector2(-3, -5), Vector2(6, 18)), Color.WHITE)
		else:
			# El «entrenador»: un bocadillo de chat con tres puntos que saltan
			_redondeado(Rect2(c + Vector2(-13, -11), Vector2(26, 18)), 6.0, Color.WHITE)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 6), c + Vector2(-2, 6), c + Vector2(-11, 13)]), Color.WHITE)
			for k in 3:
				var salto := maxf(sin(_t * 8.0 - k * 0.9), 0.0) * 3.0
				draw_circle(c + Vector2(-7 + k * 7, -2 - salto), 2.4, Color(0.2, 0.6, 0.35))
		# Globito rojo con el 1
		var g := o + Vector2(ANCHO_MOVIL - 2, 2)
		draw_circle(g, 8.0, Color(0.9, 0.15, 0.2))
		draw_string(Estilo.fuente_titulo(), g + Vector2(-3.5, 5), "1", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


func _redondeado(r: Rect2, rad: float, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(rad))
	draw_style_box(sb, r)


## Sin borde ni sombra (las etiquetas del HUD los llevan para leerse sobre
## el juego; dentro del bocadillo claro solo emborronan).
static func _limpia(l: Label) -> Label:
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return l
