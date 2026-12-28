class_name MenuPausa
extends Control
## Menú de pausa (Esc): seguir, guardar (fuera de las peleas), opciones y
## salir al menú. Salir en plena pelea cuenta como derrota.

signal seguir
signal guardar
signal salir

var en_pelea := false
var _caja: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Estilo.tema()
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.02, 0.05, 0.6)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	_caja = VBoxContainer.new()
	_caja.custom_minimum_size = Vector2(360, 0)
	Estilo.centrar(_caja, Vector2(360, 400))
	_caja.add_theme_constant_override("separation", 14)
	add_child(_caja)
	var t := Estilo.etiqueta(tr("PAUSA_TITULO"), 56, Estilo.AMARILLO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(t)
	_boton("PAUSA_SEGUIR", func() -> void: seguir.emit())
	var g := _boton("PAUSA_GUARDAR", func() -> void: guardar.emit())
	g.disabled = en_pelea
	_boton("MENU_OPCIONES", _opciones)
	_boton("PAUSA_SALIR" if not en_pelea else "PAUSA_SALIR_PELEA", func() -> void: salir.emit())


func _boton(clave: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = tr(clave)
	b.custom_minimum_size = Vector2(360, 56)
	b.pressed.connect(f)
	_caja.add_child(b)
	return b


func _opciones() -> void:
	_caja.visible = false
	var o := PanelOpciones.new()
	add_child(o)
	o.cerrado.connect(func() -> void: _caja.visible = true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") and _caja.visible:
		get_viewport().set_input_as_handled()
		seguir.emit()
