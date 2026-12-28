class_name TrazoUI
extends Control
## Dibuja el trazo del ratón en cámara lenta (fuera del filtro, nítido)
## y muestra las técnicas equipadas con su forma.

var jugador: Jugador
var _estela: Array = []   ## trazo ya cerrado que se desvanece: {puntos, t, ok}
var _nombre := ""
var _t_nombre := 0.0
const DURA_BRILLO := 0.75  ## lo que brilla un trazo reconocido


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func tecnica_lanzada(id: String) -> void:
	_nombre = tr(Tecnicas.clave_nombre(id))
	_t_nombre = 1.2
	if jugador and jugador.trazo.ultimo.size() > 1:
		_estela.append({"puntos": jugador.trazo.ultimo.duplicate(), "t": DURA_BRILLO, "ok": true, "semilla": randi()})


func _process(_d: float) -> void:
	var dt := Tiempo.real_delta
	_t_nombre = maxf(_t_nombre - dt, 0.0)
	for e in _estela:
		e.t -= dt
	_estela = _estela.filter(func(e: Dictionary) -> bool: return e.t > 0.0)
	queue_redraw()


func _centro() -> Vector2:
	return size * Vector2(0.5, 0.55)


func _dibujar_trazo(p: PackedVector2Array, alfa: float, color: Color) -> void:
	if p.size() < 2:
		return
	var c := _centro()
	var pts := PackedVector2Array()
	var escala := 1.6
	for q in p:
		pts.append(c + (q - p[0]) * escala)
	draw_polyline(pts, Color(0, 0, 0, 0.45 * alfa), 16.0, true)
	draw_polyline(pts, Color(color, 0.35 * alfa), 12.0, true)
	draw_polyline(pts, Color(1, 1, 1, alfa), 5.0, true)
	draw_circle(pts[pts.size() - 1], 9.0, Color(1, 1, 1, alfa))


## Trazo reconocido: se ilumina en dorado, crece un poco, suelta chispas a
## lo largo y un anillo en la punta.
func _dibujar_brillo(e: Dictionary) -> void:
	var p: PackedVector2Array = e.puntos
	if p.size() < 2:
		return
	var k: float = e.t / DURA_BRILLO  # 1 -> 0
	# Mismo sitio que el trazo dibujado, agrandado desde su centro.
	var crece := 1.0 + (1.0 - k) * 0.18
	var c := _centro()
	var medio := Vector2.ZERO
	for q in p:
		medio += q
	medio = c + (medio / p.size() - p[0]) * 1.6
	var pts := PackedVector2Array()
	for q in p:
		var pos := c + (q - p[0]) * 1.6
		pts.append(medio + (pos - medio) * crece)
	var oro := Color(1.0, 0.8, 0.25)
	var a := clampf(k * 1.4, 0.0, 1.0)
	draw_polyline(pts, Color(oro, 0.18 * a), 46.0, true)
	draw_polyline(pts, Color(oro, 0.35 * a), 28.0, true)
	draw_polyline(pts, Color(1, 0.92, 0.6, 0.9 * a), 14.0, true)
	draw_polyline(pts, Color(1, 1, 1, a), 6.0, true)
	var fin := pts[pts.size() - 1]
	draw_arc(fin, 14.0 + (1.0 - k) * 60.0, 0, TAU, 32, Color(oro, a * 0.8), 5.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = e.semilla
	for n in 14:
		var q := pts[rng.randi() % pts.size()]
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var s := q + dir * (1.0 - k) * rng.randf_range(30.0, 90.0)
		var r := rng.randf_range(3.0, 7.0) * a
		draw_line(s - Vector2(r, 0), s + Vector2(r, 0), Color(1, 0.95, 0.7, a), 2.0)
		draw_line(s - Vector2(0, r), s + Vector2(0, r), Color(1, 0.95, 0.7, a), 2.0)


func _draw() -> void:
	if jugador == null or not is_instance_valid(jugador):
		return
	var dorado := Color(1.0, 0.8, 0.25)
	for e in _estela:
		if e.ok:
			_dibujar_brillo(e)
		else:
			_dibujar_trazo(e.puntos, e.t / 0.5, Color(0.6, 0.6, 0.6))
	if jugador.en_pelea():
		_dibujar_huecos()
	if Tiempo.lento and jugador.en_pelea():
		_dibujar_trazo(jugador.trazo.puntos, 1.0, Color(0.5, 0.85, 1.0))
	if _t_nombre > 0.0:
		var f := Estilo.fuente_titulo()
		var a := clampf(_t_nombre / 0.3, 0.0, 1.0)
		var tam := 54 + int((1.2 - _t_nombre) * 10.0)
		var w := f.get_string_size(_nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var pos := Vector2(size.x * 0.5 - w * 0.5, size.y * 0.3)
		draw_string_outline(f, pos, _nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 12, Color(0.1, 0.05, 0.0, a))
		draw_string(f, pos, _nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(dorado, a))


## Las técnicas equipadas, abajo a la derecha, como cartas: el dibujo del
## trazo, el nombre y el coste. Apagadas si no llega la energía. Se ven
## siempre en pelea; en cámara lenta, más grandes.
func _dibujar_huecos() -> void:
	var lista: Array = []
	for id in Partida.d.tecnicas_equipadas:
		if str(id) != "":
			lista.append(str(id))
	if lista.is_empty():
		return
	var lento := Tiempo.lento
	var esc := 1.0 if lento else 0.82
	if Entrada.tactil:
		esc *= 0.72  # con el móvil van abajo en el centro, entre los pulgares
	var w := 104.0 * esc
	var h := 128.0 * esc
	var hueco := 12.0
	var fin := Vector2(size.x - 28, size.y - 28)
	if Entrada.tactil:
		fin = Vector2(size.x * 0.5 + (lista.size() * w + (lista.size() - 1) * hueco) * 0.5, size.y - 14)
	var ft := Estilo.fuente_titulo()
	for k in lista.size():
		var id: String = lista[lista.size() - 1 - k]
		var pos := fin - Vector2((k + 1) * w + k * hueco, h)
		var coste := Tecnicas.numero(id, "coste_energia")
		var puede := jugador.r.puede_pegar(coste)
		# Carta oscura inclinada, como las placas del HUD: el trazo en crema,
		# una franja azul arriba (concentración) y el coste en amarillo.
		var fondo := Color(0.11, 0.08, 0.12) if puede else Color(0.2, 0.18, 0.2)
		var tinta := Estilo.CREMA if puede else Color(0.5, 0.47, 0.45)
		var alfa := 1.0 if lento else 0.92
		var r := Rect2(pos, Vector2(w, h))
		var incl := 10.0 * esc
		draw_colored_polygon(Placa.paralelo(Rect2(r.position + Vector2(3, 5), r.size), incl), Color(0, 0, 0, 0.3 * alfa))
		draw_colored_polygon(Placa.paralelo(r.grow(3), incl + 1.0), Color(Estilo.TINTA, alfa))
		draw_colored_polygon(Placa.paralelo(r, incl), Color(fondo, alfa))
		var franja := Rect2(r.position, Vector2(w, 7 * esc))
		draw_colored_polygon(Placa.paralelo(franja, incl * franja.size.y / h), Color(Estilo.CIAN if puede else Color(0.4, 0.4, 0.45), alfa))
		IconoHud.dibujar_forma(self, Tecnicas.forma(id), pos + Vector2(w * 0.5, h * 0.35), h * 0.4, Color(tinta, alfa), 5.0 * esc)
		var nombre := tr(Tecnicas.clave_nombre(id)).replace("¡", "").replace("!", "").strip_edges()
		Estilo.nombre_ajustado(self, ft, nombre, pos.x + w * 0.5, pos.y + h * 0.72, w - 10, int(17 * esc), Color(tinta, alfa))
		var chapa := Rect2(pos + Vector2(w * 0.22, h * 0.78), Vector2(w * 0.56, h * 0.16))
		_caja_redonda(chapa, Color(Estilo.AMARILLO if puede else Color(0.35, 0.33, 0.33), alfa), 5)
		var txt := str(int(coste))
		var cs := int(16 * esc)
		var cw := ft.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, cs).x
		draw_string(ft, chapa.position + Vector2((chapa.size.x - cw) * 0.5, chapa.size.y * 0.5 + cs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, cs, Color(Estilo.TINTA, alfa))


func _caja_redonda(r: Rect2, c: Color, radio: float) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(radio))
	draw_style_box(s, r)
