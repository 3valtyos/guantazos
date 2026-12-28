class_name EscenaFinal
extends Node
## Última escena (documento, «El final»): unos días después, el protagonista
## vuelve al gimnasio del principio para apuntarse... y lo echan otra vez.
## Luego, «Fin». (Las estadísticas y la clasificación van después: parte 3.)
##
## [SUSTITUTO] Quién le echa es una pregunta abierta del documento («del
## entrenador no se vuelve a saber»): le echa el encargado nuevo del gimnasio.
## [SUSTITUTO] Qué cambia según la corona (otra pregunta abierta): solo la
## frase del encargado.

signal terminado

const ID_BARRIO := "borrachos"

var marco: MarcoMundo
var mundo: Node3D
var jugador: Jugador
var hud: Hud
var encargado: Cuerpo
var sitios: Dictionary
var n_puerta: Vector3


func _ready() -> void:
	var cfg := Barrios.cargar(ID_BARRIO)
	Barrios.regla_actual = ""
	marco = MarcoMundo.new()
	add_child(marco)
	mundo = Node3D.new()
	marco.vista.add_child(mundo)
	Ambiente.crear(mundo)
	var r := ConstructorBarrio.new().construir(ID_BARRIO, mundo)
	sitios = r.sitios
	n_puerta = sitios.gimnasio_n
	jugador = Jugador.new()
	mundo.add_child(jugador)
	var puerta: Vector3 = sitios.gimnasio
	jugador.global_position = puerta + n_puerta * N("metros_inicio") + Vector3(0, 0.05, 0)
	jugador.rotation.y = atan2(n_puerta.x, n_puerta.z)  # mirando a la puerta
	jugador.control = false
	hud = Hud.new()
	add_child(hud)
	hud.marco = marco
	hud.bocadillos.camara = jugador.camara
	hud.bocadillos.marco = marco
	hud.conectar(jugador)
	hud.modo_pelea(false)
	hud.caja_barrio.visible = false
	hud.caja_vida.visible = false  # es una escena de película: sin marcador
	encargado = Cuerpo.new()
	mundo.add_child(encargado)
	encargado.construir(Aspectos.de("encargado"))
	encargado.global_position = puerta + n_puerta * 0.05
	encargado.rotation.y = atan2(-n_puerta.x, -n_puerta.z)
	encargado.visible = false
	Sonido.musica(str(cfg.get_value("barrio", "musica", ID_BARRIO)))
	Entrada.capturar(false)
	hud.fundido(1.0, 0.0)
	_escena()


func N(c: String) -> float:
	return Numeros.f("final", c)


func _escena() -> void:
	await _esperar(0.4)
	hud.mostrar_cartel(tr("FINAL_DIAS_DESPUES"), "", 3.0)
	hud.fundido(0.0, 1.5)
	await _esperar(2.6)
	# Anda hasta la puerta y llama.
	var tw := create_tween()
	tw.tween_property(jugador, "global_position", (sitios.gimnasio as Vector3) + n_puerta * N("metros_hablar") + Vector3(0, 0.05, 0), N("segundos_andar"))
	await tw.finished
	hud.decir_subtitulo(tr("FINAL_YO_1"), 2.6)
	Sonido.efecto("puerta", -4.0, 1.1)
	await _esperar(0.6)
	encargado.visible = true
	jugador.cabeza.rotation.x = deg_to_rad(4.0)
	create_tween().tween_property(encargado, "global_position", (sitios.gimnasio as Vector3) + n_puerta * 0.75, 0.5)
	await _esperar(2.2)
	await _decir("FINAL_ENCARGADO_1")
	await _decir("FINAL_CORONA_" + str(Partida.d.get("corona", "quedar")).to_upper())
	hud.decir_subtitulo(tr("FINAL_YO_2"), 2.4)
	await _esperar(2.4)
	await _decir("FINAL_ENCARGADO_2")
	# Y a la calle. Otra vez.
	var acercarse := create_tween()
	acercarse.tween_property(encargado, "global_position", jugador.global_position * Vector3(1, 0, 1) - n_puerta * 0.8 + Vector3(0, encargado.global_position.y, 0), 0.4)
	await acercarse.finished
	encargado.pose(Poses.empujar(), 0.25)
	await _esperar(0.35)
	Sonido.efecto("empujon", 0.0)
	Sonido.efecto("puerta", -4.0)
	jugador.camara.temblor(0.6)
	var fuera := create_tween()
	fuera.tween_property(jugador, "global_position", jugador.global_position + n_puerta * 2.4, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fuera.parallel().tween_property(jugador, "tumbado", 0.22, 0.45)
	fuera.parallel().tween_method(func(a: float) -> void: jugador.cabeza.rotation.x = a, 0.0, deg_to_rad(12.0), 0.45)
	await fuera.finished
	Sonido.efecto("caida", -2.0)
	jugador.camara.temblor(0.4)
	encargado.pose(Poses.reposo(), 0.4)
	encargado.rotation.y = atan2(n_puerta.x, n_puerta.z)
	var dentro := create_tween()
	dentro.tween_property(encargado, "global_position", (sitios.gimnasio as Vector3) + n_puerta * 0.05, 0.7)
	await dentro.finished
	encargado.visible = false
	Sonido.efecto("puerta", -2.0, 0.8)
	await _esperar(1.0)
	hud.decir_subtitulo(tr("FINAL_YO_3"), 3.0)
	await _esperar(3.2)
	hud.fundido(1.0, 1.4)
	await _esperar(1.6)
	hud.mostrar_cartel(tr("FINAL_FIN"), tr("FINAL_FIN_SUB"), N("segundos_fin"))
	Sonido.efecto("victoria", 0.0, 0.8, 0.0)
	await _esperar(N("segundos_fin") + 0.5)
	terminado.emit()


func _decir(clave: String) -> void:
	encargado.aplastar(-2.0)
	hud.bocadillos.decir(encargado, tr(clave), N("segundos_frase"))
	await _esperar(N("segundos_frase") - 0.1)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, false).timeout
