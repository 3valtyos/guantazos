class_name Estilo
extends RefCounted
## Fuentes, colores y texturas de la interfaz (nítida, fuera del filtro).

const ROJO := Color(0.93, 0.2, 0.22)
const AMARILLO := Color(1.0, 0.82, 0.22)
const CIAN := Color(0.35, 0.85, 1.0)
const CREMA := Color(1.0, 0.96, 0.88)
const TINTA := Color(0.07, 0.05, 0.08)
const DORADO := Color(1.0, 0.78, 0.25)

static var _titulo: SystemFont
static var _texto: SystemFont
static var _texturas := {}


## Centra un control en su padre con un tamaño fijo (anclas al centro).
static func centrar(c: Control, tam: Vector2, desplazamiento: Vector2 = Vector2.ZERO) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = -tam.x * 0.5 + desplazamiento.x
	c.offset_right = tam.x * 0.5 + desplazamiento.x
	c.offset_top = -tam.y * 0.5 + desplazamiento.y
	c.offset_bottom = tam.y * 0.5 + desplazamiento.y


static func fuente_titulo() -> Font:
	if _titulo == null:
		_titulo = SystemFont.new()
		_titulo.font_names = PackedStringArray(["Impact", "Arial Black", "Bahnschrift", "Sans-Serif"])
		_titulo.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return _titulo


static func fuente_texto() -> Font:
	if _texto == null:
		_texto = SystemFont.new()
		_texto.font_names = PackedStringArray(["Segoe UI", "Arial", "Sans-Serif"])
		_texto.font_weight = 700
	return _texto


## Etiqueta con borde oscuro, legible sobre cualquier fondo.
static func etiqueta(texto: String, tam: int, col: Color = CREMA, titulo: bool = false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fuente_titulo() if titulo else fuente_texto())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", TINTA)
	l.add_theme_constant_override("outline_size", maxi(4, tam / 5))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_y", maxi(2, tam / 12))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Chapa pequeña oscura con un icono (IconoHud) y un número: monedas,
## comida. Devuelve la etiqueta del número.
static func chapa(padre: Control, icono: String, col: Color, tam: int = 20) -> Label:
	# Una placa inclinada pequeña, como el resto del HUD.
	var p := Placa.new(Color(0, 0, 0, 0), 8.0, Vector4(12, 1, 12, 2))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var ic := IconoHud.new(icono, tam - 2)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var l := etiqueta("0", tam, col, true)
	h.add_child(l)
	padre.add_child(p)
	return l


## El aro redondo del radar y del minimapa: tinta, crema y una muesca
## amarilla arriba (hacia donde miras). "fondo": la parte de debajo (sombra y
## tinta); si no, lo de encima (aro y muesca).
static func aro(ci: CanvasItem, c: Vector2, r: float, fondo: bool) -> void:
	if fondo:
		ci.draw_circle(c + Vector2(3, 5), r + 10, Color(0, 0, 0, 0.3))
		ci.draw_circle(c, r + 10, TINTA)
		return
	ci.draw_arc(c, r + 5, 0, TAU, 64, CREMA, 5.0, true)
	ci.draw_arc(c, r + 1, 0, TAU, 64, TINTA, 2.5, true)
	ci.draw_arc(c, r + 5, -PI * 0.5 - 0.5, -PI * 0.5 + 0.5, 24, AMARILLO, 5.0, true)
	var m := PackedVector2Array([c + Vector2(0, -r - 1), c + Vector2(-10, -r - 15), c + Vector2(10, -r - 15)])
	ci.draw_colored_polygon(m, TINTA)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r - 4), c + Vector2(-6, -r - 12), c + Vector2(6, -r - 12)]), AMARILLO)


## Una tecla dibujada (crema con letra de tinta): «Mayús», «E», «Clic».
static func tecla(texto: String, tam: int = 16) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = CREMA
	s.border_color = TINTA
	s.set_border_width_all(2)
	s.border_width_bottom = 4  # el canto de la tecla
	s.set_corner_radius_all(5)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 0
	s.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fuente_titulo())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", TINTA)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


static func caja(fondo: Color = Color(0.08, 0.06, 0.09, 0.92), borde: Color = CREMA, radio: int = 14, grosor: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.set_corner_radius_all(radio)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	return s


static func _boton_caja(fondo: Color, canto: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = TINTA
	s.set_border_width_all(3)
	s.border_width_bottom = 5
	s.set_corner_radius_all(4)
	s.skew = Vector2(0.22, 0)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 6
	s.content_margin_bottom = 8
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(2, 4)
	s.expand_margin_left = 2
	s.expand_margin_right = 2
	# Una línea de luz (crema) en el borde de abajo: el canto.
	s.border_blend = false
	if canto.a > 0.0:
		s.border_color = TINTA
	return s


static func tema() -> Theme:
	var t := Theme.new()
	t.default_font = fuente_texto()
	t.default_font_size = 22
	# Botones inclinados, como las placas del HUD: oscuros con borde de
	# tinta y canto crema abajo; al pasar por encima, rojos; elegido, amarillo.
	var b := _boton_caja(Color(0.12, 0.09, 0.13, 0.96), Color(1, 0.96, 0.88, 0.85))
	var bh := _boton_caja(Color(0.88, 0.2, 0.22, 1.0), CREMA)
	var bp := _boton_caja(Color(0.62, 0.1, 0.13, 1.0), AMARILLO)
	var bf := _boton_caja(Color(0, 0, 0, 0), AMARILLO)
	bf.border_color = AMARILLO
	bf.set_border_width_all(3)
	bf.shadow_size = 0
	for tipo in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", tipo, b)
		t.set_stylebox("hover", tipo, bh)
		t.set_stylebox("pressed", tipo, bp)
		t.set_stylebox("hover_pressed", tipo, bp)
		t.set_stylebox("focus", tipo, bf)
		t.set_color("font_pressed_color", tipo, AMARILLO)
		t.set_color("font_color", tipo, CREMA)
		t.set_color("font_hover_color", tipo, Color.WHITE)
		t.set_font("font", tipo, fuente_titulo())
		t.set_font_size("font_size", tipo, 26)
	t.set_stylebox("panel", "PanelContainer", caja())
	t.set_stylebox("normal", "LineEdit", caja(Color(0.05, 0.04, 0.06, 1), CREMA, 8, 2))
	t.set_font_size("font_size", "LineEdit", 28)
	t.set_color("font_color", "Label", CREMA)
	t.set_font_size("font_size", "Label", 22)
	return t


## Textura de un guante de boxeo (para la vida), dibujada con formas suaves:
## puño acolchado, pulgar con su pliegue, costura, brillo, puño de tela con
## franja y cordones, borde oscuro y sombra. Se pinta al doble de tamaño (se
## ve nítido en pantallas grandes): el HUD la estira a "tam".
## col: color del cuero. Los guantes de color llevan el puño blanco con una
## franja de su color; el oscuro (vacío) y el crema (estela) van lisos.
## parte: "todo"; "cuero" (de arriba hasta el puño de tela: lo que se llena
## con la vida) o "puno" (el puño de tela, que no cambia).
const CORTE_PUNO := 89.0  ## en unidades del dibujo (128)


static func textura_guante(col: Color, tam: int = 128, parte: String = "todo") -> ImageTexture:
	var clave := "guante2_%s_%d_%s" % [col.to_html(), tam, parte]
	if _texturas.has(clave):
		return _texturas[clave]
	if parte != "todo":
		var entera := textura_guante(col, tam).get_image()
		var corte := int(round(CORTE_PUNO * entera.get_height() / 128.0))
		var r := Rect2i(0, 0, entera.get_width(), corte) if parte == "cuero" else Rect2i(0, corte, entera.get_width(), entera.get_height() - corte)
		var tp := ImageTexture.create_from_image(entera.get_region(r))
		_texturas[clave] = tp
		return tp
	if _texturas.has(clave):
		return _texturas[clave]
	var n := tam * 2
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var s := float(n) / 128.0  # píxeles por unidad (el dibujo mide 128 unidades)
	var de_color := col.s > 0.3 and col.v > 0.3 and col.a > 0.5
	var blanco := Color(0.97, 0.95, 0.9)
	for y in n:
		for x in n:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / s
			var d := _sdf_guante(p)
			var px := d * s
			var c := Color(0, 0, 0, 0)
			# Sombra (abajo a la derecha), suave.
			var ds := _sdf_guante(p - Vector2(2.5, 3.5)) * s
			var a_sombra := clampf(0.5 - (ds - 2.0 * s) / (4.0 * s), 0.0, 1.0) * 0.38
			c = Color(0, 0, 0, a_sombra)
			# Borde oscuro.
			var a_borde := clampf(0.5 - (px - 3.2 * s), 0.0, 1.0)
			c = _encima(c, Color(TINTA, a_borde))
			# Relleno.
			var a_dentro := clampf(0.5 - px, 0.0, 1.0)
			if a_dentro > 0.0:
				c = _encima(c, Color(_color_guante(p, d, col, de_color, blanco), col.a * a_dentro))
			img.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(img)
	_texturas[clave] = t
	return t


static func _encima(abajo: Color, arriba: Color) -> Color:
	var a := arriba.a + abajo.a * (1.0 - arriba.a)
	if a <= 0.0001:
		return Color(0, 0, 0, 0)
	var rgb := (Color(arriba.r, arriba.g, arriba.b) * arriba.a + Color(abajo.r, abajo.g, abajo.b) * abajo.a * (1.0 - arriba.a)) / a
	return Color(rgb.r, rgb.g, rgb.b, a)


static func _sdf_elipse(p: Vector2, c: Vector2, r: Vector2) -> float:
	var q := (p - c) / r
	return (q.length() - 1.0) * minf(r.x, r.y)


static func _sdf_caja(p: Vector2, c: Vector2, medio: Vector2, radio: float) -> float:
	var q := (p - c).abs() - medio + Vector2(radio, radio)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radio


static func _union_suave(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


static func _sdf_cuerpo(p: Vector2) -> float:
	# Puño: una caja muy redondeada con la parte de arriba más ancha.
	var a := _sdf_elipse(p, Vector2(66, 47), Vector2(41, 39))
	var b := _sdf_caja(p, Vector2(66, 61), Vector2(36, 24), 20.0)
	return _union_suave(a, b, 6.0)


static func _sdf_pulgar(p: Vector2) -> float:
	return _sdf_elipse(p, Vector2(27, 64), Vector2(15, 21))


static func _sdf_puno(p: Vector2) -> float:
	return _sdf_caja(p, Vector2(64, 104), Vector2(28, 17), 7.0)


static func _sdf_guante(p: Vector2) -> float:
	return _union_suave(_union_suave(_sdf_cuerpo(p), _sdf_pulgar(p), 4.0), _sdf_puno(p), 3.0)


static func _color_guante(p: Vector2, d: float, col: Color, de_color: bool, blanco: Color) -> Color:
	var base := Color(col.r, col.g, col.b)
	var en_puno := p.y > 89.0 and _sdf_puno(p) < 0.0
	if en_puno:
		# Tela del puño: blanca con una franja del color del guante.
		var t := blanco if de_color else base
		if de_color and p.y > 100.0 and p.y < 108.0:
			t = base
		var sombra_puno := lerpf(0.72, 1.0, clampf((p.y - 89.0) / 7.0, 0.0, 1.0))
		t = t * sombra_puno * lerpf(0.8, 1.0, clampf(-_sdf_puno(p) / 5.0, 0.0, 1.0))
		# Costura de arriba del puño y la del cierre (velcro), a la derecha.
		if absf(p.y - 92.5) < 0.7 or (absf(p.x - 80.0) < 0.6 and p.y > 92.0):
			t = t * 0.7
		return t
	# Cuero: luz de arriba a la izquierda, bordes más oscuros, brillo.
	var borde := clampf(-d / 12.0, 0.0, 1.0)
	var c := base * lerpf(0.58, 1.0, sqrt(borde))
	c *= 1.0 + 0.16 * clampf((55.0 - p.y) / 50.0, -1.0, 1.0) + 0.08 * clampf((60.0 - p.x) / 50.0, -1.0, 1.0)
	# Pliegue entre pulgar y puño.
	var dp := _sdf_pulgar(p)
	if dp > -1.0 and dp < 1.6 and p.x > 26.0 and p.y > 52.0:
		c = c.lerp(base * 0.45, 0.75 * (1.0 - absf(dp - 0.3) / 1.3))
	# Costura del contorno: puntos claros por dentro del borde.
	var dc := _sdf_cuerpo(p)
	if absf(dc + 6.0) < 0.9 and p.y < 80.0 and fposmod(atan2(p.y - 50.0, p.x - 66.0) * 40.0 / TAU * 3.0, 2.0) < 1.0:
		c = c.lerp(Color(1, 1, 1), 0.28 if de_color else 0.06)
	# Punta del pulgar con su propio brillo.
	var bt := _sdf_elipse(p, Vector2(24, 58), Vector2(5, 8))
	c = c.lerp(Color(1, 1, 1), clampf(-bt / 4.0, 0.0, 1.0) * (0.3 if de_color else 0.1))
	# Brillo: una mancha alargada arriba a la izquierda y otra pequeña.
	var b1 := _sdf_elipse(p, Vector2(50, 26), Vector2(17, 8))
	var b2 := _sdf_elipse(p, Vector2(83, 22), Vector2(5, 3))
	var brillo := clampf(-b1 / 6.0, 0.0, 1.0) * 0.55 + clampf(-b2 / 2.5, 0.0, 1.0) * 0.4
	if not de_color:
		brillo *= 0.35
	c = c.lerp(Color(1, 1, 1), brillo)
	return c


## Un nombre centrado en un ancho dado, con la línea de base en `y`. Si no
## cabe (alemán, francés), en dos líneas antes que en letra diminuta.
static func nombre_ajustado(ci: CanvasItem, ft: Font, nombre: String, centro_x: float, y: float,
		ancho: float, fs: int, color: Color) -> void:
	var lineas := [nombre]
	if ft.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 0.8)).x > ancho and " " in nombre:
		var mitad := nombre.length() / 2
		var corte := nombre.rfind(" ", mitad)
		var otro := nombre.find(" ", mitad)
		if corte < 0 or (otro >= 0 and otro - mitad < mitad - corte):
			corte = otro
		lineas = [nombre.substr(0, corte), nombre.substr(corte + 1)]
		fs = int(fs * 0.85)
	for li in lineas:
		while fs > 9 and ft.get_string_size(li, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > ancho:
			fs -= 1
	for n in lineas.size():
		var tw := ft.get_string_size(lineas[n], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var yy := y - (lineas.size() - 1 - n) * fs * 0.95
		ci.draw_string(ft, Vector2(centro_x - tw * 0.5, yy), lineas[n], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
