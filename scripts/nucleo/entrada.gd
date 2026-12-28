extends Node
## Recoge el movimiento del ratón en la ventana principal (el mundo 3D
## vive dentro de un SubViewport) para que el jugador lo lea cada fotograma.

var _raton := Vector2.ZERO
var bloqueada := false  ## menús abiertos: el juego no lee el ratón
## Si el juego quiere el ratón atrapado. En el navegador solo se puede
## atrapar durante un clic, y Esc lo suelta: se vuelve a atrapar al clicar.
var quiere_captura := false
## Pantalla táctil (móvil en horizontal): botones y joystick en pantalla
## (scripts/ui/controles_tactiles.gd). Se enciende en móviles, con
## --tactil, o al tocar la pantalla; en un PC se apaga al usar teclado o ratón.
var tactil := false
signal tactil_cambiado
var _capa_tactil: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if es_movil() or (OS.is_debug_build() and "--tactil" in OS.get_cmdline_user_args()):
		poner_tactil.call_deferred(true)


func es_movil() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func poner_tactil(si: bool) -> void:
	if si == tactil:
		return
	tactil = si
	Ajustes.aplicar()  # sin los clics del ratón: el dedo los imita y pegaría
	# Pantalla pequeña: todo el 2D (menús, textos, HUD) un poco más grande
	get_tree().root.content_scale_factor = Numeros.f("movil", "escala_interfaz") if si else 1.0
	if si:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if _capa_tactil == null:
			_capa_tactil = ControlesTactiles.new()
			add_child(_capa_tactil)
	elif quiere_captura:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _capa_tactil:
		_capa_tactil.visible = si
	tactil_cambiado.emit()


## Texto de ayuda: si hay versión táctil (CLAVE_TACTIL), en el móvil se usa esa.
func texto(clave: String) -> String:
	if tactil:
		var t := tr(clave + "_TACTIL")
		if t != clave + "_TACTIL":
			return t
	return tr(clave)


## Mirar con el dedo: se suma como si fuera el ratón.
func sumar_mirada(v: Vector2) -> void:
	_raton += v


## Mayús repetida ([DOC] versión para navegador): en Windows, pulsarla 5
## veces seguidas abre el aviso de teclas especiales. La primera vez que se
## pulsa varias veces seguidas, el juego avisa (una vez por partida).
var _pulsaciones_mayus: Array[float] = []


func _avisar_mayus(event: InputEvent) -> void:
	if not event.is_action_pressed("concentrar") or event.is_echo():
		return
	var ahora := Time.get_ticks_msec() / 1000.0
	_pulsaciones_mayus.append(ahora)
	while not _pulsaciones_mayus.is_empty() and ahora - _pulsaciones_mayus[0] > Numeros.f("web", "segundos_mayus"):
		_pulsaciones_mayus.pop_front()
	if _pulsaciones_mayus.size() < Numeros.i("web", "pulsaciones_mayus") or Partida.d.tutoriales.has("aviso_mayus"):
		return
	if not _es_windows():
		return
	Partida.d.tutoriales["aviso_mayus"] = true
	_aviso(tr("AVISO_MAYUS"))


func _es_windows() -> bool:
	if OS.get_name() == "Windows":
		return true
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("navigator.userAgent", true)).contains("Windows")
	return false


## Un aviso arriba, por encima de todo, que se va solo.
func _aviso(texto: String) -> void:
	var capa := CanvasLayer.new()
	capa.layer = 120
	add_child(capa)
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", Estilo.caja())
	caja.set_anchors_preset(Control.PRESET_CENTER_TOP)
	caja.position = Vector2(-330, 24)
	caja.custom_minimum_size = Vector2(660, 0)
	var l := Label.new()
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Estilo.fuente_texto())
	l.add_theme_font_size_override("font_size", 22)
	caja.add_child(l)
	capa.add_child(caja)
	var tw := capa.create_tween()
	tw.tween_interval(7.0)
	tw.tween_property(caja, "modulate:a", 0.0, 0.6)
	tw.tween_callback(capa.queue_free)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed and not tactil:
		poner_tactil(true)
	elif tactil and not es_movil() and (event is InputEventKey or (event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION)):
		poner_tactil(false)
	if tactil:
		return
	_avisar_mayus(event)
	if quiere_captura and event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_raton += (event as InputEventMouseMotion).relative


## Devuelve el movimiento acumulado desde la última llamada.
func consumir_raton() -> Vector2:
	var r := _raton
	_raton = Vector2.ZERO
	return r if not bloqueada else Vector2.ZERO


## En el navegador, Esc suelta el ratón y la tecla no llega al juego: así
## se sabe que hay que abrir la pausa.
func raton_soltado_por_el_navegador() -> bool:
	return OS.has_feature("web") and quiere_captura and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and _ya_atrapado


var _ya_atrapado := false


func _process(_d: float) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_ya_atrapado = true


func capturar(si: bool) -> void:
	_ya_atrapado = false
	quiere_captura = si
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if si and not tactil else Input.MOUSE_MODE_VISIBLE
	_raton = Vector2.ZERO
