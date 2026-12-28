class_name Inventario
extends PanelContainer
## Inventario (Tab) con huecos: tres técnicas equipadas como cartas (debajo,
## las aprendidas, para hacer clic o arrastrar a un hueco), los guantes de
## cada mano en dos huecos grandes con su ficha, y la comida en casillas.
## Guantes y técnicas se cambian fuera de las peleas o en la pausa de antes
## de pelear.

signal cerrado
signal cambiado

var se_puede_cambiar := true

var _hueco := 0     ## hueco de técnica elegido (0..2)
var _mano := "d"    ## mano elegida para cambiar guantes
var _ficha: Label   ## descripción del objeto bajo el ratón
var _contenido: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Estilo.tema()
	add_theme_stylebox_override("panel", Estilo.caja(Color(0.1, 0.075, 0.11, 0.97), Estilo.CREMA, 18, 4))
	custom_minimum_size = Vector2(1120, 640)
	Estilo.centrar(self, Vector2(1120, 640))
	var m := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, 22)
	add_child(m)
	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", 12)
	m.add_child(_contenido)
	# Primer hueco libre como elegido.
	_hueco = maxi(0, (Partida.d.tecnicas_equipadas as Array).find(""))
	_construir()


## Rehace todo el contenido (tras cada cambio: es barato y evita desajustes).
func _construir() -> void:
	for h in _contenido.get_children():
		h.queue_free()
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 16)
	_contenido.add_child(cab)
	var t := Estilo.etiqueta(tr("INVENTARIO_TITULO"), 44, Estilo.AMARILLO, true)
	t.rotation_degrees = -2.0
	cab.add_child(t)
	if not se_puede_cambiar:
		var aviso := Estilo.etiqueta(tr("INVENTARIO_NO_EN_PELEA"), 18, Color(1, 0.6, 0.5))
		aviso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cab.add_child(aviso)
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(hueco)
	Estilo.chapa(cab, "moneda", Estilo.DORADO, 28).text = str(int(Partida.d.dinero))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenido.add_child(cols)
	_columna_tecnicas(cols)
	_columna_guantes(cols)
	_columna_comida(cols)
	var pie := HBoxContainer.new()
	_contenido.add_child(pie)
	var ayuda := Estilo.etiqueta(Entrada.texto("INVENTARIO_AYUDA"), 16, Color(1, 1, 1, 0.6))
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ayuda.custom_minimum_size.x = 100
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ayuda.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pie.add_child(ayuda)
	var cerrar_b := Button.new()
	cerrar_b.text = tr("MENU_VOLVER")
	cerrar_b.custom_minimum_size = Vector2(200, 46)
	cerrar_b.pressed.connect(cerrar)
	pie.add_child(cerrar_b)


func _columna(padre: Control, clave: String, ancho: float) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = ancho
	c.add_theme_constant_override("separation", 10)
	c.add_child(Estilo.etiqueta(tr(clave), 26, Estilo.AMARILLO, true))
	padre.add_child(c)
	return c


# --- Técnicas ----------------------------------------------------------

func _columna_tecnicas(cols: Control) -> void:
	var c := _columna(cols, "INVENTARIO_TECNICAS", 340)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	c.add_child(fila)
	for k in 3:
		var id: String = Partida.d.tecnicas_equipadas[k]
		var carta := Carta.new(id, Vector2(104, 132))
		carta.elegida = k == _hueco and se_puede_cambiar
		carta.pressed.connect(func() -> void:
			_hueco = k
			_construir())
		carta.gui_input.connect(func(ev: InputEvent) -> void:
			if se_puede_cambiar and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				_equipar_tecnica(k, ""))
		carta.mouse_entered.connect(func() -> void: _mostrar_ficha_tecnica(id))
		if se_puede_cambiar:
			carta.set_drag_forwarding(Callable(), func(_p: Vector2, d: Variant) -> bool:
				return d is Dictionary and d.get("tecnica", "") != "",
				func(_p: Vector2, d: Variant) -> void: _equipar_tecnica(k, d.tecnica))
		fila.add_child(carta)
	c.add_child(Estilo.etiqueta(tr("INVENTARIO_APRENDIDAS"), 18, Estilo.CREMA, true))
	var aprendidas: Array = (Partida.d.tecnicas as Array).duplicate()
	for id in Partida.d.tecnicas_equipadas:
		if str(id) != "" and not id in aprendidas:
			aprendidas.append(id)
	if aprendidas.is_empty():
		c.add_child(Estilo.etiqueta(tr("INVENTARIO_SIN_TECNICAS"), 17, Color(1, 1, 1, 0.6)))
	var flujo := HFlowContainer.new()
	flujo.add_theme_constant_override("h_separation", 8)
	flujo.add_theme_constant_override("v_separation", 8)
	c.add_child(flujo)
	for id: String in aprendidas:
		var carta := Carta.new(id, Vector2(76, 96))
		carta.disabled = not se_puede_cambiar
		carta.puesta = id in Partida.d.tecnicas_equipadas
		carta.pressed.connect(func() -> void: _equipar_tecnica(_hueco, id))
		carta.mouse_entered.connect(func() -> void: _mostrar_ficha_tecnica(id))
		if se_puede_cambiar:
			carta.set_drag_forwarding(func(_p: Vector2) -> Variant:
				var vista := Carta.new(id, Vector2(76, 96))
				vista.modulate.a = 0.8
				carta.set_drag_preview(vista)
				return {"tecnica": id}, Callable(), Callable())
		flujo.add_child(carta)


func _equipar_tecnica(hueco: int, id: String) -> void:
	if not se_puede_cambiar:
		return
	for h in 3:
		if id != "" and Partida.d.tecnicas_equipadas[h] == id:
			Partida.d.tecnicas_equipadas[h] = ""
	Partida.d.tecnicas_equipadas[hueco] = id
	# Pasa solo al siguiente hueco libre, para ir rellenando con clics.
	var libre := (Partida.d.tecnicas_equipadas as Array).find("")
	if id != "" and libre >= 0:
		_hueco = libre
	cambiado.emit()
	_construir()


func _mostrar_ficha_tecnica(id: String) -> void:
	if id == "" or _ficha == null:
		return
	_ficha.text = "%s: %s · %s" % [tr(Tecnicas.clave_nombre(id)), _flecha(Tecnicas.forma(id)), tr("INVENTARIO_COSTE") % int(Tecnicas.numero(id, "coste_energia"))]


# --- Guantes -----------------------------------------------------------

func _columna_guantes(cols: Control) -> void:
	var c := _columna(cols, "INVENTARIO_GUANTES", 360)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	c.add_child(fila)
	for lado in ["i", "d"]:
		var id: String = Partida.d.guantes[lado]
		var b := _boton_hueco(Vector2(170, 150), lado == _mano and se_puede_cambiar)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		var vista := VistaObjeto.new(100)
		vista.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vista.mostrar(ModelosObjetos.guante_fp(id, lado == "d"), _vista_guante(lado == "d"), Vector3.ZERO, 1.05)
		v.add_child(vista)
		var l := Estilo.etiqueta(tr("INVENTARIO_MANO_" + lado.to_upper()), 17, Estilo.CREMA, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		b.pressed.connect(func() -> void:
			_mano = lado
			_construir())
		b.mouse_entered.connect(func() -> void: _ficha.text = _descripcion_guantes(id))
		fila.add_child(b)
	_ficha = Estilo.etiqueta(_descripcion_guantes(Partida.d.guantes[_mano]), 17, Estilo.AMARILLO)
	_ficha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ficha.custom_minimum_size = Vector2(354, 48)
	c.add_child(_ficha)
	c.add_child(Estilo.etiqueta(tr("INVENTARIO_COLECCION"), 18, Estilo.CREMA, true))
	var flujo := HFlowContainer.new()
	flujo.add_theme_constant_override("h_separation", 8)
	flujo.add_theme_constant_override("v_separation", 8)
	c.add_child(flujo)
	for id: String in _guantes_disponibles():
		var puesto: bool = Partida.d.guantes[_mano] == id
		var b := _boton_hueco(Vector2(64, 64), puesto)
		b.disabled = not se_puede_cambiar
		var vista := VistaObjeto.new(56)
		vista.position = Vector2(4, 4)
		vista.mostrar(ModelosObjetos.guante_fp(id, _mano == "d"), _vista_guante(_mano == "d"), Vector3.ZERO, 1.05)
		vista.apagar(not se_puede_cambiar)
		b.add_child(vista)
		if id.begins_with("dorado_"):
			var estrella := Estilo.etiqueta("★", 16, Estilo.DORADO, true)
			estrella.position = Vector2(44, -4)
			b.add_child(estrella)
		b.pressed.connect(func() -> void:
			Partida.d.guantes[_mano] = id
			cambiado.emit()
			_construir())
		b.mouse_entered.connect(func() -> void: _ficha.text = _descripcion_guantes(id))
		flujo.add_child(b)


## Los guantes de primera persona apuntan a -Z: se ven de lado, con el
## pulgar hacia dentro, para que se reconozca la forma.
static func _vista_guante(derecho: bool) -> Vector3:
	return Vector3(-1.0 if derecho else 1.0, 0.35, -0.55)


## Un botón con forma de hueco crema (elegido: borde amarillo).
func _boton_hueco(tam: Vector2, elegido: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = tam
	b.focus_mode = Control.FOCUS_NONE
	var fondo := Color(0.2, 0.16, 0.21)
	var borde := Estilo.AMARILLO if elegido else Estilo.TINTA
	b.add_theme_stylebox_override("normal", Estilo.caja(fondo, borde, 12, 4 if elegido else 3))
	b.add_theme_stylebox_override("hover", Estilo.caja(fondo.lightened(0.15), Estilo.CREMA if not elegido else borde, 12, 4))
	b.add_theme_stylebox_override("pressed", Estilo.caja(fondo.darkened(0.2), borde, 12, 4))
	b.add_theme_stylebox_override("disabled", Estilo.caja(fondo.darkened(0.3), borde, 12, 3))
	return b


## «Cristal: daño ×1.5 · se rompe · récord 14»: sale de las reglas de cada
## guante (guantes.gd) y del mejor resultado de la colección.
static func _descripcion_guantes(id: String) -> String:
	var partes: Array[String] = []
	var dano := Guantes.multiplicador_dano(id)
	partes.append(TranslationServer.translate("INV_DANO") % str(snappedf(dano, 0.1)) if not is_equal_approx(dano, 1.0) else TranslationServer.translate("INV_EQUILIBRADOS"))
	if Guantes.velocidad(id) < 1.0:
		partes.append(TranslationServer.translate("INV_LENTOS"))
	if Guantes.factor_recarga(id) > 1.0:
		partes.append(TranslationServer.translate("INV_RECARGA"))
	if Guantes.golpes_para_romperse(id) > 0:
		partes.append(TranslationServer.translate("INV_SE_ROMPEN"))
	if Guantes.golpes_para_atar(id) > 0:
		partes.append(TranslationServer.translate("INV_ATAN"))
	if Guantes.alcance_gancho(id) > 0.0:
		partes.append(TranslationServer.translate("INV_ENGANCHAN"))
	if Guantes.tortazo(id):
		partes.append(TranslationServer.translate("INV_TORTAZOS"))
	if Guantes.cuernos(id):
		partes.append(TranslationServer.translate("INV_CUERNOS"))
	if Guantes.vuela(id):
		partes.append(TranslationServer.translate("INV_TRUENO"))
	if Guantes.cadenas(id):
		partes.append(TranslationServer.translate("INV_CADENAS"))
	var base := id.trim_prefix("dorado_")
	if Partida.d.coleccion.has(base) and int(Partida.d.coleccion[base].mejor) >= 0:
		partes.append(TranslationServer.translate("INV_RECORD") % int(Partida.d.coleccion[base].mejor))
	return TranslationServer.translate(Guantes.clave_nombre(id)) + ": " + " · ".join(partes)


static func _guantes_disponibles() -> Array:
	var r := []
	for id: String in Partida.d.coleccion:
		r.append(id)
		# Versión dorada (cristal, hormigón, garfio...): si existe y se ganó.
		if bool(Partida.d.coleccion[id].dorado) and ("dorado_" + id) in Guantes.LISTA:
			r.append("dorado_" + id)
	return r


# --- Comida ------------------------------------------------------------

func _columna_comida(cols: Control) -> void:
	var c := _columna(cols, "INVENTARIO_COMIDA", 300)
	var lista: Array = Partida.d.comida
	var limite := Numeros.i("comida", "limite_inventario")
	var cuenta := {}
	for k in lista:
		cuenta[k] = int(cuenta.get(k, 0)) + 1
	var rejilla := GridContainer.new()
	rejilla.columns = 4
	rejilla.add_theme_constant_override("h_separation", 8)
	rejilla.add_theme_constant_override("v_separation", 8)
	c.add_child(rejilla)
	for tipo in cuenta:
		var b := _boton_hueco(Vector2(66, 66), false)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		var vista := VistaObjeto.new(58)
		vista.position = Vector2(4, 4)
		vista.mostrar(ModelosObjetos.comida(tipo), Vector3(0.3, 0.9, -1.0), Vector3(0, 30, 0), 1.1)
		b.add_child(vista)
		var chapa := Estilo.etiqueta("×%d" % cuenta[tipo], 16, Estilo.AMARILLO, true)
		chapa.position = Vector2(38, 42)
		b.add_child(chapa)
		b.mouse_entered.connect(func() -> void:
			_ficha.text = "%s ×%d · %s" % [tr(Comida.clave_nombre(tipo)), cuenta[tipo], tr("INV_CURA") % int(round(Comida.cura(tipo) * 100.0))])
		rejilla.add_child(b)
	# Huecos libres, punteados.
	for k in clampi(limite - lista.size(), 0, 12 - cuenta.size()):
		rejilla.add_child(HuecoVacio.new(Vector2(66, 66)))
	c.add_child(Estilo.etiqueta(tr("INVENTARIO_LIMITE") % [lista.size(), limite], 17, Color(1, 1, 1, 0.6)))


static func _flecha(forma: String) -> String:
	return {"arriba": "↑", "abajo": "↓", "izquierda": "←", "derecha": "→", "lado": "↔", "u": "U", "u_invertida": "∩", "ocho": "8"}.get(forma, "")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		cerrar()


func cerrar() -> void:
	cerrado.emit()
	queue_free()


# --- Piezas dibujadas --------------------------------------------------

## Carta de técnica: crema, con el trazo, el nombre y el coste. Vacía:
## borde punteado. «elegida»: borde amarillo. «puesta»: ya está en un hueco.
class Carta extends Button:
	var id := ""
	var elegida := false
	var puesta := false

	func _init(i: String, tam: Vector2) -> void:
		id = i
		custom_minimum_size = tam
		focus_mode = Control.FOCUS_NONE
		var nada := StyleBoxEmpty.new()
		for e in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(e, nada)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		var encima := is_hovered() and not disabled
		if id == "":
			var col := Estilo.AMARILLO if elegida else Color(1, 1, 1, 0.35)
			HuecoVacio.punteado(self, r, col)
			return
		var tinta := Estilo.TINTA
		var fondo := Estilo.CREMA
		if disabled or puesta:
			fondo = Color(0.62, 0.58, 0.55)
			tinta = Color(0.28, 0.24, 0.26)
		_caja(r.grow(4), Estilo.AMARILLO if elegida else (Estilo.CREMA if encima else Estilo.TINTA), 12)
		_caja(r, fondo, 9)
		IconoHud.dibujar_forma(self, Tecnicas.forma(id), r.position + Vector2(r.size.x * 0.5, r.size.y * 0.34), r.size.y * 0.42, tinta, maxf(3.0, r.size.y * 0.04))
		var ft := Estilo.fuente_titulo()
		var nombre := tr(Tecnicas.clave_nombre(id)).replace("¡", "").replace("!", "").strip_edges()
		Estilo.nombre_ajustado(self, ft, nombre, r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.74, r.size.x - 8, int(r.size.y * 0.14), tinta)
		var chapa := Rect2(r.position + Vector2(r.size.x * 0.24, r.size.y * 0.8), Vector2(r.size.x * 0.52, r.size.y * 0.15))
		_caja(chapa, Estilo.TINTA, 5)
		var txt := str(int(Tecnicas.numero(id, "coste_energia")))
		var cs := int(chapa.size.y * 0.9)
		var cw := ft.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, cs).x
		draw_string(ft, chapa.position + Vector2((chapa.size.x - cw) * 0.5, chapa.size.y * 0.5 + cs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, cs, Estilo.AMARILLO)

	func _caja(r: Rect2, c: Color, radio: int) -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(radio)
		draw_style_box(s, r)


## Casilla libre con el borde punteado.
class HuecoVacio extends Control:
	func _init(tam: Vector2) -> void:
		custom_minimum_size = tam
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		punteado(self, Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color(1, 1, 1, 0.3))

	static func punteado(ci: CanvasItem, r: Rect2, col: Color) -> void:
		var esquinas := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
		for k in 4:
			ci.draw_dashed_line(esquinas[k], esquinas[(k + 1) % 4], col, 3.0, 8.0)
