class_name Barra
extends Control
## Barra con estela (la parte perdida se vacía con retraso), parpadeo
## y temblor al cambiar de golpe.

var valor := 1.0
var color := Estilo.AMARILLO
var color_vacia := Color(0.12, 0.09, 0.12, 0.9)
var icono := ""
var parpadeo := false
## Marcas finas sobre la barra (0..1): los cambios de fase de los maestros.
var marcas: Array[float] = []
## Si es mayor que 0, la barra va por tramos (la guardia del maestro).
var tramos := 0
## Inclinada (estilo del HUD): píxeles que se desplaza arriba. 0: redondeada.
var inclinacion := 0.0
## Rayitas cada tanto (0.1 = cada 10 %), para leerla de un vistazo.
var rayas_cada := 0.0
## Color del final de la barra (degradado); transparente: liso.
var color_fin := Color(0, 0, 0, 0)
var _estela := 1.0
var _temblor := 0.0
var _t := 0.0
var _anterior := 1.0


func _init(col: Color = Estilo.AMARILLO, tam: Vector2 = Vector2(240, 22)) -> void:
	color = col
	custom_minimum_size = tam
	size = tam
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func fijar(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if v < _anterior - 0.04:
		_temblor = 1.0
	_anterior = v
	valor = v


func _process(delta: float) -> void:
	var dt := Tiempo.real_delta
	_t += dt
	if _estela > valor:
		_estela = move_toward(_estela, valor, dt * 0.6)
	else:
		_estela = valor
	_temblor = maxf(_temblor - dt * 4.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var off := Vector2(randf_range(-3, 3), randf_range(-2, 2)) * _temblor
	var r := Rect2(off, size)
	var radio := size.y * 0.5
	var c := color
	if parpadeo:
		c = c.lerp(Estilo.ROJO, 0.5 + 0.5 * sin(_t * 18.0))
	if tramos > 0:
		_dibujar_tramos(off, c)
		return
	if inclinacion > 0.0:
		_dibujar_inclinada(r, c)
		return
	_caja(r.grow(3), Estilo.TINTA, radio + 3)
	_caja(r, color_vacia, radio)
	if _estela > valor:
		_caja(Rect2(r.position, Vector2(size.x * _estela, size.y)), Color(1, 0.95, 0.85, 0.85), radio)
	if valor > 0.0:
		var w := maxf(size.x * valor, size.y)
		_caja(Rect2(r.position, Vector2(w, size.y)), c, radio)
		_caja(Rect2(r.position + Vector2(radio * 0.6, 3), Vector2(maxf(w - radio * 1.2, 0), size.y * 0.28)), Color(1, 1, 1, 0.35), size.y * 0.14)
	for m in marcas:
		var x := r.position.x + size.x * m
		draw_rect(Rect2(x - 2, r.position.y - 3, 4, size.y + 6), Estilo.TINTA)
		draw_rect(Rect2(x - 0.5, r.position.y, 1, size.y), Color(1, 1, 1, 0.5))


func _para(r: Rect2, incl: float, col: Color) -> void:
	if r.size.x <= 0.5:
		return
	incl = minf(incl, r.size.x)
	draw_colored_polygon(Placa.paralelo(r, incl), col)


func _dibujar_inclinada(r: Rect2, c: Color) -> void:
	var incl := inclinacion
	_para(Rect2(r.position + Vector2(2, 4), r.size), incl, Color(0, 0, 0, 0.3))
	_para(r.grow(3), incl + 1.0, Estilo.TINTA)
	_para(r, incl, color_vacia)
	if _estela > valor:
		_para(Rect2(r.position, Vector2(r.size.x * _estela, r.size.y)), incl, Color(1, 0.95, 0.85, 0.85))
	if valor > 0.0:
		var w := r.size.x * valor
		if color_fin.a > 0.0:
			# Degradado en franjas verticales (de c a color_fin según el valor).
			var n := 24
			for k in n:
				var x0 := w * k / n
				var x1 := w * (k + 1) / n + 1.0
				var t := float(k) / float(n - 1)
				var pts := Placa.paralelo(Rect2(r.position, Vector2(w, r.size.y)), incl)
				var poly := Geometry2D.intersect_polygons(pts, PackedVector2Array([
					r.position + Vector2(x0, -1), r.position + Vector2(x1, -1),
					r.position + Vector2(x1, r.size.y + 1), r.position + Vector2(x0, r.size.y + 1)]))
				for pp in poly:
					draw_colored_polygon(pp, c.lerp(color_fin, t * valor))
		else:
			_para(Rect2(r.position, Vector2(w, r.size.y)), incl, c)
		# Brillo de arriba.
		var hb := maxf(r.size.y * 0.3, 2.0)
		_para(Rect2(r.position + Vector2(incl * 0.1 + 2, 2), Vector2(maxf(w - incl - 4, 0), hb)), incl * hb / r.size.y, Color(1, 1, 1, 0.32))
	if rayas_cada > 0.0:
		var x := rayas_cada
		while x < 0.999:
			var px := r.position.x + r.size.x * x
			draw_line(Vector2(px + incl, r.position.y + 1), Vector2(px, r.end.y - 1), Color(Estilo.TINTA, 0.55), 2.0)
			x += rayas_cada
	for m in marcas:
		var mx := r.position.x + r.size.x * m
		draw_line(Vector2(mx + incl, r.position.y - 4), Vector2(mx, r.end.y + 4), Estilo.TINTA, 4.0)
		draw_line(Vector2(mx + incl, r.position.y), Vector2(mx, r.end.y), Color(1, 1, 1, 0.6), 1.5)


func _dibujar_tramos(off: Vector2, c: Color) -> void:
	var hueco := 4.0
	var w := (size.x - hueco * (tramos - 1)) / tramos
	for k in tramos:
		var r := Rect2(off + Vector2(k * (w + hueco), 0), Vector2(w, size.y))
		var lleno := clampf(valor * tramos - k, 0.0, 1.0)
		if inclinacion > 0.0:
			_para(r.grow(2), inclinacion + 1.0, Estilo.TINTA)
			_para(r, inclinacion, color_vacia)
			if lleno > 0.0:
				_para(Rect2(r.position, Vector2(r.size.x * lleno, r.size.y)), inclinacion, c)
			continue
		_caja(r.grow(2), Estilo.TINTA, 3)
		_caja(r, color_vacia, 2)
		if lleno > 0.0:
			_caja(Rect2(r.position, Vector2(r.size.x * lleno, r.size.y)), c, 2)


func _caja(r: Rect2, c: Color, radio: float) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(radio))
	draw_style_box(s, r)
