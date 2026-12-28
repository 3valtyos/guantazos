class_name Mapa
extends Control
## Mapa del barrio: se dibuja según se explora. Con «mini» es el minimapa
## que gira con el jugador; si no, el mapa completo. Con «otros» dibuja
## también los barrios de al lado (la ciudad está unida). El mapa de toda la
## ciudad (tecla M) es MapaCiudad.
## Marcas: jefe (desde el principio), peleas pendientes ya vistas, puesto
## de comida, gimnasio y maestro (al liberar el barrio).

var plano := {}
var jugador: Node3D
var explorado := {}  ## Vector2i -> true
var marcas: Array = []  ## {pos: Vector3, tipo: String}
var otros: Array = []  ## barrios de al lado: {tex, desplazar: Vector2, tam: Vector2, explorado}
var mini := false
var celda := 4.0
var _tex: ImageTexture

const COL_FONDO := Color(0.1, 0.09, 0.12, 0.92)
const COL_CALLE := Color(0.86, 0.8, 0.68)
const COL_EDIF := Color(0.36, 0.3, 0.32)
const COL_NIEBLA := Color(0.07, 0.06, 0.09)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	celda = Numeros.f("mapa", "tamano_celda")


func _process(_d: float) -> void:
	if visible:
		queue_redraw()


## Al cruzar a otro barrio: su plano y lo que ya se había visto de él.
func cambiar(nuevo_plano: Dictionary, tex: Texture2D, nuevo_explorado: Dictionary) -> void:
	plano = nuevo_plano
	_tex = tex
	explorado = nuevo_explorado
	queue_redraw()


func celda_de(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / celda), floori(p.z / celda))


## Marca como visto lo que hay alrededor de una posición.
func descubrir(p: Vector3) -> bool:
	var r := Numeros.f("mapa", "radio_descubrir")
	var c := celda_de(p)
	var n := int(ceil(r / celda))
	var nuevo := false
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var k := c + Vector2i(dx, dz)
			if not explorado.has(k) and Vector2(dx, dz).length() * celda <= r:
				explorado[k] = true
				nuevo = true
	return nuevo


func _draw() -> void:
	if plano.is_empty():
		return
	var lim: Rect2 = plano.limites
	var escala: float
	var centro_px := size * 0.5
	if mini:
		draw_rect(Rect2(Vector2.ZERO, size), COL_FONDO)
		escala = (size.x * 0.5) / Numeros.f("mapa", "radio_minimapa")
		var pj := Vector2(jugador.global_position.x, jugador.global_position.z) if jugador else lim.get_center()
		var giro := jugador.global_rotation.y if jugador else 0.0
		draw_set_transform(centro_px, giro, Vector2(escala, escala))
		_dibujar_mundo(-pj)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_flecha(centro_px, 0.0, 9.0)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), COL_FONDO)
		var margen := 40.0
		escala = minf((size.x - margen * 2) / lim.size.x, (size.y - margen * 2) / lim.size.y)
		var origen := centro_px - lim.get_center() * escala
		draw_set_transform(origen, 0.0, Vector2(escala, escala))
		_dibujar_mundo(Vector2.ZERO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if jugador:
			var pj := origen + Vector2(jugador.global_position.x, jugador.global_position.z) * escala
			_flecha(pj, -jugador.global_rotation.y, 11.0)
		var f := Estilo.fuente_titulo()
		draw_string(f, Vector2(margen, 34), tr("MAPA_TITULO"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Estilo.CREMA)


func _dibujar_mundo(desplazar: Vector2) -> void:
	var lim: Rect2 = plano.limites
	# En el minimapa solo hace falta lo que cabe alrededor del jugador.
	var vista := Rect2(-1e6, -1e6, 2e6, 2e6)
	if mini and jugador:
		var r := Numeros.f("mapa", "radio_minimapa") * 1.45
		vista = Rect2(Vector2(jugador.global_position.x, jugador.global_position.z) - Vector2(r, r), Vector2(r, r) * 2.0)
	for o in otros:
		var ro := Rect2(o.desplazar, o.tam)
		if ro.intersects(vista):
			_capa(o.tex, ro, o.explorado, desplazar, vista)
	if _tex == null and plano.has("imagen"):
		_tex = ImageTexture.create_from_image(plano.imagen)
	_capa(_tex, lim, explorado, desplazar, vista)
	_marcas(desplazar)


## Un barrio: plano y niebla (lo que aún no se ha visto). "r" en
## coordenadas del barrio activo; las celdas de "ex", en las de ese barrio.
func _capa(tex: Texture2D, r: Rect2, ex: Dictionary, desplazar: Vector2, vista: Rect2) -> void:
	draw_rect(Rect2(r.position + desplazar, r.size), COL_EDIF)
	if tex:
		draw_texture_rect(tex, Rect2(r.position + desplazar, r.size), false)
	var v := vista.intersection(r)
	if v.size == Vector2.ZERO:
		return
	var c0 := Vector2i(floori((v.position.x - r.position.x) / celda), floori((v.position.y - r.position.y) / celda))
	var c1 := Vector2i(floori((v.end.x - r.position.x) / celda), floori((v.end.y - r.position.y) / celda))
	var n := Vector2i(int(ceil(r.size.x / celda)), int(ceil(r.size.y / celda)))
	for cx in range(maxi(c0.x, 0), mini(c1.x + 1, n.x)):
		for cz in range(maxi(c0.y, 0), mini(c1.y + 1, n.y)):
			if not ex.has(Vector2i(cx, cz)):
				draw_rect(Rect2(r.position + Vector2(cx * celda, cz * celda) + desplazar, Vector2(celda + 0.05, celda + 0.05)), COL_NIEBLA)


func _marcas(desplazar: Vector2) -> void:
	for m in marcas:
		var p: Vector3 = m.pos
		var k := celda_de(p)
		if not m.tipo in ["jefe", "gimnasio", "maestro", "salida"] and not explorado.has(k):
			continue
		_marca(Vector2(p.x, p.z) + desplazar, m.tipo)


func _marca(p: Vector2, tipo: String) -> void:
	var r := 2.6 if not mini else 1.4
	match tipo:
		"jefe":
			draw_circle(p, r * 1.4, Color(0.1, 0.05, 0.05))
			draw_circle(p, r * 1.1, Color(0.9, 0.15, 0.12))
			draw_rect(Rect2(p + Vector2(-r * 0.25, -r * 0.8), Vector2(r * 0.5, r * 1.1)), Color(1, 0.9, 0.8))
		"pelea":
			draw_circle(p, r, Color(0.1, 0.05, 0.05))
			draw_circle(p, r * 0.72, Color(1.0, 0.55, 0.15))
		"puesto":
			draw_rect(Rect2(p - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), Color(0.1, 0.05, 0.05))
			draw_rect(Rect2(p - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), Color(0.4, 0.85, 0.35))
		"gimnasio":
			draw_rect(Rect2(p - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), Color(0.1, 0.05, 0.05))
			draw_rect(Rect2(p - Vector2(r, r) * 0.55, Vector2(r, r) * 1.1), Color(0.55, 0.65, 0.95))
		"maestro":
			draw_circle(p, r, Color(0.1, 0.05, 0.05))
			draw_circle(p, r * 0.72, Color(0.75, 0.5, 1.0))
		"salida":
			draw_circle(p, r, Color(0.1, 0.05, 0.05))
			draw_circle(p, r * 0.72, Color(0.3, 0.75, 1.0))


func _flecha(p: Vector2, ang: float, tam: float) -> void:
	var d := Vector2(0, -1).rotated(ang)
	var o := d.orthogonal()
	var pts := PackedVector2Array([p + d * tam, p - d * tam * 0.6 + o * tam * 0.7, p - d * tam * 0.25, p - d * tam * 0.6 - o * tam * 0.7])
	draw_colored_polygon(pts, Color(0.1, 0.05, 0.05))
	var pts2 := PackedVector2Array()
	for q in pts:
		pts2.append(p + (q - p) * 0.7)
	draw_colored_polygon(pts2, Color(0.3, 0.85, 1.0))
