class_name IconoHud
extends Control
## Iconos pequeños de la interfaz, dibujados (sin imágenes): rayo (energía),
## ojo (concentración), moneda, comida y los rombos de fase de un maestro.
## También dibuja el trazo de una técnica (flecha, U, ∩, 8) en cartas y huecos.

var tipo := "rayo"
var valor := 0  ## rombos: cuántos llenos (de «total»)
var total := 3  ## rombos que se dibujan (3 fases de un maestro; 4 piezas de la armadura)


func _init(t: String = "rayo", tam: float = 22.0) -> void:
	tipo = t
	custom_minimum_size = Vector2(tam * (3.2 if t == "rombos" else 1.0), tam)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func fijar(v: int, de: int = -1) -> void:
	if de > 0 and de != total:
		total = de
		custom_minimum_size.x = size.y * (0.2 + 1.05 * total)
		queue_redraw()
	if v != valor:
		valor = v
		queue_redraw()


func _draw() -> void:
	var s := size.y
	var c := Vector2(s * 0.5, s * 0.5)
	var T := Estilo.TINTA
	match tipo:
		"rayo":
			var p := PackedVector2Array([Vector2(0.62, 0.02), Vector2(0.18, 0.56), Vector2(0.46, 0.56), Vector2(0.34, 0.98), Vector2(0.84, 0.4), Vector2(0.54, 0.4)])
			for k in p.size():
				p[k] *= s
			_poligono_con_borde(p, Estilo.AMARILLO)
		"ojo":
			var pts := PackedVector2Array()
			for k in 24:
				var a := TAU * k / 24.0
				pts.append(c + Vector2(cos(a) * s * 0.48, sin(a) * s * 0.28))
			_poligono_con_borde(pts, Estilo.CREMA)
			draw_circle(c, s * 0.2, Estilo.CIAN)
			draw_circle(c, s * 0.09, T)
		"moneda":
			draw_circle(c, s * 0.5, T)
			draw_circle(c, s * 0.42, Estilo.DORADO)
			draw_arc(c, s * 0.27, 0, TAU, 20, Estilo.DORADO.darkened(0.3), 2.0)
		"comida":
			# Un bocadillo: pan, lechuga y pan.
			draw_rect(Rect2(s * 0.04, s * 0.22, s * 0.92, s * 0.6), T)
			draw_rect(Rect2(s * 0.1, s * 0.28, s * 0.8, s * 0.18), Color(0.92, 0.7, 0.38))
			draw_rect(Rect2(s * 0.1, s * 0.46, s * 0.8, s * 0.1), Color(0.45, 0.8, 0.35))
			draw_rect(Rect2(s * 0.1, s * 0.56, s * 0.8, s * 0.2), Color(0.92, 0.7, 0.38))
		"rombos":
			for k in total:
				var m := Vector2(s * 0.5 + k * s * 1.05, s * 0.5)
				var r := s * 0.46
				var q := PackedVector2Array([m + Vector2(0, -r), m + Vector2(r, 0), m + Vector2(0, r), m + Vector2(-r, 0)])
				draw_colored_polygon(q, T)
				var r2 := r - 3.0
				var q2 := PackedVector2Array([m + Vector2(0, -r2), m + Vector2(r2, 0), m + Vector2(0, r2), m + Vector2(-r2, 0)])
				draw_colored_polygon(q2, Estilo.DORADO if k < valor else Color(0.18, 0.14, 0.18))
				if k < valor:
					# Brillo arriba a la izquierda.
					draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r2 + 2), m + Vector2(-r2 * 0.45, -r2 * 0.4), m + Vector2(0, -r2 * 0.2)]), Color(1, 1, 1, 0.5))


func _poligono_con_borde(p: PackedVector2Array, col: Color) -> void:
	var cerrado := p.duplicate()
	cerrado.append(p[0])
	draw_polyline(cerrado, Estilo.TINTA, 4.0, true)
	draw_colored_polygon(p, col)


## El trazo de una técnica, centrado en «c» y de tamaño «t».
static func dibujar_forma(ci: CanvasItem, forma: String, c: Vector2, t: float, col: Color, grosor: float = 4.0) -> void:
	var pts := PackedVector2Array()
	var flechas := {"arriba": Vector2.UP, "abajo": Vector2.DOWN, "izquierda": Vector2.LEFT, "derecha": Vector2.RIGHT, "lado": Vector2.RIGHT}
	match forma:
		"u", "u_invertida":
			var sg := 1.0 if forma == "u" else -1.0
			for k in 17:
				var a := PI * k / 16.0
				pts.append(c + Vector2(-cos(a) * t * 0.42, sg * (sin(a) * t * 0.42 - t * 0.12)))
			pts.insert(0, pts[0] + Vector2(0, -sg * t * 0.3))
			pts.append(pts[pts.size() - 1] + Vector2(0, -sg * t * 0.3))
			ci.draw_polyline(pts, col, grosor, true)
			_punta(ci, pts[pts.size() - 1], Vector2(0, -sg), t, col)
		"zigzag":
			# Zigzag de izquierda a derecha: cuatro tramos, con la flecha al final.
			for k in 5:
				pts.append(c + Vector2(-t * 0.42 + k * t * 0.21, (-t * 0.22 if k % 2 == 0 else t * 0.22)))
			ci.draw_polyline(pts, col, grosor, true)
			_punta(ci, pts[4], (pts[4] - pts[3]).normalized(), t, col)
		"estrella":
			# Estrella de cinco puntas y su círculo, de un trazo: empieza arriba.
			var rr := t * 0.44
			for k in 6:
				var a := -PI / 2.0 + TAU * ((2 * k) % 5) / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			for k in range(1, 33):
				var a := -PI / 2.0 + TAU * k / 32.0
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			ci.draw_polyline(pts, col, grosor * 0.8, true)
			ci.draw_circle(pts[0], grosor * 0.9, col)
		"ocho":
			for k in 49:
				var a := TAU * k / 48.0
				pts.append(c + Vector2(sin(2.0 * a) * t * 0.22, -cos(a) * t * 0.46))
			ci.draw_polyline(pts, col, grosor, true)
			ci.draw_circle(pts[0], grosor * 0.9, col)
		_:
			var dir: Vector2 = flechas.get(forma, Vector2.UP)
			ci.draw_line(c - dir * t * 0.38, c + dir * t * 0.2, col, grosor, true)
			_punta(ci, c + dir * t * 0.42, dir, t, col)
			if forma == "lado":
				ci.draw_line(c, c - dir * t * 0.2, col, grosor, true)
				_punta(ci, c - dir * t * 0.42, -dir, t, col)


static func _punta(ci: CanvasItem, p: Vector2, dir: Vector2, t: float, col: Color) -> void:
	var o := dir.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([p, p - dir * t * 0.24 + o * t * 0.17, p - dir * t * 0.24 - o * t * 0.17]), col)
