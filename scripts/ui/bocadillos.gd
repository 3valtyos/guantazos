class_name Bocadillos
extends Control
## Bocadillos de diálogo pegados a un personaje del mundo 3D.

var camara: Camera3D
var marco: MarcoMundo
var _lista: Array = []  ## [{nodo, panel, t, alto}]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func decir(sobre: Node3D, texto: String, segundos: float = 3.0, alto: float = 2.25) -> void:
	for b in _lista:
		if b.nodo == sobre:
			b.panel.queue_free()
			_lista.erase(b)
			break
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.caja(Color(1, 0.98, 0.93), Estilo.TINTA, 16, 4))
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", Estilo.fuente_texto())
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Estilo.TINTA)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(minf(texto.length() * 11.0 + 20.0, 380.0), 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.scale = Vector2(0.3, 0.3)
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lista.append({"nodo": sobre, "panel": p, "t": segundos, "alto": alto})


func limpiar() -> void:
	for b in _lista:
		b.panel.queue_free()
	_lista.clear()


func _process(_d: float) -> void:
	var dt := Tiempo.real_delta
	for b in _lista.duplicate():
		b.t -= dt
		var p: PanelContainer = b.panel
		if b.t <= 0.0 or not is_instance_valid(b.nodo):
			p.queue_free()
			_lista.erase(b)
			continue
		if camara == null or marco == null:
			continue
		var pos: Vector3 = b.nodo.global_position + Vector3(0, b.alto, 0)
		if marco.detras(camara, pos):
			p.visible = false
			continue
		p.visible = true
		var sp := marco.a_pantalla(camara, pos)
		p.pivot_offset = Vector2(p.size.x * 0.5, p.size.y)
		p.position = sp - Vector2(p.size.x * 0.5, p.size.y + 14)
		p.position = p.position.clamp(Vector2(10, 10), size - p.size - Vector2(10, 10))
		if b.t < 0.25:
			p.modulate.a = b.t / 0.25
	queue_redraw()


func _draw() -> void:
	# Colita del bocadillo
	for b in _lista:
		var p: PanelContainer = b.panel
		if not p.visible:
			continue
		var base := p.position + Vector2(p.size.x * 0.5, p.size.y - 4)
		var pts := PackedVector2Array([base + Vector2(-12, 0), base + Vector2(12, 0), base + Vector2(0, 18)])
		draw_colored_polygon(PackedVector2Array([pts[0] + Vector2(-4, 0), pts[1] + Vector2(4, 0), pts[2] + Vector2(0, 6)]), Color(Estilo.TINTA, p.modulate.a))
		draw_colored_polygon(pts, Color(1, 0.98, 0.93, p.modulate.a))
