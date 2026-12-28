class_name FilaCombo
extends Control
## Combos del campeón ([DOC] «Vista previa»): una fila con la tecla actual en
## grande y las 3 siguientes más pequeñas, para poder hacer combos muy
## largos. Encima, cuántas quedan. Las que se esquivan saltan en verde; las
## falladas, en rojo. Con controles táctiles, flechas en vez de letras.

var _campeon: EnemigoCampeon
var _vistas := 0  ## para saber si la primera ya se resolvió
var _destellos: Array[Dictionary] = []  ## {tecla, bien, t}
var _anteriores: Array[Ataque] = []
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func empezar(c: EnemigoCampeon) -> void:
	_campeon = c
	_anteriores = c.combo_pendiente()
	_destellos.clear()
	visible = true


func terminar() -> void:
	_campeon = null
	visible = not _destellos.is_empty()


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.01)
	_t += dt
	for d in _destellos:
		d.t = float(d.t) + dt
	_destellos = _destellos.filter(func(d: Dictionary) -> bool: return float(d.t) < 0.5)
	if _campeon and is_instance_valid(_campeon):
		var ahora := _campeon.combo_pendiente()
		# Las que han salido de la lista se acaban de resolver
		for a in _anteriores:
			if not a in ahora:
				_destellos.append({"tecla": a.tecla, "bien": a.resuelto == "esquivado", "t": 0.0})
		_anteriores = ahora
	elif _destellos.is_empty():
		visible = false
	queue_redraw()


func _draw() -> void:
	var s := get_tree().root.get_visible_rect().size
	var base := Vector2(s.x * 0.5, s.y * Numeros.f("combos_campeon", "altura_fila"))
	var f := Estilo.fuente_titulo()
	for d in _destellos:
		var k := float(d.t) / 0.5
		var col := Color(0.3, 0.95, 0.4, 1.0 - k) if bool(d.bien) else Color(1.0, 0.25, 0.25, 1.0 - k)
		draw_circle(base + Vector2(0, -k * 30.0), 46.0 + k * 20.0, Color(col, col.a * 0.35))
	if _campeon == null or not is_instance_valid(_campeon):
		return
	var lista := _campeon.combo_pendiente()
	if lista.is_empty():
		return
	var quedan := tr("COMBO_QUEDAN") % lista.size()
	var wq := f.get_string_size(quedan, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string_outline(f, base + Vector2(-wq * 0.5, -62), quedan, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Estilo.TINTA)
	draw_string(f, base + Vector2(-wq * 0.5, -62), quedan, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Estilo.AMARILLO)
	var x := 0.0
	for i in mini(lista.size(), 4):
		var a: Ataque = lista[i]
		var r := 40.0 if i == 0 else 24.0
		var c := base + Vector2(x, 0)
		if i > 0:
			c.x += r
		var listo := a.resuelto == "esquivado"
		var fondo := Color(0.98, 0.97, 0.9, 0.95 if i == 0 else 0.75)
		if listo:
			fondo = Color(0.45, 0.9, 0.5, 0.9)
		elif a.resuelto == "fallado":
			fondo = Color(1.0, 0.45, 0.45, 0.9)
		if i == 0:
			# Late con el tiempo que le queda
			var late := 1.0 + 0.06 * sin(_t * 14.0)
			r *= late
		draw_circle(c, r + 4.0, Estilo.TINTA)
		draw_circle(c, r, fondo)
		if Entrada.tactil:
			ControlesTactiles.dibujar_flecha(self, c, a.tecla, r * 0.9, Estilo.TINTA)
		else:
			var fs := int(r * 1.1)
			var w := f.get_string_size(a.tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, c + Vector2(-w * 0.5, fs * 0.36), a.tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Estilo.TINTA)
		x = c.x - base.x + r + 12.0
