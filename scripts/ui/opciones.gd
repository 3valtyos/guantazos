class_name PanelOpciones
extends PanelContainer
## Opciones (apartado 8): teclas, volumen, idiomas de voz y subtítulos,
## intensidad del filtro, movimiento de la cámara y colores alternativos.

signal cerrado

var _esperando_tecla := ""
var _botones_tecla := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Estilo.tema()
	custom_minimum_size = Vector2(980, 620)
	Estilo.centrar(self, Vector2(980, 620))
	var margen := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 26)
	add_child(margen)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	margen.add_child(v)
	var titulo := Estilo.etiqueta(tr("OPCIONES_TITULO"), 44, Estilo.AMARILLO, true)
	v.add_child(titulo)
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 30)
	columnas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(columnas)
	var izq := VBoxContainer.new()
	izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izq.add_theme_constant_override("separation", 8)
	columnas.add_child(izq)
	_deslizador(izq, "OPCIONES_VOLUMEN_GENERAL", "volumen_general", 0.0, 1.0)
	_deslizador(izq, "OPCIONES_VOLUMEN_MUSICA", "volumen_musica", 0.0, 1.0)
	_deslizador(izq, "OPCIONES_VOLUMEN_EFECTOS", "volumen_efectos", 0.0, 1.0)
	_deslizador(izq, "OPCIONES_VOLUMEN_VOCES", "volumen_voces", 0.0, 1.0)
	_deslizador(izq, "OPCIONES_FILTRO", "filtro", 1.0, 4.0, 1.0)
	_deslizador(izq, "OPCIONES_MOVIMIENTO_CAMARA", "movimiento_camara", 0.0, 1.0)
	_deslizador(izq, "OPCIONES_SENSIBILIDAD", "sensibilidad", 0.2, 3.0)
	_idioma(izq, "OPCIONES_IDIOMA_SUBTITULOS", "idioma_subtitulos")
	_idioma(izq, "OPCIONES_IDIOMA_VOCES", "idioma_voces")
	var cb := CheckButton.new()
	cb.text = tr("OPCIONES_COLORES_ALTERNATIVOS")
	cb.button_pressed = Ajustes.colores_alternativos
	cb.add_theme_font_size_override("font_size", 20)
	cb.toggled.connect(func(si: bool) -> void:
		Ajustes.colores_alternativos = si
		Ajustes.aplicar())
	izq.add_child(cb)
	var cb2 := CheckButton.new()
	cb2.text = tr("OPCION_ARENA_TECLA")
	cb2.button_pressed = Ajustes.arena_con_tecla
	cb2.add_theme_font_size_override("font_size", 20)
	cb2.toggled.connect(func(si: bool) -> void:
		Ajustes.arena_con_tecla = si)
	izq.add_child(cb2)
	var der_caja := VBoxContainer.new()
	der_caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columnas.add_child(der_caja)
	der_caja.visible = not Entrada.tactil  # en el móvil no hay teclas que cambiar
	der_caja.add_child(Estilo.etiqueta(tr("OPCIONES_TECLAS"), 26, Estilo.AMARILLO, true))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 400)
	der_caja.add_child(scroll)
	var der := VBoxContainer.new()
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	der.add_theme_constant_override("separation", 4)
	scroll.add_child(der)
	for a: String in Ajustes.ACCIONES:
		var h := HBoxContainer.new()
		var l := Estilo.etiqueta(tr("ACCION_" + a.to_upper()), 19)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(170, 34)
		b.add_theme_font_size_override("font_size", 18)
		b.text = Ajustes.nombre_tecla(a)
		b.pressed.connect(func() -> void:
			_esperando_tecla = a
			b.text = tr("OPCIONES_PULSA_TECLA"))
		_botones_tecla[a] = b
		h.add_child(b)
		der.add_child(h)
	var volver := Button.new()
	volver.text = tr("MENU_VOLVER")
	volver.custom_minimum_size = Vector2(260, 52)
	volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	volver.pressed.connect(cerrar)
	v.add_child(volver)


func _deslizador(padre: Control, clave: String, prop: String, minimo: float, maximo: float, paso: float = 0.05) -> void:
	var h := HBoxContainer.new()
	var l := Estilo.etiqueta(tr(clave), 19)
	l.custom_minimum_size = Vector2(250, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = paso
	s.value = float(Ajustes.get(prop))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(160, 30)
	s.value_changed.connect(func(x: float) -> void:
		if typeof(Ajustes.get(prop)) == TYPE_INT:
			Ajustes.set(prop, int(x))
		else:
			Ajustes.set(prop, x)
		Ajustes.aplicar())
	h.add_child(s)
	padre.add_child(h)


func _idioma(padre: Control, clave: String, prop: String) -> void:
	var h := HBoxContainer.new()
	var l := Estilo.etiqueta(tr(clave), 19)
	l.custom_minimum_size = Vector2(250, 0)
	h.add_child(l)
	var o := OptionButton.new()
	o.add_theme_font_size_override("font_size", 20)
	var idiomas: Array = Ajustes.IDIOMAS
	for k in idiomas.size():
		# Cada idioma con su propio nombre: así lo encuentra quien no
		# entiende el que está puesto.
		o.add_item(Ajustes.NOMBRE_IDIOMA[idiomas[k]], k)
		if Ajustes.get(prop) == idiomas[k]:
			o.select(k)
	o.item_selected.connect(func(k: int) -> void:
		Ajustes.set(prop, idiomas[k])
		Ajustes.aplicar())
	h.add_child(o)
	padre.add_child(h)


func _input(event: InputEvent) -> void:
	if _esperando_tecla == "" or not visible:
		return
	var codigo := 0
	if event is InputEventKey and event.pressed:
		codigo = (event as InputEventKey).physical_keycode
	elif event is InputEventMouseButton and event.pressed:
		codigo = -(event as InputEventMouseButton).button_index
	if codigo == 0:
		return
	get_viewport().set_input_as_handled()
	Ajustes.teclas[_esperando_tecla] = codigo
	Ajustes.aplicar()
	_botones_tecla[_esperando_tecla].text = Ajustes.nombre_tecla(_esperando_tecla)
	_esperando_tecla = ""


func cerrar() -> void:
	Ajustes.guardar()
	cerrado.emit()
	queue_free()
