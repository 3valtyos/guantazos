class_name MenuPrincipal
extends Node
## Menú principal (apartado 2): se ve el gimnasio desde la calle. Nueva
## partida pide nombre, aspecto (uno de los 5 matones del capítulo 1) y
## dificultad (fácil, normal o difícil; no se cambia después).

signal nueva_partida
signal continuar

const DIFICULTADES := ["facil", "normal", "dificil"]

var marco: MarcoMundo
var mundo: Node3D
var camara: Camera3D
var capa: CanvasLayer
var raiz: Control
var _principal: Control
var _nueva: Control
var _opciones: Control
var _figura: Cuerpo
var _skin_i := 0
var _dificultad := "normal"
var _nombre: LineEdit
var _skin_etiqueta: Label
var _botones_dif := {}
var _desc_dif: Label
var _reloj := 0.0
var _base_cam := Vector3.ZERO
var _sitios := {}
var _lat := Vector3.RIGHT


func _ready() -> void:
	Entrada.capturar(false)
	# Marcas de la clasificación que se quedaron sin enviar (sin conexión).
	if Clasificacion.configurada() and not Clasificacion.pendientes().is_empty():
		var cl := Clasificacion.new()
		add_child(cl)
		cl.enviar_pendientes()
	marco = MarcoMundo.new()
	add_child(marco)
	mundo = Node3D.new()
	marco.vista.add_child(mundo)
	Ambiente.crear(mundo)
	_sitios = ConstructorBarrio.new().construir("borrachos", mundo).sitios
	var puerta: Vector3 = _sitios.gimnasio
	var n: Vector3 = _sitios.gimnasio_n
	_lat = Vector3(n.z, 0, -n.x)
	camara = Camera3D.new()
	camara.fov = 55.0
	mundo.add_child(camara)
	_base_cam = puerta + _lat * 0.6 + n * 11.5 + Vector3(0, 1.7, 0)
	camara.global_position = _base_cam
	camara.look_at(puerta - _lat * 1.8 + Vector3(0, 3.4, 0))
	camara.current = true
	_figura = Cuerpo.new()
	mundo.add_child(_figura)
	_figura.global_position = puerta + _lat * 2.4 + n * 6.6
	_figura.rotation.y = atan2(-n.x, -n.z) + deg_to_rad(20)
	_poner_skin(0)
	_crear_ui()
	Sonido.musica("borrachos")


func _crear_ui() -> void:
	capa = CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = Estilo.tema()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(raiz)
	# Menú de inicio
	_principal = VBoxContainer.new()
	_principal.add_theme_constant_override("separation", 14)
	raiz.add_child(_principal)
	_principal.anchor_top = 0.5
	_principal.anchor_bottom = 0.5
	_principal.offset_left = 90
	_principal.offset_top = -240
	_principal.offset_right = 470
	_principal.offset_bottom = 260
	var titulo := Estilo.etiqueta(tr("MENU_TITULO"), 96, Estilo.AMARILLO, true)
	titulo.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.05))
	titulo.add_theme_constant_override("outline_size", 22)
	_principal.add_child(titulo)
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 20)
	_principal.add_child(esp)
	if Partida.existe():
		_principal.add_child(_boton("MENU_CONTINUAR", func() -> void: continuar.emit()))
	_principal.add_child(_boton("MENU_NUEVA", _abrir_nueva))
	_principal.add_child(_boton("MENU_OPCIONES", _abrir_opciones))
	if not OS.has_feature("web"):  # en el navegador se sale cerrando la pestaña
		_principal.add_child(_boton("MENU_SALIR", func() -> void: get_tree().quit()))
	_crear_nueva()


func _boton(clave: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = tr(clave)
	b.custom_minimum_size = Vector2(340, 60)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(func() -> void:
		Sonido.efecto("golpe", -12.0, 1.4)
		f.call())
	b.mouse_entered.connect(func() -> void:
		var tw := b.create_tween()
		b.pivot_offset = b.size * 0.5
		tw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.08)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12))
	return b


func _crear_nueva() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Estilo.caja())
	raiz.add_child(panel)
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = 70
	panel.offset_top = -300
	panel.offset_right = 610
	panel.offset_bottom = 300
	_nueva = panel
	var m := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, 26)
	panel.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	v.add_child(Estilo.etiqueta(tr("NUEVA_TITULO"), 44, Estilo.AMARILLO, true))
	v.add_child(Estilo.etiqueta(tr("NUEVA_NOMBRE"), 22))
	_nombre = LineEdit.new()
	_nombre.placeholder_text = tr("NUEVA_NOMBRE_DEFECTO")
	_nombre.max_length = 16
	_nombre.custom_minimum_size = Vector2(0, 46)
	_nombre.add_theme_font_size_override("font_size", 24)
	v.add_child(_nombre)
	v.add_child(Estilo.etiqueta(tr("NUEVA_SKIN"), 22))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	v.add_child(fila)
	var izq := Button.new()
	izq.text = "<"
	izq.custom_minimum_size = Vector2(56, 46)
	izq.pressed.connect(func() -> void: _poner_skin(_skin_i - 1))
	fila.add_child(izq)
	_skin_etiqueta = Estilo.etiqueta("", 26, Estilo.CREMA, true)
	_skin_etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skin_etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(_skin_etiqueta)
	var der := Button.new()
	der.text = ">"
	der.custom_minimum_size = Vector2(56, 46)
	der.pressed.connect(func() -> void: _poner_skin(_skin_i + 1))
	fila.add_child(der)
	v.add_child(Estilo.etiqueta(tr("NUEVA_DIFICULTAD"), 22))
	var difs := HBoxContainer.new()
	difs.add_theme_constant_override("separation", 10)
	v.add_child(difs)
	var grupo := ButtonGroup.new()
	var lista: Array = DIFICULTADES.duplicate()
	if Ajustes.leyenda_abierta:
		lista.append("leyenda")
	for dif: String in lista:
		var b := Button.new()
		b.text = tr("DIFICULTAD_" + dif.to_upper())
		b.toggle_mode = true
		b.button_group = grupo
		b.custom_minimum_size = Vector2(150 if lista.size() == 3 else 110, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if dif == "leyenda":
			b.add_theme_color_override("font_color", Estilo.DORADO)
		b.button_pressed = dif == _dificultad
		b.pressed.connect(func() -> void: _poner_dificultad(dif))
		difs.add_child(b)
		_botones_dif[dif] = b
	_desc_dif = Estilo.etiqueta("", 19, Color(1, 1, 1, 0.75))
	v.add_child(_desc_dif)
	_poner_dificultad(_dificultad)
	if Partida.existe():
		v.add_child(Estilo.etiqueta(tr("NUEVA_SOBRESCRIBIR"), 18, Color(1.0, 0.55, 0.45)))
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 14)
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(botones)
	var volver := Button.new()
	volver.text = tr("MENU_VOLVER")
	volver.custom_minimum_size = Vector2(180, 54)
	volver.pressed.connect(_cerrar_nueva)
	botones.add_child(volver)
	var empezar := Button.new()
	empezar.text = tr("NUEVA_EMPEZAR")
	empezar.custom_minimum_size = Vector2(240, 54)
	empezar.add_theme_font_size_override("font_size", 28)
	empezar.pressed.connect(_empezar)
	botones.add_child(empezar)
	_nueva.visible = false


func _abrir_nueva() -> void:
	_principal.visible = false
	_nueva.visible = true
	_nombre.grab_focus()
	_figura_saluda()


func _cerrar_nueva() -> void:
	_nueva.visible = false
	_principal.visible = true


func _abrir_opciones() -> void:
	_principal.visible = false
	var o := PanelOpciones.new()
	raiz.add_child(o)
	_opciones = o
	o.tree_exited.connect(func() -> void:
		_opciones = null
		_principal.visible = true)


func _poner_skin(i: int) -> void:
	var lista := Aspectos.skins_disponibles()
	_skin_i = posmod(i, lista.size())
	var tipo := lista[_skin_i]
	for c in _figura.get_children():
		c.queue_free()
	_figura.j.clear()
	_figura.mallas.clear()
	_figura.construir(Aspectos.de(tipo))
	_figura.pose(Poses.guardia(), 0.0)
	if _skin_etiqueta:
		_skin_etiqueta.text = tr(Barrios.nombre_personaje(tipo))
		_figura_saluda()


func _figura_saluda() -> void:
	_figura.aplastar(-3.0)
	_figura.pose(Poses.animar_publico(), 0.15)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(_figura):
			_figura.pose(Poses.guardia(), 0.3))


func _poner_dificultad(dif: String) -> void:
	_dificultad = dif
	if _botones_dif.has(dif):
		_botones_dif[dif].button_pressed = true
	if _desc_dif:
		_desc_dif.text = tr("DIFICULTAD_" + dif.to_upper() + "_DESC")


func _empezar() -> void:
	var nombre := _nombre.text.strip_edges()
	if nombre == "":
		nombre = tr("NUEVA_NOMBRE_DEFECTO")
	Partida.nueva(nombre, Aspectos.skins_disponibles()[_skin_i], _dificultad)
	Partida.guardar()
	Sonido.efecto("golpe_fuerte", -4.0)
	nueva_partida.emit()


func _process(delta: float) -> void:
	_reloj += delta
	# La cámara respira un poco, como si alguien mirase desde la acera.
	camara.global_position = _base_cam + _lat * sin(_reloj * 0.23) * 0.35 + Vector3(0, sin(_reloj * 0.41) * 0.06, 0)
	camara.look_at(_sitios.gimnasio + _lat * (-1.8 + sin(_reloj * 0.17) * 0.2) + Vector3(0, 3.4, 0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") and _nueva.visible:
		_cerrar_nueva()
