class_name ElegirCorona
extends Control
## El final (documento, «El final»): tras vencer al campeón, el jugador
## elige qué hace con la corona: quedársela, tirarla o devolverla.

signal elegido(cual: String)

const OPCIONES := ["quedar", "tirar", "devolver"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Estilo.tema()
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.02, 0.05, 0.55)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var caja := VBoxContainer.new()
	caja.custom_minimum_size = Vector2(480, 0)
	Estilo.centrar(caja, Vector2(480, 380))
	caja.add_theme_constant_override("separation", 14)
	add_child(caja)
	var t := Estilo.etiqueta(tr("CORONA_TITULO"), 52, Estilo.AMARILLO, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(t)
	var s := Estilo.etiqueta(tr("CORONA_PREGUNTA"), 22)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(s)
	var primero: Button = null
	for o: String in OPCIONES:
		var b := Button.new()
		b.text = tr("CORONA_" + o.to_upper())
		b.custom_minimum_size = Vector2(480, 58)
		b.pressed.connect(func() -> void:
			Sonido.efecto("agarre", -4.0)
			elegido.emit(o)
			queue_free())
		caja.add_child(b)
		if primero == null:
			primero = b
	primero.grab_focus.call_deferred()
