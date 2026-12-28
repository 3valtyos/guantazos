class_name IconoCasco
extends Control
## Aviso de la regla de Obras: un casco amarillo que tiembla sobre la mira
## mientras el jugador está dentro de una sombra roja ([DOC] decisión
## provisional: amarillo, para no confundirlo con el rojo de los golpes).

var activo := false
var _a := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(90, 70)
	pivot_offset = size * 0.5
	modulate.a = 0.0


func _process(_delta: float) -> void:
	var dt := Tiempo.real_delta
	_a = move_toward(_a, 1.0 if activo else 0.0, dt * 8.0)
	modulate.a = _a
	if _a > 0.0:
		var t := Tiempo.reloj_real
		rotation = sin(t * 38.0) * 0.12
		position = get_parent_area_size() * 0.5 + Vector2(-45, -150) + Vector2(sin(t * 51.0) * 3.0, cos(t * 43.0) * 2.0)
		scale = Vector2.ONE * (1.0 + 0.08 * sin(t * 12.0))
		queue_redraw()


func _draw() -> void:
	var amarillo := Color(1.0, 0.82, 0.12)
	var tinta := Color(0.12, 0.08, 0.04)
	var c := Vector2(45, 46)
	# Cúpula y ala del casco, con borde grueso.
	var cupula := PackedVector2Array()
	for k in 17:
		var ang := PI + PI * float(k) / 16.0
		cupula.append(c + Vector2(cos(ang) * 30.0, sin(ang) * 30.0))
	var ala := PackedVector2Array([c + Vector2(-42, 0), c + Vector2(42, 0), c + Vector2(40, 9), c + Vector2(-40, 9)])
	draw_colored_polygon(ala, tinta)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-38, 1), c + Vector2(38, 1), c + Vector2(36, 6), c + Vector2(-36, 6)]), amarillo.darkened(0.15))
	draw_colored_polygon(cupula, tinta)
	var interior := PackedVector2Array()
	for k in 17:
		var ang := PI + PI * float(k) / 16.0
		interior.append(c + Vector2(cos(ang) * 26.0, sin(ang) * 26.0 - 1.0))
	draw_colored_polygon(interior, amarillo)
	draw_rect(Rect2(c + Vector2(-4, -26), Vector2(8, 24)), amarillo.lightened(0.35))
	draw_string(ThemeDB.fallback_font, c + Vector2(-5, -31), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.3, 0.2))
