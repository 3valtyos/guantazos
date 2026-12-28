class_name Hud
extends CanvasLayer
## Interfaz en pantalla, nítida y fuera del filtro.
## Explorando: vida, minimapa y barrio con su contador.
## En pelea: las tres barras y el radar.

var jugador: Jugador
var marco: MarcoMundo
var raiz: Control
var vida: TextureProgressBar
var vida_estela: TextureProgressBar
var energia: Barra
var concentracion: Barra
var caja_barras: Control
var barrio_nombre: Label
var barrio_contador: Label
var dinero: Label
var comida: Label
var caja_jefe: Control
var marco_retrato: Control
var retrato: VistaObjeto
var rombos: IconoHud
var _retrato_clave := 0
var caja_barrio: Control
var barra_barrio: Barra
var vida_numero: Label
var nombre_jefe: Label
var barra_jefe: Barra
var fila_guardia: HBoxContainer  ## guardia del maestro (maestria.gd)
var barra_guardia: Barra
var rotulo: Label  ## aviso grande y corto: «¡Guardia rota!»
var _nombre_jefe_base := ""
var jefe_nodo: Node  ## de quien es la barra de vida del jefe (jefe, maestro o puerta)
var radar: Radar
var minimapa: Control
var subtitulo: Label
var cartel_titulo: Label
var cartel_sub: Label
var presentacion: Control
var negro: ColorRect
var _subtitulo_t := 0.0
var _cartel_t := 0.0
var indicaciones: Indicaciones
var trazo_ui: TrazoUI
var bocadillos: Bocadillos
var telefono: Telefono
var remitente_ayudas := "TELEFONO_ENTRENADOR"  ## quién manda las ayudas por el móvil
var aviso_regla: AvisoRegla
var fila_combo: FilaCombo  ## mensajes del «entrenador» (arriba en el centro)
var tutorial: PanelContainer
var tutorial_texto: Label
var mensaje: Label
var interaccion: Label
var mira: Label
var casco: IconoCasco  ## aviso de objeto que cae (Obras)
var aviso_bordes: AvisoBordes
var fallo: Label  ## razón por la que ha fallado una maniobra en cámara lenta
var _fallo_t := 0.0
var en_pelea := false
var _mensaje_t := 0.0
var _tutorial_t := 0.0
var _vida_temblor := 0.0
var _vida_cura := 0.0  ## brillo al comer
var _vida_puno: TextureRect
var _placa_interaccion: Placa
var _tecla_lento: Control
var caja_vida: Control  ## el guante, dinero, comida y barras (abajo a la izquierda)
var _vida_anterior := 1.0


func _init() -> void:
	layer = 10
	name = "Hud"


func _ready() -> void:
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = Estilo.tema()
	add_child(raiz)
	aviso_bordes = AvisoBordes.new()
	raiz.add_child(aviso_bordes)
	_crear_vida()
	telefono = Telefono.new()
	telefono.hud = self
	raiz.add_child(telefono)
	aviso_regla = AvisoRegla.new()
	raiz.add_child(aviso_regla)
	fila_combo = FilaCombo.new()
	raiz.add_child(fila_combo)
	_crear_barrio()
	_crear_jefe()
	radar = Radar.new()
	# Arriba a la derecha, en el mismo sitio que el minimapa.
	radar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	radar.offset_left = -214
	radar.offset_right = -24
	radar.offset_top = 24
	radar.offset_bottom = 214
	raiz.add_child(radar)
	indicaciones = Indicaciones.new()
	raiz.add_child(indicaciones)
	bocadillos = Bocadillos.new()
	raiz.add_child(bocadillos)
	trazo_ui = TrazoUI.new()
	raiz.add_child(trazo_ui)
	_crear_textos()
	modo_pelea(false)


func _crear_vida() -> void:
	# Abajo a la izquierda, solo lo tuyo: el guante de vida (con el número),
	# energía y concentración con su icono, y monedas y comida en chapas.
	var caja := Control.new()
	caja.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	caja.position = Vector2(14, -178)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(caja)
	caja_vida = caja
	# El guante: el cuero se llena con la vida (de abajo arriba) y el puño
	# de tela va aparte, siempre igual. Las texturas van al doble (nítidas).
	var tam := 148.0
	var alto_cuero := tam * Estilo.CORTE_PUNO / 128.0
	vida_estela = TextureProgressBar.new()
	vida_estela.texture_under = Estilo.textura_guante(Color(0.12, 0.08, 0.1, 0.92), 128, "cuero")
	vida_estela.texture_progress = Estilo.textura_guante(Color(1, 0.95, 0.85), 128, "cuero")
	vida_estela.fill_mode = TextureProgressBar.FILL_BOTTOM_TO_TOP
	vida_estela.nine_patch_stretch = true
	vida_estela.size = Vector2(tam, alto_cuero)
	vida_estela.max_value = 1.0
	vida_estela.step = 0.001
	vida_estela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(vida_estela)
	vida = TextureProgressBar.new()
	vida.texture_progress = Estilo.textura_guante(Estilo.ROJO, 128, "cuero")
	vida.fill_mode = TextureProgressBar.FILL_BOTTOM_TO_TOP
	vida.nine_patch_stretch = true
	vida.size = Vector2(tam, alto_cuero)
	vida.max_value = 1.0
	vida.step = 0.001
	vida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(vida)
	_vida_puno = TextureRect.new()
	_vida_puno.texture = Estilo.textura_guante(Estilo.ROJO, 128, "puno")
	_vida_puno.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vida_puno.stretch_mode = TextureRect.STRETCH_SCALE
	_vida_puno.position = Vector2(0, alto_cuero)
	_vida_puno.size = Vector2(tam, tam - alto_cuero)
	_vida_puno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(_vida_puno)
	vida_numero = Estilo.etiqueta("100", 38, Estilo.CREMA, true)
	vida_numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vida_numero.position = Vector2(36, 34)
	vida_numero.custom_minimum_size = Vector2(76, 44)
	caja.add_child(vida_numero)
	var fila := HBoxContainer.new()
	fila.position = Vector2(152, 10)
	fila.add_theme_constant_override("separation", 8)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(fila)
	dinero = Estilo.chapa(fila, "moneda", Estilo.DORADO)
	comida = Estilo.chapa(fila, "comida", Estilo.CREMA)
	# Energía y concentración en su placa inclinada (solo en pelea).
	var placa := Placa.new(Color(0, 0, 0, 0), 12.0, Vector4(18, 8, 16, 9))
	placa.position = Vector2(146, 56)
	caja.add_child(placa)
	caja_barras = placa
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(v)
	energia = Barra.new(Estilo.AMARILLO, Vector2(236, 18))
	energia.inclinacion = 8.0
	energia.rayas_cada = 0.1
	energia.color_fin = Color(1.0, 0.55, 0.12)
	concentracion = Barra.new(Estilo.CIAN, Vector2(186, 12))
	concentracion.inclinacion = 6.0
	concentracion.color_fin = Color(0.55, 0.6, 1.0)
	for par in [["rayo", energia], ["ojo", concentracion]]:
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 10)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(IconoHud.new(par[0], 22))
		(par[1] as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		f.add_child(par[1])
		if par[0] == "ojo":
			# La tecla de la cámara lenta, al lado de su barra (documento).
			# Con el móvil no sale: allí es el botón LENTO.
			_tecla_lento = Estilo.tecla(Ajustes.nombre_tecla("concentrar"), 14)
			f.add_child(_tecla_lento)
		v.add_child(f)


func _crear_barrio() -> void:
	# Arriba a la izquierda: el barrio en una placa inclinada con franja
	# amarilla; debajo, cuántos matones quedan y una barra de progreso.
	var placa := Placa.new(Estilo.AMARILLO, 14.0, Vector4(26, 4, 22, 8))
	placa.position = Vector2(22, 16)
	raiz.add_child(placa)
	caja_barrio = placa
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(v)
	barrio_nombre = Estilo.etiqueta("", 28, Estilo.CREMA, true)
	v.add_child(barrio_nombre)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	barrio_contador = Estilo.etiqueta("", 19, Estilo.AMARILLO, true)
	h.add_child(barrio_contador)
	barra_barrio = Barra.new(Estilo.AMARILLO, Vector2(110, 9))
	barra_barrio.inclinacion = 4.0
	barra_barrio.color_fin = Color(1.0, 0.6, 0.15)
	barra_barrio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(barra_barrio)


func _crear_jefe() -> void:
	# Arriba en el centro, como en los juegos de lucha: la cara del rival en
	# su marco, el nombre en una placa, los rombos de fase (maestros), una
	# vida grande inclinada y, debajo, la guardia por tramos.
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_CENTER_TOP)
	h.position = Vector2(-370, 12)
	h.custom_minimum_size = Vector2(740, 0)
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(h)
	caja_jefe = h
	var marco := Placa.new(Estilo.ROJO, 10.0, Vector4(14, 4, 8, 4))
	marco.fondo = Color(0.24, 0.16, 0.2, 0.95)
	marco.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	marco_retrato = marco
	retrato = VistaObjeto.new(70)
	marco.add_child(retrato)
	h.add_child(marco)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(col)
	var placa_nombre := Placa.new(Color(0, 0, 0, 0), 10.0, Vector4(16, 0, 16, 2))
	placa_nombre.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(placa_nombre)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa_nombre.add_child(fila)
	nombre_jefe = Estilo.etiqueta("", 26, Estilo.CREMA, true)
	nombre_jefe.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fila.add_child(nombre_jefe)
	rombos = IconoHud.new("rombos", 24)
	rombos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(rombos)
	barra_jefe = Barra.new(Color(0.95, 0.22, 0.2), Vector2(640, 24))
	barra_jefe.inclinacion = 14.0
	barra_jefe.color_fin = Color(1.0, 0.72, 0.2)
	col.add_child(barra_jefe)
	fila_guardia = HBoxContainer.new()
	fila_guardia.add_theme_constant_override("separation", 10)
	fila_guardia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var et := Estilo.etiqueta(tr("HUD_GUARDIA"), 17, Color(1.0, 0.7, 0.35), true)
	fila_guardia.add_child(et)
	barra_guardia = Barra.new(Color(1.0, 0.62, 0.2), Vector2(380, 10))
	barra_guardia.tramos = 5
	barra_guardia.inclinacion = 5.0
	barra_guardia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_guardia.add_child(barra_guardia)
	fila_guardia.visible = false
	col.add_child(fila_guardia)
	caja_jefe.visible = false
	rotulo = Estilo.etiqueta("", 58, Estilo.DORADO, true)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_color_override("font_outline_color", Estilo.TINTA)
	rotulo.add_theme_constant_override("outline_size", 16)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(rotulo)
	Estilo.centrar(rotulo, Vector2(900, 80), Vector2(0, -150))
	rotulo.modulate.a = 0.0


## Aviso grande y corto en el centro, algo torcido, como un cartel.
func aviso_grande(texto: String) -> void:
	rotulo.text = texto
	rotulo.pivot_offset = rotulo.size * 0.5
	rotulo.rotation_degrees = -4.0
	rotulo.scale = Vector2(1.6, 1.6)
	rotulo.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(rotulo, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(rotulo, "modulate:a", 0.0, 0.35)


## La cara del rival en su recuadro (se rehace si cambia: los maestros
## salen más magullados en cada fase).
func _actualizar_retrato() -> void:
	if jefe_nodo and is_instance_valid(jefe_nodo) and jefe_nodo.has_method("malla_retrato"):
		# Un rival sin cara (la Casa Encantada): su propio dibujo.
		marco_retrato.visible = true
		if _retrato_clave != -1:
			_retrato_clave = -1
			retrato.mostrar(jefe_nodo.call("malla_retrato"), Vector3(0.35, 0.12, -1.0), Vector3.ZERO, 1.15)
		return
	var cuerpo_jefe: Variant = jefe_nodo.get("cuerpo") if jefe_nodo and is_instance_valid(jefe_nodo) else null
	marco_retrato.visible = cuerpo_jefe != null
	if cuerpo_jefe == null:
		return
	var asp: Dictionary = (cuerpo_jefe as Cuerpo).aspecto
	var clave := asp.hash()
	if clave == _retrato_clave:
		return
	_retrato_clave = clave
	retrato.mostrar(ModelosPersonajes.piezas(asp).cabeza, Vector3(0.35, 0.12, -1.0), Vector3.ZERO, 1.15)


func _crear_textos() -> void:
	fallo = Estilo.etiqueta("", 30, Color(1.0, 0.5, 0.42), true)
	fallo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fallo.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.02))
	fallo.add_theme_constant_override("outline_size", 10)
	fallo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fallo)
	Estilo.centrar(fallo, Vector2(900, 50), Vector2(0, 70))
	fallo.modulate.a = 0.0
	mira = Estilo.etiqueta("·", 30, Color(1, 1, 1, 0.7))
	mira.set_anchors_preset(Control.PRESET_CENTER)
	mira.position = Vector2(-5, -24)
	raiz.add_child(mira)
	casco = IconoCasco.new()
	raiz.add_child(casco)
	tutorial = PanelContainer.new()
	tutorial.add_theme_stylebox_override("panel", Estilo.caja(Color(1, 0.97, 0.9, 0.97), Estilo.TINTA, 18, 4))
	tutorial.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tutorial.position = Vector2(-330, 132)
	tutorial.custom_minimum_size = Vector2(660, 0)
	tutorial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(tutorial)
	tutorial_texto = Estilo.etiqueta("", 26, Estilo.TINTA)
	tutorial_texto.remove_theme_color_override("font_outline_color")
	tutorial_texto.add_theme_constant_override("outline_size", 0)
	tutorial_texto.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	tutorial_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial.add_child(tutorial_texto)
	tutorial.visible = false
	mensaje = Estilo.etiqueta("", 30, Estilo.CREMA)
	mensaje.set_anchors_preset(Control.PRESET_CENTER)
	mensaje.position = Vector2(-500, 120)
	mensaje.custom_minimum_size = Vector2(1000, 0)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(mensaje)
	# Lo que se puede hacer aquí («E: comprar»), en una placa bajo la mira.
	_placa_interaccion = Placa.new(Estilo.AMARILLO, 10.0, Vector4(22, 4, 18, 6))
	_placa_interaccion.set_anchors_preset(Control.PRESET_CENTER)
	_placa_interaccion.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_placa_interaccion.position.y = 46
	raiz.add_child(_placa_interaccion)
	interaccion = Estilo.etiqueta("", 22, Estilo.CREMA, true)
	interaccion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placa_interaccion.add_child(interaccion)
	_placa_interaccion.visible = false
	subtitulo = Estilo.etiqueta("", 28, Color.WHITE)
	subtitulo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitulo.position = Vector2(-520, -250)
	subtitulo.custom_minimum_size = Vector2(1040, 0)
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(subtitulo)
	cartel_titulo = Estilo.etiqueta("", 92, Estilo.AMARILLO, true)
	cartel_titulo.add_theme_constant_override("outline_size", 22)
	cartel_titulo.set_anchors_preset(Control.PRESET_CENTER)
	cartel_titulo.position = Vector2(-700, -170)
	cartel_titulo.custom_minimum_size = Vector2(1400, 0)
	cartel_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel_titulo.rotation_degrees = -3.0  # torcido, como un cartel
	raiz.add_child(cartel_titulo)
	cartel_sub = Estilo.etiqueta("", 34, Estilo.CREMA, true)
	cartel_sub.set_anchors_preset(Control.PRESET_CENTER)
	cartel_sub.position = Vector2(-700, -60)
	cartel_sub.custom_minimum_size = Vector2(1400, 0)
	cartel_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(cartel_sub)
	# «Clic para pelear»: una placa grande abajo en el centro que late.
	presentacion = Placa.new(Estilo.ROJO, 16.0, Vector4(34, 6, 28, 10))
	presentacion.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	presentacion.grow_horizontal = Control.GROW_DIRECTION_BOTH
	presentacion.grow_vertical = Control.GROW_DIRECTION_BEGIN
	presentacion.position.y = -150
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 0)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	presentacion.add_child(pv)
	var p1 := Estilo.etiqueta(Entrada.texto("PRESENTACION_PELEAR"), 38, Estilo.AMARILLO, true)
	p1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(p1)
	var p2 := Estilo.etiqueta(tr("PRESENTACION_INVENTARIO"), 18, Color(1, 1, 1, 0.8))
	p2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(p2)
	presentacion.visible = false
	raiz.add_child(presentacion)
	negro = ColorRect.new()
	negro.color = Color.BLACK
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	negro.modulate.a = 0.0
	add_child(negro)


# ---------------------------------------------------------------------

func modo_pelea(activo: bool) -> void:
	en_pelea = activo
	caja_barras.visible = activo
	radar.visible = activo
	if minimapa:
		minimapa.visible = not activo
	if not activo:
		caja_jefe.visible = false


func mostrar_jefe(nombre: String) -> void:
	_nombre_jefe_base = nombre
	nombre_jefe.text = nombre
	_retrato_clave = 0
	barra_jefe.marcas.clear()
	caja_jefe.visible = true


func ocultar_jefe() -> void:
	caja_jefe.visible = false


func fijar_barrio(nombre: String, quedan: int, total: int = 0) -> void:
	barrio_nombre.text = nombre
	barrio_contador.text = tr("HUD_QUEDAN") % quedan if quedan > 0 else tr("HUD_LIBERADO")
	barra_barrio.visible = total > 0 and quedan > 0
	if total > 0:
		barra_barrio.fijar(1.0 - float(quedan) / float(total))


func mostrar_mensaje(texto: String, segundos: float = 4.0) -> void:
	mensaje.text = texto
	mensaje.modulate.a = 1.0
	mensaje.scale = Vector2(1.15, 1.15)
	mensaje.pivot_offset = mensaje.size * 0.5
	create_tween().tween_property(mensaje, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_mensaje_t = segundos


## Explicaciones y ayudas: llegan por el móvil (telefono.gd).
func mostrar_tutorial(texto: String, segundos: float = 6.0) -> void:
	telefono.ayuda(texto, segundos, remitente_ayudas)


func decir_subtitulo(texto: String, segundos: float = 3.0) -> void:
	subtitulo.text = texto
	subtitulo.modulate.a = 1.0
	_subtitulo_t = segundos


## Cartel grande en el centro: llegada a un barrio, presentación del jefe,
## «Continuará»...
func mostrar_cartel(titulo: String, sub: String = "", segundos: float = 3.5) -> void:
	cartel_titulo.text = titulo
	cartel_sub.text = sub
	for l: Label in [cartel_titulo, cartel_sub]:
		l.modulate.a = 1.0
		l.pivot_offset = l.size * 0.5
	cartel_titulo.scale = Vector2(1.8, 1.8)
	create_tween().tween_property(cartel_titulo, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	cartel_sub.modulate.a = 0.0
	create_tween().tween_property(cartel_sub, "modulate:a", 1.0, 0.4).set_delay(0.35)
	_cartel_t = segundos


## Dice por qué no ha salido una maniobra (sin energía, mal ejecutada...).
## Va en tiempo real: se lee igual en cámara lenta.
func mostrar_fallo(razon: String) -> void:
	fallo.text = tr("FALLO_" + razon.to_upper())
	fallo.modulate = Color(1, 1, 1, 1)
	fallo.pivot_offset = fallo.size * 0.5
	fallo.scale = Vector2(1.35, 1.35)
	_fallo_t = Numeros.f("efectos", "segundos_razon_fallo")


func ocultar_mensaje() -> void:
	_mensaje_t = 0.0
	mensaje.modulate.a = 0.0


func ocultar_cartel() -> void:
	_cartel_t = 0.0
	cartel_titulo.modulate.a = 0.0
	cartel_sub.modulate.a = 0.0


func mostrar_presentacion(si: bool) -> void:
	presentacion.visible = si
	if si:
		presentacion.modulate.a = 0.0
		create_tween().tween_property(presentacion, "modulate:a", 1.0, 0.3)


## Fundido a negro (1) o desde negro (0) de toda la pantalla.
func fundido(hasta: float, segundos: float) -> Tween:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(negro, "modulate:a", hasta, segundos)
	return tw


func ocultar_tutorial() -> void:
	telefono.ocultar_ayuda()


## Conecta el HUD con el jugador (barras, radar, trazos).
func conectar(j: Jugador) -> void:
	jugador = j
	radar.jugador = j
	trazo_ui.jugador = j
	if not j.tecnica_lanzada.is_connected(trazo_ui.tecnica_lanzada):
		j.tecnica_lanzada.connect(trazo_ui.tecnica_lanzada)
	if not j.maniobra_fallida.is_connected(mostrar_fallo):
		j.maniobra_fallida.connect(mostrar_fallo)


func _process(_delta: float) -> void:
	_placa_interaccion.visible = interaccion.text != ""
	_tecla_lento.visible = not Entrada.tactil
	# Con el móvil la barra del rival es más corta: arriba a la derecha están
	# los botones de mochila y pausa.
	barra_jefe.custom_minimum_size.x = 420.0 if Entrada.tactil else 640.0
	barra_guardia.custom_minimum_size.x = 300.0 if Entrada.tactil else 380.0
	caja_jefe.offset_left = -440.0 if Entrada.tactil else -370.0
	caja_jefe.custom_minimum_size.x = 520.0 if Entrada.tactil else 740.0
	if caja_jefe.size.x > caja_jefe.custom_minimum_size.x + 1.0:
		caja_jefe.size.x = caja_jefe.custom_minimum_size.x
	# Con la barra del rival arriba, la placa del barrio se aparta (no cabe).
	caja_barrio.modulate.a = move_toward(caja_barrio.modulate.a, 0.0 if caja_jefe.visible else 1.0, Tiempo.real_delta * 4.0)
	if presentacion.visible:
		presentacion.pivot_offset = presentacion.size * 0.5
		presentacion.scale = Vector2.ONE * (1.0 + 0.03 * sin(Tiempo.reloj_real * 5.0))
	var dt := Tiempo.real_delta
	if _subtitulo_t > 0.0:
		_subtitulo_t -= dt
		if _subtitulo_t <= 0.0:
			create_tween().tween_property(subtitulo, "modulate:a", 0.0, 0.3)
	if _cartel_t > 0.0:
		_cartel_t -= dt
		if _cartel_t <= 0.0:
			create_tween().tween_property(cartel_titulo, "modulate:a", 0.0, 0.5)
			create_tween().tween_property(cartel_sub, "modulate:a", 0.0, 0.5)
	if _mensaje_t > 0.0:
		_mensaje_t -= dt
		if _mensaje_t < 0.6:
			mensaje.modulate.a = maxf(_mensaje_t / 0.6, 0.0)
	if _fallo_t > 0.0:
		_fallo_t -= dt
		# Aparece grande y se asienta (en tiempo real: igual en cámara lenta).
		fallo.scale = fallo.scale.lerp(Vector2.ONE, 1.0 - exp(-18.0 * dt))
		if _fallo_t < 0.4:
			fallo.modulate.a = maxf(_fallo_t / 0.4, 0.0)
	if _tutorial_t > 0.0:
		_tutorial_t -= dt
		if _tutorial_t <= 0.0:
			tutorial.visible = false
	if jugador == null or not is_instance_valid(jugador):
		return
	var r := jugador.r
	var v := r.vida / r.vida_max
	if v < _vida_anterior - 0.01:
		_vida_temblor = 1.0
	elif v > _vida_anterior + 0.01:
		_vida_cura = 1.0
	_vida_anterior = v
	_vida_cura = maxf(_vida_cura - dt * 2.0, 0.0)
	# Golpe: el guante se encoge de un tirón; al curarse, se hincha un poco.
	vida.pivot_offset = Vector2(74, 80)
	vida.scale = Vector2.ONE * (1.0 - 0.1 * _vida_temblor + 0.08 * sin(_vida_cura * PI))
	vida_estela.pivot_offset = vida.pivot_offset
	vida_estela.scale = vida.scale
	vida_numero.scale = vida.scale
	vida_numero.pivot_offset = vida_numero.size * 0.5
	vida.value = v
	vida_estela.value = move_toward(vida_estela.value, v, dt * 0.5) if vida_estela.value > v else v
	_vida_temblor = maxf(_vida_temblor - dt * 3.0, 0.0)
	var base := Vector2.ZERO
	vida.position = base + Vector2(randf_range(-4, 4), randf_range(-3, 3)) * _vida_temblor
	vida_estela.position = vida.position
	_vida_puno.position = vida.position + Vector2(0, vida.size.y)
	_vida_puno.pivot_offset = vida.pivot_offset - Vector2(0, vida.size.y)
	_vida_puno.scale = vida.scale
	var aviso := Numeros.f("efectos", "vida_para_avisar")
	if v < aviso:
		vida.modulate = Color(1, 1, 1).lerp(Color(1.4, 0.7, 0.7), 0.5 + 0.5 * sin(Tiempo.reloj_real * 8.0))
	else:
		vida.modulate = Color.WHITE.lerp(Color(1.35, 1.35, 1.2), _vida_cura)
	energia.fijar(r.energia / r.energia_max)
	energia.parpadeo = r.agotado
	concentracion.fijar(r.concentracion / r.concentracion_max)
	concentracion.parpadeo = r.concentracion <= 0.0
	dinero.text = str(int(Partida.d.dinero))
	comida.text = "%d/%d" % [(Partida.d.comida as Array).size(), Numeros.i("comida", "limite_inventario")]
	vida_numero.text = str(ceili(r.vida))
	mira.visible = bool(Partida.d.guantes_puestos) and not Tiempo.lento
	if caja_jefe.visible and jefe_nodo and is_instance_valid(jefe_nodo):
		barra_jefe.fijar(clampf(float(jefe_nodo.get("vida")) / maxf(float(jefe_nodo.get("vida_max")), 1.0), 0.0, 1.0))
		var ma: Variant = jefe_nodo.get("maestria")
		fila_guardia.visible = ma != null
		rombos.visible = ma != null
		if ma == null and jefe_nodo.has_method("piezas_sanas"):
			# Superhéroes: los rombos son las piezas de armadura que le quedan.
			rombos.visible = true
			rombos.fijar(int(jefe_nodo.call("piezas_sanas")), int(jefe_nodo.call("piezas_total")))
		_actualizar_retrato()
		if ma != null:
			var mae := ma as Maestria
			if barra_jefe.marcas.is_empty():
				barra_jefe.marcas.assign([Maestria.N("umbral_fase_3"), Maestria.N("umbral_fase_2")])
			# Rombos como vidas: los que le quedan (fase 1: tres llenos).
			rombos.fijar(4 - mae.fase, 3)
			barra_guardia.fijar(mae.rota / Maestria.N("segundos_guardia_rota") if mae.rota > 0.0 else mae.guardia)
			barra_guardia.parpadeo = mae.rota > 0.0 or mae.guardia > 0.8
		else:
			barra_jefe.marcas.clear()
	# Efectos de pantalla según la vida y la cámara lenta
	if marco:
		marco.post.set_shader_parameter("rojo", clampf((aviso - v) / aviso, 0.0, 1.0) * (0.75 + 0.25 * sin(Tiempo.reloj_real * 5.0)))
		var la: Variant = marco.post.get_shader_parameter("lento")
		var lento_actual := float(la) if la != null else 0.0
		marco.post.set_shader_parameter("lento", move_toward(lento_actual, 1.0 if Tiempo.lento else 0.0, dt * 5.0))
		if jugador and is_instance_valid(jugador):
			marco.post.set_shader_parameter("borron", jugador.borron * Ajustes.movimiento_camara)
			marco.post.set_shader_parameter("aberracion", jugador.aberracion)


## El minimapa va en el mismo aro redondo que el radar: se recorta en un
## círculo (clip_children) y el aro se dibuja encima.
func poner_minimapa(m: Control) -> void:
	var caja := Control.new()
	caja.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	caja.offset_left = -214
	caja.offset_right = -24
	caja.offset_top = 24
	caja.offset_bottom = 214
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(caja)
	var fondo := _Dibujo.new(func(ci: CanvasItem, s: Vector2) -> void: Estilo.aro(ci, s * 0.5, s.x * 0.5, true))
	caja.add_child(fondo)
	var mascara := _Dibujo.new(func(ci: CanvasItem, s: Vector2) -> void: ci.draw_circle(s * 0.5, s.x * 0.5 - 1, Color.WHITE))
	mascara.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	caja.add_child(mascara)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mascara.add_child(m)
	var aro := _Dibujo.new(func(ci: CanvasItem, s: Vector2) -> void: Estilo.aro(ci, s * 0.5, s.x * 0.5, false))
	caja.add_child(aro)
	minimapa = caja


## Un Control que se dibuja con una función (para piezas sueltas del HUD).
class _Dibujo:
	extends Control
	var f: Callable

	func _init(funcion: Callable) -> void:
		f = funcion
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		f.call(self, size)
