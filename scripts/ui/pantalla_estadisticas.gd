class_name PantallaEstadisticas
extends Control
## Al terminar el juego (documento: «Después salen sus estadísticas y la
## clasificación mundial»): primero las estadísticas de la partida, contando
## hacia arriba, y luego la clasificación de los más rápidos de su dificultad.

signal terminado

var _cl: Clasificacion
var _pagina: Control
var _lista: VBoxContainer
var _estado: Label
var _apodo: LineEdit
var _caja_envio: Control
var _aviso_apodo: Label
var _tiempo := 0.0
var _dificultad := "normal"
var _peticion := 0  ## solo vale la respuesta a la última petición


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Estilo.tema()
	_cl = Clasificacion.new()
	add_child(_cl)
	_tiempo = float(Partida.d.get("tiempo_final", -1.0))
	if _tiempo < 0.0:
		_tiempo = Estadisticas.valor("tiempo")
	_dificultad = str(Partida.d.get("dificultad", "normal"))
	var fondo := ColorRect.new()
	fondo.color = Color(0.05, 0.035, 0.06)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	Entrada.capturar(false)
	_estadisticas()


func _cambiar_pagina(p: Control) -> void:
	if _pagina:
		_pagina.queue_free()
	_pagina = p
	p.modulate.a = 0.0
	add_child(p)
	create_tween().tween_property(p, "modulate:a", 1.0, 0.35)


func _titulo(v: VBoxContainer, clave: String, sub: String) -> void:
	var t := Estilo.etiqueta(tr(clave), 50, Estilo.AMARILLO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := Estilo.etiqueta(sub, 20, Color(1, 1, 1, 0.8))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)


# ---------------------------------------------------------------------
#  1. Estadísticas
# ---------------------------------------------------------------------

func _estadisticas() -> void:
	var v := VBoxContainer.new()
	Estilo.centrar(v, Vector2(980, 690))
	v.add_theme_constant_override("separation", 8)
	_titulo(v, "EST_TITULO", "%s  ·  %s" % [str(Partida.d.get("nombre", "")), tr("DIFICULTAD_" + _dificultad.to_upper())])
	# El tiempo, grande.
	var caja_t := PanelContainer.new()
	var st_t := Estilo.caja(Color(0.12, 0.08, 0.05, 0.95), Estilo.DORADO, 16, 3)
	st_t.content_margin_top = 2
	st_t.content_margin_bottom = 2
	caja_t.add_theme_stylebox_override("panel", st_t)
	v.add_child(caja_t)
	var ht := HBoxContainer.new()
	ht.alignment = BoxContainer.ALIGNMENT_CENTER
	ht.add_theme_constant_override("separation", 22)
	caja_t.add_child(ht)
	ht.add_child(Estilo.etiqueta(tr("EST_TIEMPO"), 30, Estilo.CREMA, true))
	var lt := Estilo.etiqueta("0:00", 46, Estilo.DORADO, true)
	ht.add_child(lt)
	# El resto, en dos columnas.
	var rej := GridContainer.new()
	rej.columns = 2
	rej.add_theme_constant_override("h_separation", 26)
	rej.add_theme_constant_override("v_separation", 6)
	v.add_child(rej)
	var datos := Estadisticas.todas()
	var animar: Array = [[lt, "tiempo", _tiempo]]
	for k: String in Estadisticas.ORDEN:
		if k == "tiempo":
			continue
		var fila := PanelContainer.new()
		var st_f := Estilo.caja(Color(0.1, 0.07, 0.1, 0.9), Color(1, 1, 1, 0.25), 10, 2)
		st_f.content_margin_top = 3
		st_f.content_margin_bottom = 3
		st_f.shadow_size = 0
		fila.add_theme_stylebox_override("panel", st_f)
		fila.custom_minimum_size = Vector2(477, 0)
		var h := HBoxContainer.new()
		fila.add_child(h)
		var n := Estilo.etiqueta(tr("EST_" + k.to_upper()), 21)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		var col := Estilo.ROJO if k in ["golpes_recibidos", "derrotas", "esquivas_falladas"] else Estilo.CREMA
		if k == "guantes_dorados":
			col = Estilo.DORADO
		var val := Estilo.etiqueta("0", 24, col, true)
		h.add_child(val)
		rej.add_child(fila)
		animar.append([val, k, float(datos[k])])
	var corona := str(Partida.d.get("corona", ""))
	if corona != "":
		var c := Estilo.etiqueta(tr("EST_CORONA") % tr("CORONA_" + corona.to_upper()), 21, Color(1, 1, 1, 0.75))
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(c)
	var seguir := Button.new()
	seguir.text = tr("EST_VER_CLASIFICACION")
	seguir.custom_minimum_size = Vector2(0, 52)
	seguir.pressed.connect(_clasificacion)
	v.add_child(seguir)
	_cambiar_pagina(v)
	seguir.grab_focus.call_deferred()
	var dur := Numeros.f("clasificacion", "segundos_contar")
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_method(func(a: float) -> void:
		for x in animar:
			if is_instance_valid(x[0]):
				(x[0] as Label).text = Estadisticas.texto(x[1], float(x[2]) * a)
		, 0.0, 1.0, dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: Sonido.efecto("victoria", -6.0, 1.2, 0.0))


# ---------------------------------------------------------------------
#  2. Clasificación
# ---------------------------------------------------------------------

func _clasificacion() -> void:
	Sonido.efecto("agarre", -6.0)
	var v := VBoxContainer.new()
	Estilo.centrar(v, Vector2(860, 690))
	v.add_theme_constant_override("separation", 7)
	_titulo(v, "CLASIF_TITULO", tr("CLASIF_SUB") % [tr("DIFICULTAD_" + _dificultad.to_upper()), Clasificacion.version()])
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", Estilo.caja(Color(0.08, 0.06, 0.09, 0.95), Estilo.CREMA, 14, 3))
	caja.custom_minimum_size = Vector2(860, 352)
	v.add_child(caja)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 2)
	caja.add_child(_lista)
	_estado = Estilo.etiqueta(tr("CLASIF_CARGANDO"), 19, Color(1, 1, 1, 0.7))
	_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_estado)
	# Enviar la marca (opcional, documento: «enviar la marca es opcional»).
	var envio := VBoxContainer.new()
	envio.add_theme_constant_override("separation", 6)
	_caja_envio = envio
	v.add_child(envio)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	envio.add_child(h)
	var tu := Estilo.etiqueta(tr("CLASIF_TU_TIEMPO") % Estadisticas.formato_tiempo(_tiempo), 24, Estilo.DORADO, true)
	tu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(tu)
	_apodo = LineEdit.new()
	_apodo.placeholder_text = tr("CLASIF_APODO")
	_apodo.max_length = Numeros.i("clasificacion", "apodo_maximo")
	_apodo.custom_minimum_size = Vector2(250, 50)
	_apodo.text = _apodo_inicial()
	_apodo.text_changed.connect(func(_t: String) -> void:
		_aviso_apodo.text = ""
		_aviso_apodo.visible = false)
	h.add_child(_apodo)
	var enviar := Button.new()
	enviar.text = tr("CLASIF_ENVIAR")
	enviar.custom_minimum_size = Vector2(210, 50)
	enviar.pressed.connect(_enviar)
	h.add_child(enviar)
	var no := Button.new()
	no.text = tr("CLASIF_NO_ENVIAR")
	no.custom_minimum_size = Vector2(150, 50)
	no.pressed.connect(func() -> void:
		_guardar_local(_apodo.text if Clasificacion.problema_apodo(_apodo.text) == "" else tr("CLASIF_YO"))
		_caja_envio.visible = false
		_estado.text = tr("CLASIF_NO_ENVIADA"))
	h.add_child(no)
	_aviso_apodo = Estilo.etiqueta("", 18, Color(1.0, 0.55, 0.45))
	_aviso_apodo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_apodo.visible = false
	envio.add_child(_aviso_apodo)
	envio.visible = not bool(Partida.d.get("marca_enviada", false))
	if bool(Partida.d.get("de_prueba", false)) and not _filas_falsas():
		# Partida con atajos de prueba: no cuenta para la clasificación.
		envio.visible = false
		_estado.text = tr("CLASIF_DE_PRUEBA")
	var menu := Button.new()
	menu.text = tr("CLASIF_SEGUIR")
	menu.custom_minimum_size = Vector2(0, 50)
	menu.pressed.connect(func() -> void: terminado.emit())
	v.add_child(menu)
	_cambiar_pagina(v)
	if envio.visible:
		_apodo.grab_focus.call_deferred()
	else:
		menu.grab_focus.call_deferred()
	_cl.lista.connect(_poner_lista)
	_pedir()


func _pedir() -> void:
	_peticion += 1
	_cl.pedir(_dificultad, _tiempo, _peticion)


func _apodo_inicial() -> String:
	var n := str(Partida.d.get("nombre", "")).strip_edges().left(Numeros.i("clasificacion", "apodo_maximo"))
	return n if Clasificacion.problema_apodo(n) == "" else ""


func _poner_lista(filas: Array, puesto: int, en_linea: bool, peticion: int) -> void:
	if peticion != _peticion:
		return
	for c in _lista.get_children():
		c.queue_free()
	var cab := _fila("#", tr("CLASIF_COL_APODO"), tr("CLASIF_COL_TIEMPO"), Color(1, 1, 1, 0.55), false)
	_lista.add_child(cab)
	if filas.is_empty():
		var vacia := Estilo.etiqueta(tr("CLASIF_VACIA"), 22, Color(1, 1, 1, 0.6))
		vacia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lista.add_child(vacia)
	var i := 1
	for m in filas:
		var col := Estilo.CREMA
		match i:
			1: col = Estilo.DORADO
			2: col = Color(0.85, 0.88, 0.95)
			3: col = Color(0.85, 0.55, 0.3)
		var mio := bool(Partida.d.get("marca_enviada", false)) and int(m.get("tiempo", 0)) == int(round(_tiempo)) and str(m.get("apodo", "")) == str(Partida.d.get("apodo", ""))
		_lista.add_child(_fila(str(i), str(m.get("apodo", "?")), Estadisticas.formato_tiempo(float(m.get("tiempo", 0))), col, mio))
		i += 1
	var donde := tr("CLASIF_EN_LINEA") if en_linea else (tr("CLASIF_LOCAL") if not Clasificacion.configurada() else tr("CLASIF_SIN_CONEXION"))
	if puesto > 0:
		donde += "  ·  " + tr("CLASIF_PUESTO") % puesto
	var pend := Clasificacion.pendientes().size()
	if pend > 0:
		donde += "  ·  " + tr("CLASIF_PENDIENTES") % pend
	if bool(Partida.d.get("de_prueba", false)) and not _filas_falsas():
		donde += "\n" + tr("CLASIF_DE_PRUEBA")
	_estado.text = donde


func _fila(pos: String, apodo: String, tiempo: String, col: Color, resaltar: bool) -> Control:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1.0, 0.78, 0.25, 0.18) if resaltar else Color(0, 0, 0, 0)
	st.set_corner_radius_all(8)
	st.content_margin_left = 14
	st.content_margin_right = 14
	p.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new()
	p.add_child(h)
	var a := Estilo.etiqueta(pos, 21, col, true)
	a.custom_minimum_size = Vector2(60, 0)
	h.add_child(a)
	var b := Estilo.etiqueta(apodo, 21, col)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b)
	h.add_child(Estilo.etiqueta(tiempo, 21, col, true))
	return p


func _guardar_local(apodo: String) -> void:
	if bool(Partida.d.get("marca_guardada", false)) or _filas_falsas():
		return
	Partida.d.marca_guardada = true
	Clasificacion.guardar_local(Clasificacion.marca(apodo, _tiempo, _dificultad))
	Partida.guardar()


func _filas_falsas() -> bool:
	return not Clasificacion.filas_falsas.is_empty()


func _enviar() -> void:
	var problema := Clasificacion.problema_apodo(_apodo.text)
	if problema != "":
		_aviso_apodo.text = tr(problema)
		_aviso_apodo.visible = true
		Sonido.efecto("no", -6.0)
		return
	var apodo := _apodo.text.strip_edges()
	_guardar_local(apodo)
	Partida.d.apodo = apodo
	Partida.d.marca_enviada = true
	Partida.guardar()
	_caja_envio.visible = false
	_estado.text = tr("CLASIF_ENVIANDO")
	var m := Clasificacion.marca(apodo, _tiempo, _dificultad)
	if _filas_falsas():
		Clasificacion.filas_falsas.append(m)
		_pedir()
		return
	_cl.enviar(m)
	var ok: bool = await _cl.enviada
	Sonido.efecto("victoria" if ok else "no", -6.0, 1.2, 0.0)
	_pedir()
