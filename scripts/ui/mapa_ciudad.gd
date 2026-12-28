class_name MapaCiudad
extends Control
## Mapa de la ciudad (tecla M): todos los barrios pegados, cada uno con lo
## que ya se ha explorado, y los huecos de los barrios que aún no existen.
## Clic en un barrio: se amplía y sale su ficha (jefe, maestro, matones,
## peligro, escondites...). Clic derecho, rueda hacia atrás o Esc: vuelve a
## la ciudad. Esc otra vez o M: se cierra.

signal cerrar

## Un diccionario por barrio construido (ver Barrio._entradas_mapa):
## id, rect (metros, en la ciudad), tex, explorado, marcas [{pos: Vector2, tipo}],
## nombre, capitulo, conocido, abierto, estado, color, info [[etiqueta, valor]].
var entradas: Array = []
var reservados: Array = []  ## {rect: Rect2, campeon: bool}
var jugador_pos := Vector2.ZERO  ## en metros, en la ciudad
var jugador_yaw := 0.0
var actual := ""  ## barrio en el que está el jugador

const ANCHO_FICHA := 420.0
const COL_FONDO := Color(0.06, 0.05, 0.08)
const COL_EDIF := Color(0.36, 0.3, 0.32)
const COL_NIEBLA := Color(0.07, 0.06, 0.09)
const COL_RESERVADO := Color(0.16, 0.14, 0.19)

var _vista := Rect2()  ## parte de la ciudad (en metros) que se ve
var _area := Rect2()  ## dónde se dibuja en la pantalla
var _elegido := ""  ## barrio ampliado ("" = la ciudad entera)
var _sobre := ""  ## barrio bajo el ratón
var _niebla := {}  ## id -> ImageTexture
var _ficha: PanelContainer
var _caja: VBoxContainer
var _aviso: Label
var _t_aviso := 0.0
var _t := 0.0
var _tw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for e in entradas:
		_niebla[e.id] = _textura_niebla(e)
	_crear_ficha()
	_aviso = Estilo.etiqueta("", 22, Estilo.AMARILLO)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_aviso.offset_top = -96
	_aviso.offset_bottom = -64
	_aviso.offset_left = -400
	_aviso.offset_right = 400
	_aviso.modulate.a = 0.0
	add_child(_aviso)
	resized.connect(func() -> void:
		if _tw == null or not _tw.is_running():
			_vista = _vista_de(_elegido)
			_area = _area_de(_elegido)
			_colocar_ficha(_elegido != "", false))
	_vista = _vista_de("")
	_area = _area_de("")
	Sonido.efecto("recoger", -10.0, 1.1, 0.0)


func _process(delta: float) -> void:
	_t += delta
	if _t_aviso > 0.0:
		_t_aviso -= delta
		_aviso.modulate.a = clampf(_t_aviso * 2.0, 0.0, 1.0)
	queue_redraw()


# ---------------------------------------------------------------------
#  Vistas: la ciudad entera o un barrio
# ---------------------------------------------------------------------

func _vista_de(bid: String) -> Rect2:
	if bid != "":
		for e in entradas:
			if e.id == bid:
				return (e.rect as Rect2).grow(6.0)
	var r := Rect2()
	var primero := true
	for e in entradas:
		r = e.rect if primero else r.merge(e.rect)
		primero = false
	for rv in reservados:
		r = r.merge(rv.rect)
	return r.grow(12.0)


func _area_de(bid: String) -> Rect2:
	var s := size if size != Vector2.ZERO else get_viewport_rect().size
	if bid == "":
		return Rect2(40, 96, s.x - 80, s.y - 170)
	return Rect2(32, 86, s.x - ANCHO_FICHA - 80, s.y - 130)


func _escala() -> float:
	return minf(_area.size.x / _vista.size.x, _area.size.y / _vista.size.y)


func _origen() -> Vector2:
	return _area.get_center() - _vista.get_center() * _escala()


func a_pantalla(p: Vector2) -> Vector2:
	return _origen() + p * _escala()


func a_ciudad(q: Vector2) -> Vector2:
	return (q - _origen()) / _escala()


## Amplía un barrio y saca su ficha.
func ampliar(bid: String) -> void:
	if bid == _elegido:
		return
	_elegido = bid
	_llenar_ficha(bid)
	_ir(_vista_de(bid), _area_de(bid))
	_colocar_ficha(true, true)
	Sonido.efecto("zas", -8.0, 1.3, 0.0)


## De vuelta a la ciudad entera.
func volver() -> void:
	if _elegido == "":
		return
	_elegido = ""
	_ir(_vista_de(""), _area_de(""))
	_colocar_ficha(false, true)
	Sonido.efecto("zas", -10.0, 0.85, 0.0)


func elegido() -> String:
	return _elegido


func _ir(vista_fin: Rect2, area_fin: Rect2) -> void:
	var v0 := _vista
	var a0 := _area
	if _tw and _tw.is_running():
		_tw.kill()
	_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tw.tween_method(func(k: float) -> void:
		_vista = Rect2(v0.position.lerp(vista_fin.position, k), v0.size.lerp(vista_fin.size, k))
		_area = Rect2(a0.position.lerp(area_fin.position, k), a0.size.lerp(area_fin.size, k)),
		0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _barrio_en(q: Vector2) -> String:
	for e in entradas:
		if (e.rect as Rect2).has_point(q):
			return e.id
	return ""


func _reservado_en(q: Vector2) -> bool:
	for rv in reservados:
		if (rv.rect as Rect2).has_point(q):
			return true
	return false


func _avisar(texto: String) -> void:
	_aviso.text = texto
	_t_aviso = 2.2


# ---------------------------------------------------------------------
#  Ratón y teclado
# ---------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var antes := _sobre
		_sobre = _barrio_en(a_ciudad(ev.position))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _sobre != "" and _sobre != _elegido else Control.CURSOR_ARROW
		if _sobre != antes and _sobre != "":
			Sonido.efecto("paso", -12.0, 1.6, 0.0)
	elif ev is InputEventMouseButton and ev.pressed:
		var q := a_ciudad(ev.position)
		match ev.button_index:
			MOUSE_BUTTON_LEFT:
				var bid := _barrio_en(q)
				if bid != "":
					ampliar(bid)
				elif _reservado_en(q):
					_avisar(tr("MAPA_RESERVADO"))
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_DOWN:
				volver()
			MOUSE_BUTTON_WHEEL_UP:
				var bid := _barrio_en(q)
				if bid != "":
					ampliar(bid)
		accept_event()


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		if _elegido != "":
			volver()
		else:
			cerrar.emit()


# ---------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------

func _textura_niebla(e: Dictionary) -> ImageTexture:
	var celda := Numeros.f("mapa", "tamano_celda")
	var r: Rect2 = e.rect
	var n := Vector2i(int(ceil(r.size.x / celda)), int(ceil(r.size.y / celda)))
	var img := Image.create(n.x, n.y, false, Image.FORMAT_RGBA8)
	img.fill(COL_NIEBLA)
	if e.conocido:
		for k: Vector2i in e.explorado:
			if k.x >= 0 and k.y >= 0 and k.x < n.x and k.y < n.y:
				img.set_pixel(k.x, k.y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COL_FONDO)
	var esc := _escala()
	var celda := Numeros.f("mapa", "tamano_celda")
	var f := Estilo.fuente_titulo()
	var ft := Estilo.fuente_texto()
	# Huecos reservados: barrios que aún no existen (el del campeón, en el centro).
	for rv in reservados:
		var r := _rect_pantalla(rv.rect)
		draw_rect(r, Color(0.24, 0.1, 0.12) if rv.campeon else COL_RESERVADO)
		draw_rect(r, Color(1, 1, 1, 0.12), false, 2.0)
		var t := "?"
		var tam := int(clampf(r.size.y * 0.35, 18, 90))
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(f, r.get_center() + Vector2(-w * 0.5, tam * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1, 0.18))
	# Barrios construidos
	for e in entradas:
		var r := _rect_pantalla(e.rect)
		draw_rect(r, COL_EDIF)
		if e.tex:
			draw_texture_rect(e.tex, r, false)
		var n: ImageTexture = _niebla[e.id]
		draw_texture_rect(n, Rect2(r.position, Vector2(n.get_width(), n.get_height()) * celda * esc), false)
		if not e.abierto:
			draw_rect(r, Color(0, 0, 0, 0.35))
	# Marcas: en la ciudad solo las grandes; de cerca, todas.
	for e in entradas:
		if not e.conocido:
			continue
		var cerca: bool = e.id == _elegido
		for mk in e.marcas:
			if not cerca and not mk.tipo in ["jefe", "maestro"]:
				continue
			_marca(a_pantalla(mk.pos), mk.tipo, 9.0 if cerca else 6.0)
	# Bordes y nombres
	for e in entradas:
		var r := _rect_pantalla(e.rect)
		var resaltado: bool = e.id == _sobre or e.id == _elegido
		var col := Estilo.AMARILLO if resaltado else Color(Estilo.CREMA, 0.55)
		draw_rect(r, col, false, 4.0 if resaltado else 2.0)
		if not e.abierto and _elegido == "":
			_candado(r.get_center(), clampf(r.size.y * 0.12, 14, 40))
		if _elegido != "":
			continue  # de cerca, el nombre va en la ficha
		var p := r.position + Vector2(10, 10)
		var cap := str(e.capitulo).to_upper()
		var nom := str(e.nombre)
		var tn := int(clampf(r.size.x * 0.085, 16, 30))
		var ancho := maxf(ft.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, f.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tn).x)
		ancho = maxf(ancho, ft.get_string_size(str(e.estado), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
		draw_rect(Rect2(p - Vector2(6, 4), Vector2(ancho + 12, tn + 46)), Color(0, 0, 0, 0.7))
		draw_string(ft, p + Vector2(0, 13), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Estilo.CREMA, 0.75))
		draw_string(f, p + Vector2(0, 16 + tn), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tn, Estilo.AMARILLO if resaltado else Estilo.CREMA)
		draw_string(ft, p + Vector2(0, 34 + tn), str(e.estado), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, e.color)
	# El jugador
	var pj := a_pantalla(jugador_pos)
	var lat := 1.0 + 0.15 * sin(_t * 5.0)
	draw_circle(pj, 15.0 * lat, Color(0.3, 0.85, 1.0, 0.25))
	_flecha(pj, -jugador_yaw, 12.0)
	# Título y ayuda
	var titulo := tr("MAPA_CIUDAD")
	for e in entradas:
		if e.id == _elegido:
			titulo += "  ›  " + str(e.nombre)
	draw_string(f, Vector2(40, 58), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Estilo.CREMA)
	var ayuda := Entrada.texto("MAPA_AYUDA_CIUDAD") % Ajustes.nombre_tecla("mapa") if _elegido == "" else Entrada.texto("MAPA_AYUDA_BARRIO")
	draw_string(ft, Vector2(40, size.y - 28), ayuda, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Estilo.CREMA, 0.7))


func _rect_pantalla(r: Rect2) -> Rect2:
	var a := a_pantalla(r.position)
	return Rect2(a, r.size * _escala())


func _candado(c: Vector2, t: float) -> void:
	draw_arc(c + Vector2(0, -t * 0.35), t * 0.42, PI, TAU, 16, Estilo.CREMA, t * 0.16)
	draw_rect(Rect2(c + Vector2(-t * 0.65, -t * 0.35), Vector2(t * 1.3, t * 1.05)), Estilo.TINTA)
	draw_rect(Rect2(c + Vector2(-t * 0.55, -t * 0.27), Vector2(t * 1.1, t * 0.9)), Estilo.CREMA)
	draw_circle(c + Vector2(0, t * 0.1), t * 0.14, Estilo.TINTA)


func _marca(p: Vector2, tipo: String, r: float) -> void:
	match tipo:
		"jefe":
			draw_circle(p, r * 1.4, Color(0.1, 0.05, 0.05))
			draw_circle(p, r * 1.1, Color(0.9, 0.15, 0.12))
			draw_rect(Rect2(p + Vector2(-r * 0.25, -r * 0.8), Vector2(r * 0.5, r * 1.1)), Color(1, 0.9, 0.8))
		"pelea":
			draw_circle(p, r, Color(0.1, 0.05, 0.05))
			draw_circle(p, r * 0.72, Color(1.0, 0.55, 0.15))
		"puesto":
			draw_rect(Rect2(p - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), Color(0.1, 0.05, 0.05))
			draw_rect(Rect2(p - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), Color(0.4, 0.85, 0.35))
		"gimnasio":
			draw_rect(Rect2(p - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), Color(0.1, 0.05, 0.05))
			draw_rect(Rect2(p - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), Color(0.55, 0.65, 0.95))
		"maestro":
			draw_circle(p, r, Color(0.1, 0.05, 0.05))
			draw_circle(p, r * 0.72, Color(0.75, 0.5, 1.0))
		"salida":
			draw_circle(p, r, Color(0.1, 0.05, 0.05))
			draw_circle(p, r * 0.72, Color(0.3, 0.75, 1.0))


func _flecha(p: Vector2, ang: float, tam: float) -> void:
	var d := Vector2(0, -1).rotated(ang)
	var o := d.orthogonal()
	var pts := PackedVector2Array([p + d * tam, p - d * tam * 0.6 + o * tam * 0.7, p - d * tam * 0.25, p - d * tam * 0.6 - o * tam * 0.7])
	draw_colored_polygon(pts, Color(0.1, 0.05, 0.05))
	var pts2 := PackedVector2Array()
	for q in pts:
		pts2.append(p + (q - p) * 0.7)
	draw_colored_polygon(pts2, Color(0.3, 0.85, 1.0))


# ---------------------------------------------------------------------
#  Ficha del barrio
# ---------------------------------------------------------------------

func _crear_ficha() -> void:
	_ficha = PanelContainer.new()
	_ficha.add_theme_stylebox_override("panel", Estilo.caja())
	_ficha.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_ficha)
	var m := MarginContainer.new()
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(k, 20)
	_ficha.add_child(m)
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 8)
	m.add_child(_caja)
	_colocar_ficha(false, false)


func _colocar_ficha(fuera: bool, animar: bool) -> void:
	var s := size if size != Vector2.ZERO else get_viewport_rect().size
	_ficha.size = Vector2(ANCHO_FICHA, s.y - 130)
	var x_fin := s.x - ANCHO_FICHA - 32 if fuera else s.x + 20
	var y := 86.0
	if animar:
		var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_ficha, "position", Vector2(x_fin, y), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_ficha.position = Vector2(x_fin, y)


func _llenar_ficha(bid: String) -> void:
	for n in _caja.get_children():
		n.queue_free()
	var e: Dictionary = {}
	for x in entradas:
		if x.id == bid:
			e = x
	if e.is_empty():
		return
	_caja.add_child(Estilo.etiqueta(str(e.capitulo).to_upper(), 18, Color(Estilo.CREMA, 0.7)))
	_caja.add_child(Estilo.etiqueta(str(e.nombre), 40, Estilo.AMARILLO, true))
	var est := Estilo.etiqueta(str(e.estado), 22, e.color)
	est.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caja.add_child(est)
	if bid == actual:
		_caja.add_child(Estilo.etiqueta(tr("MAPA_ESTAS_AQUI"), 18, Estilo.CIAN))
	_caja.add_child(HSeparator.new())
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 14)
	rejilla.add_theme_constant_override("v_separation", 9)
	_caja.add_child(rejilla)
	for linea in e.info:
		var k := Estilo.etiqueta(str(linea[0]), 18, Color(Estilo.CREMA, 0.6))
		k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rejilla.add_child(k)
		var v := Estilo.etiqueta(str(linea[1]), 19, Estilo.CREMA)
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.custom_minimum_size.x = ANCHO_FICHA - 190
		rejilla.add_child(v)
	if e.conocido:
		_caja.add_child(HSeparator.new())
		_caja.add_child(_leyenda())


## Qué es cada marca del mapa.
func _leyenda() -> Control:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 4)
	for par in [["jefe", "MAPA_LEYENDA_JEFE"], ["pelea", "MAPA_LEYENDA_PELEA"], ["puesto", "MAPA_LEYENDA_PUESTO"],
			["maestro", "MAPA_LEYENDA_MAESTRO"], ["salida", "MAPA_LEYENDA_SALIDA"], ["gimnasio", "MAPA_LEYENDA_GIMNASIO"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var icono := Control.new()
		icono.custom_minimum_size = Vector2(22, 22)
		var tipo: String = par[0]
		icono.draw.connect(func() -> void:
			_marca_en(icono, Vector2(11, 11), tipo))
		h.add_child(icono)
		h.add_child(Estilo.etiqueta(tr(par[1]), 16, Color(Estilo.CREMA, 0.8)))
		g.add_child(h)
	return g


## La misma marca que en el mapa, dibujada en otro control (la leyenda).
func _marca_en(c: Control, p: Vector2, tipo: String) -> void:
	var r := 7.0
	match tipo:
		"jefe":
			c.draw_circle(p, r * 1.4, Color(0.1, 0.05, 0.05))
			c.draw_circle(p, r * 1.1, Color(0.9, 0.15, 0.12))
			c.draw_rect(Rect2(p + Vector2(-r * 0.25, -r * 0.8), Vector2(r * 0.5, r * 1.1)), Color(1, 0.9, 0.8))
		"pelea":
			c.draw_circle(p, r, Color(0.1, 0.05, 0.05))
			c.draw_circle(p, r * 0.72, Color(1.0, 0.55, 0.15))
		"puesto":
			c.draw_rect(Rect2(p - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), Color(0.1, 0.05, 0.05))
			c.draw_rect(Rect2(p - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), Color(0.4, 0.85, 0.35))
		"gimnasio":
			c.draw_rect(Rect2(p - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), Color(0.1, 0.05, 0.05))
			c.draw_rect(Rect2(p - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), Color(0.55, 0.65, 0.95))
		"maestro":
			c.draw_circle(p, r, Color(0.1, 0.05, 0.05))
			c.draw_circle(p, r * 0.72, Color(0.75, 0.5, 1.0))
		"salida":
			c.draw_circle(p, r, Color(0.1, 0.05, 0.05))
			c.draw_circle(p, r * 0.72, Color(0.3, 0.75, 1.0))
