class_name AvisoRegla
extends Control
## Barrio final ([DOC] «Aviso de la regla»): antes de cada pelea, un cartel
## con el icono de la regla que vuelve y el nombre del barrio del que viene.
## Los iconos se dibujan aquí (cajas y líneas, sin imágenes). Números en
## [rotativa] de config/numeros.cfg.

const ANCHO := 560.0
const ALTO := 92.0

var _regla := ""
var _t := 0.0
var _dura := 0.0
var _titulo: Label
var _texto: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(ANCHO, ALTO)
	_titulo = Estilo.etiqueta("", 22, Estilo.AMARILLO, true)
	_titulo.position = Vector2(100, 10)
	add_child(_titulo)
	_texto = Estilo.etiqueta("", 18, Estilo.CREMA)
	_texto.position = Vector2(100, 42)
	_texto.custom_minimum_size = Vector2(ANCHO - 116, 0)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_texto)
	visible = false


## regla: nombre de la regla (caen_objetos, arena_en_los_ojos...); barrio:
## id del barrio del que viene.
func mostrar(regla: String, barrio: String) -> void:
	_regla = regla
	_titulo.text = tr("REGLA_VUELVE") % tr("BARRIO_" + barrio.to_upper())
	_texto.text = tr("REGLA_TOCA_" + regla.to_upper())
	_t = 0.0
	_dura = Numeros.f("rotativa", "segundos_aviso")
	visible = true
	scale = Vector2(0.6, 0.6)
	pivot_offset = size * 0.5
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sonido.efecto("ding", -6.0, 0.8, 0.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	position = Vector2(roundf(get_tree().root.get_visible_rect().size.x * 0.5 - ANCHO * 0.5), Numeros.f("rotativa", "altura_aviso"))
	modulate.a = clampf((_dura - _t) / 0.4, 0.0, 1.0)
	if _t >= _dura:
		visible = false
	queue_redraw()


func _draw() -> void:
	var sb := Estilo.caja(Color(0.08, 0.06, 0.09, 0.93), Estilo.AMARILLO, 16, 3)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	# Círculo del icono
	var c := Vector2(50, ALTO * 0.5)
	draw_circle(c, 34.0, Color(0.98, 0.85, 0.3))
	draw_circle(c, 30.0, Color(0.16, 0.12, 0.18))
	dibujar_icono(self, _regla, c, 22.0, _t)


## El icono de cada regla, centrado en c y de radio r más o menos.
static func dibujar_icono(ci: CanvasItem, regla: String, c: Vector2, r: float, t: float) -> void:
	var blanco := Color(0.98, 0.96, 0.9)
	match regla:
		"caen_objetos":
			# Un ladrillo que cae y su sombra en el suelo
			var y := fmod(t * 1.6, 1.0)
			ci.draw_set_transform(Vector2.ZERO)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.5, -r + y * r * 0.9 - r * 0.2), Vector2(r, r * 0.5)), Color(0.85, 0.4, 0.25))
			_elipse(ci, c + Vector2(0, r * 0.75), Vector2(r * (0.4 + y * 0.4), r * 0.18), Color(0, 0, 0, 0.5 + y * 0.3))
		"arena_en_los_ojos":
			# Un ojo con granitos de arena
			_elipse(ci, c, Vector2(r * 0.9, r * 0.5), blanco)
			ci.draw_circle(c, r * 0.3, Color(0.2, 0.4, 0.7))
			for k in 7:
				var a := k * 0.9 + t * 2.0
				ci.draw_circle(c + Vector2(cos(a), sin(a) * 0.7) * r * (0.6 + fmod(t + k * 0.3, 1.0) * 0.5), 2.2, Color(0.95, 0.8, 0.45))
		"amagos":
			# Una flecha morada que parpadea y se frena
			var on := int(t * Numeros.f("amagos", "parpadeo")) % 2 == 0
			var col := Color(0.7, 0.35, 0.95) if on else Color(0.45, 0.25, 0.6)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.3), c + Vector2(r * 0.2, -r * 0.3),
				c + Vector2(r * 0.2, -r * 0.7), c + Vector2(r, 0), c + Vector2(r * 0.2, r * 0.7),
				c + Vector2(r * 0.2, r * 0.3), c + Vector2(-r, r * 0.3)]), col)
			ci.draw_line(c + Vector2(r * 0.55, -r * 0.9), c + Vector2(r * 0.55, r * 0.9), blanco, 3.0)
		"dentaduras":
			# Una dentadura que castañetea
			var ab := absf(sin(t * 8.0)) * r * 0.25
			ci.draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.55 - ab), Vector2(r * 1.6, r * 0.5)), Color(0.9, 0.45, 0.5))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.8, r * 0.05 + ab), Vector2(r * 1.6, r * 0.5)), Color(0.9, 0.45, 0.5))
			for k in 5:
				var x := -r * 0.7 + k * r * 0.32
				ci.draw_rect(Rect2(c + Vector2(x, -r * 0.15 - ab), Vector2(r * 0.26, r * 0.22)), blanco)
				ci.draw_rect(Rect2(c + Vector2(x, r * 0.03 + ab), Vector2(r * 0.26, r * 0.22)), blanco)
		"billetes":
			# Un billete que se agita
			var g := sin(t * 5.0) * 0.15
			ci.draw_set_transform(c, g)
			ci.draw_rect(Rect2(Vector2(-r, -r * 0.5), Vector2(r * 2.0, r)), Color(0.35, 0.7, 0.4))
			ci.draw_rect(Rect2(Vector2(-r, -r * 0.5), Vector2(r * 2.0, r)), Color(0.15, 0.35, 0.2), false, 2.0)
			ci.draw_circle(Vector2.ZERO, r * 0.3, Color(0.2, 0.45, 0.25))
			ci.draw_set_transform(Vector2.ZERO)
		"transparentes":
			# Un fantasma que flota y se transparenta
			var a := 0.45 + 0.45 * absf(sin(t * 2.0))
			var o := c + Vector2(0, sin(t * 3.0) * 3.0)
			var col := Color(0.85, 0.95, 1.0, a)
			ci.draw_circle(o + Vector2(0, -r * 0.2), r * 0.6, col)
			ci.draw_rect(Rect2(o + Vector2(-r * 0.6, -r * 0.2), Vector2(r * 1.2, r * 0.8)), col)
			ci.draw_circle(o + Vector2(-r * 0.22, -r * 0.3), 3.0, Color(0.1, 0.1, 0.15, a))
			ci.draw_circle(o + Vector2(r * 0.22, -r * 0.3), 3.0, Color(0.1, 0.1, 0.15, a))
		"aterrizajes":
			# Alguien que cae del cielo y el golpe en el suelo
			var y := fmod(t * 1.4, 1.0)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, -r + y * r), c + Vector2(r * 0.35, -r + y * r),
				c + Vector2(0, -r * 0.4 + y * r)]), Color(0.85, 0.2, 0.2))
			ci.draw_line(c + Vector2(-r, r * 0.7), c + Vector2(r, r * 0.7), blanco, 3.0)
			for k in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(k * r * 0.3, r * 0.55), c + Vector2(k * r * 0.8, r * 0.2), blanco, 2.0)
		_:
			ci.draw_circle(c, r * 0.5, blanco)


static func _elipse(ci: CanvasItem, c: Vector2, rad: Vector2, col: Color) -> void:
	var p := PackedVector2Array()
	for k in 20:
		var a := TAU * k / 20.0
		p.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
	ci.draw_colored_polygon(p, col)
