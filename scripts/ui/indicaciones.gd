class_name Indicaciones
extends Control
## Ayuda para esquivar: solo con Mayús pulsado (cámara lenta). La pantalla
## se ilumina por el lado del golpe y muestra la tecla. Si atacan varios,
## salen varias indicaciones seguidas, en orden.

var pelea: Node = null
var _t := 0.0
var _anim := {}  ## ataque -> aparición 0..1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	_t += Tiempo.real_delta
	queue_redraw()


func _draw() -> void:
	if not Tiempo.lento or pelea == null or not is_instance_valid(pelea):
		_anim.clear()
		return
	var lista: Array = pelea.ataques_pendientes()
	var s := size
	var orden := 0
	for a in lista:
		var ap: float = minf(_anim.get(a, 0.0) + Tiempo.real_delta * 5.0, 1.0)
		_anim[a] = ap
		var tecla: String = a.tecla
		var principal := orden == 0
		var alfa := (1.0 if principal else 0.5) * ap
		var col := Color(1.0, 0.85, 0.3, alfa) if not Ajustes.colores_alternativos else Color(0.4, 0.8, 1.0, alfa)
		var centro := _pos_tecla(tecla, s, orden)
		if a.amago:
			# Amago ([DOC]): el lado se ilumina de otro color, parpadea y hace
			# glitch. No hay tecla que pulsar.
			var parpadeo := 0.35 + 0.65 * absf(sin(_t * PI * Numeros.f("amagos", "parpadeo")))
			col = Color(0.75, 0.35, 1.0, alfa * parpadeo) if not Ajustes.colores_alternativos else Color(1.0, 1.0, 1.0, alfa * parpadeo)
			_brillo_borde(tecla, s, col, principal)
			var glitch := Vector2(randf_range(-9, 9), randf_range(-4, 4)) if randf() < 0.5 else Vector2.ZERO
			_amago(centro + glitch, (64.0 if principal else 42.0) * (0.6 + 0.4 * ap), col)
			orden += 1
			continue
		_brillo_borde(tecla, s, col, principal)
		var tam := (64.0 if principal else 42.0) * (0.6 + 0.4 * ap) * (1.0 + (0.06 * sin(_t * 12.0) if principal else 0.0))
		draw_circle(centro, tam + 6, Color(Estilo.TINTA, alfa))
		draw_circle(centro, tam, Color(1, 0.97, 0.9, alfa))
		if Entrada.tactil:
			# En el móvil: flecha hacia donde hay que deslizar el pulgar
			ControlesTactiles.dibujar_flecha(self, centro, tecla, tam, Color(Estilo.TINTA, alfa))
		else:
			var f := Estilo.fuente_titulo()
			var fs := int(tam * 1.1)
			var w := f.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, centro + Vector2(-w * 0.5, fs * 0.36), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Estilo.TINTA, alfa))
		if not principal:
			draw_string(Estilo.fuente_texto(), centro + Vector2(tam * 0.7, -tam * 0.7), str(orden + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, alfa))
		orden += 1


## Marca del amago: el círculo partido y un signo de prohibido, sin tecla.
func _amago(centro: Vector2, tam: float, col: Color) -> void:
	for k in 3:
		var corte := Vector2(randf_range(-6, 6), 0) if k == 1 else Vector2.ZERO
		draw_arc(centro + corte, tam - k * 6.0, 0, TAU, 32, col, 5.0)
	var d := Vector2(tam, -tam).normalized() * tam * 0.62
	draw_line(centro - d, centro + d, col, 8.0)
	var f := Estilo.fuente_titulo()
	var txt := "?"
	var fs := int(tam * 0.9)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, centro + Vector2(-w * 0.5, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _pos_tecla(tecla: String, s: Vector2, orden: int) -> Vector2:
	var desplaz := orden * 110.0
	match tecla:
		"A":
			return Vector2(110, s.y * 0.5 + desplaz)
		"D":
			return Vector2(s.x - 110, s.y * 0.5 + desplaz)
		"W":
			return Vector2(s.x * 0.5 + desplaz, 110)
		_:
			return Vector2(s.x * 0.5 + desplaz, s.y - 130)


func _brillo_borde(tecla: String, s: Vector2, col: Color, principal: bool) -> void:
	var ancho := 170.0 if principal else 90.0
	var transparente := Color(col, 0.0)
	var c2 := Color(col, col.a * 0.55)
	var pts: PackedVector2Array
	var cols: PackedColorArray
	match tecla:
		"A":
			pts = [Vector2(0, 0), Vector2(ancho, 0), Vector2(ancho, s.y), Vector2(0, s.y)]
			cols = [c2, transparente, transparente, c2]
		"D":
			pts = [Vector2(s.x - ancho, 0), Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(s.x - ancho, s.y)]
			cols = [transparente, c2, c2, transparente]
		"W":
			pts = [Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, ancho), Vector2(0, ancho)]
			cols = [c2, c2, transparente, transparente]
		_:
			pts = [Vector2(0, s.y - ancho), Vector2(s.x, s.y - ancho), Vector2(s.x, s.y), Vector2(0, s.y)]
			cols = [transparente, transparente, c2, c2]
	draw_polygon(pts, cols)
