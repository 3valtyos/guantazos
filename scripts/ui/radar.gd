class_name Radar
extends Control
## Radar de pelea: puntos de los enemigos alrededor del jugador.
## Cuanto más rojo, menos vida; a punto de caer, parpadea.

var jugador: Node3D
var enemigos: Array = []  ## nodos con vida y vida_max
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(190, 190)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	_t += Tiempo.real_delta
	if visible:
		queue_redraw()


func _color(fraccion: float) -> Color:
	if Ajustes.colores_alternativos:
		return Color(0.3, 0.6, 1.0).lerp(Color(1.0, 0.85, 0.1), 1.0 - fraccion)
	return Color(1.0, 1.0, 0.95).lerp(Color(1.0, 0.1, 0.08), 1.0 - fraccion)


func _draw() -> void:
	var c := size * 0.5
	var r := size.x * 0.5
	# Aro crema con contorno de tinta, como el resto de la interfaz, y una
	# muesca arriba (hacia donde miras).
	Estilo.aro(self, c, r, true)
	draw_circle(c, r - 1, Color(0.1, 0.08, 0.12, 0.88))
	Estilo.aro(self, c, r, false)
	draw_arc(c, r * 0.5, 0, TAU, 32, Color(1, 1, 1, 0.12), 2.0)
	draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(1, 1, 1, 0.08), 2.0)
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(1, 1, 1, 0.08), 2.0)
	# Cono de visión
	var cono := PackedVector2Array([c, c + Vector2(-r * 0.62, -r * 0.8), c + Vector2(r * 0.62, -r * 0.8)])
	draw_colored_polygon(cono, Color(1, 1, 1, 0.07))
	draw_circle(c, 6, Estilo.CIAN)
	if jugador == null or not is_instance_valid(jugador):
		return
	var radio_m := Numeros.f("radar", "radio_metros")
	var inv := jugador.global_basis.inverse()
	for e in enemigos:
		if not is_instance_valid(e) or not e.visible or e.get("caido_del_todo"):
			continue
		var local: Vector3 = inv * (e.global_position - jugador.global_position)
		var p := Vector2(local.x, local.z) / radio_m * r
		if p.length() > r - 8:
			p = p.normalized() * (r - 8)
		var f: float = clampf(e.vida / e.vida_max, 0.0, 1.0)
		var col := _color(f)
		if f <= Numeros.f("radar", "vida_para_parpadear") and fmod(_t, 0.3) < 0.15:
			col.a = 0.25
		var tam := 9.0 if not e.get("es_jefe") else 13.0
		draw_circle(c + p, tam + 2.5, Estilo.TINTA)
		draw_circle(c + p, tam, col)
