class_name Placa
extends MarginContainer
## Placa inclinada de la interfaz (el estilo común del HUD): un paralelogramo
## oscuro con borde de tinta, un filo de luz arriba y una franja de color a
## la izquierda. Lo de dentro se coloca solo, con margen.

var fondo := Color(0.09, 0.07, 0.1, 0.9)
var acento := Estilo.AMARILLO  ## franja de la izquierda (transparente: sin franja)
var inclinacion := 12.0  ## píxeles que se desplaza arriba respecto a abajo
var grosor := 3.0


func _init(col_acento: Color = Estilo.AMARILLO, incl: float = 12.0, margen := Vector4(22, 6, 18, 7)) -> void:
	acento = col_acento
	inclinacion = incl
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("margin_left", int(margen.x))
	add_theme_constant_override("margin_top", int(margen.y))
	add_theme_constant_override("margin_right", int(margen.z))
	add_theme_constant_override("margin_bottom", int(margen.w))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		queue_redraw()


static func paralelo(r: Rect2, incl: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(incl, 0), Vector2(r.end.x, r.position.y),
		r.end - Vector2(incl, 0), Vector2(r.position.x, r.end.y)])


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	# Sombra, borde y fondo.
	draw_colored_polygon(paralelo(Rect2(r.position + Vector2(3, 5), r.size), inclinacion), Color(0, 0, 0, 0.3))
	draw_colored_polygon(paralelo(r.grow(grosor), inclinacion), Estilo.TINTA)
	draw_colored_polygon(paralelo(r, inclinacion), fondo)
	# Filo de luz arriba.
	draw_line(Vector2(inclinacion + 4, 1.5), Vector2(size.x - 4, 1.5), Color(1, 1, 1, 0.14), 2.0)
	# Franja de color.
	if acento.a > 0.0:
		var ancho := 7.0
		draw_colored_polygon(PackedVector2Array([Vector2(inclinacion, 0), Vector2(inclinacion + ancho, 0),
			Vector2(ancho, size.y), Vector2(0, size.y)]), acento)
