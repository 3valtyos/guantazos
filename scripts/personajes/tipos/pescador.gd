class_name EnemigoPescador
extends EnemigoSenal
## El Pescador ([DOC] Playa): lleva una caña de pescar y ataca con el anzuelo.
## Llega más lejos que los demás, como el de la Señal: lanza el anzuelo de lado
## o desde arriba, y el sedal se ve ir del extremo de la caña al jugador.

var sedal: Linea3D
var anzuelo: MeshInstance3D
var _t_sedal := 0.0


func _al_crear() -> void:
	seccion = "pescador"
	senal = cuerpo.sostener(ModelosObjetos.playa("cana"), "d", Vector3(0, -0.14, 0), Vector3(-70, 0, 0))
	sedal = Linea3D.new(0.015, Color(0.9, 0.9, 0.95), true)
	sedal.visible = false
	add_child(sedal)
	anzuelo = Materiales.malla_con(ModelosObjetos.playa("anzuelo"), cuerpo.mat)
	anzuelo.visible = false
	add_child(anzuelo)


func _lanzar_golpe() -> void:
	super()
	_t_sedal = Numeros.f("pescador", "segundos_sedal")
	Sonido.efecto("zas", -4.0, 1.4)


func _proceso_tipo(delta: float, dist: float) -> bool:
	if _t_sedal > 0.0:
		_t_sedal -= delta
		var punta := senal.global_transform * (Vector3(0, 46, 0) * ModelosObjetos.TAM_OBJ)
		# Apunta al pecho (debajo de la cámara) y se queda a 0,75 m: si no,
		# el anzuelo y su corcho tapan toda la pantalla.
		var objetivo := jugador.global_position + Vector3(0, 1.1, 0)
		if ataque and ataque.resuelto == "esquivado":
			objetivo = ataque.pos_jugador_inicio + Vector3(0, 1.1, 0) + global_basis.x * 0.9
		objetivo += (punta - objetivo).normalized() * 0.75
		var k := clampf(1.0 - _t_sedal / Numeros.f("pescador", "segundos_sedal"), 0.0, 1.0)
		var fin := punta.lerp(objetivo, minf(k * 2.5, 1.0) if k < 0.5 else 1.0 - (k - 0.5) * 2.0)
		_tender(punta, fin)
	else:
		sedal.visible = false
		anzuelo.visible = false
	return super(delta, dist)


func _tender(a: Vector3, b: Vector3) -> void:
	sedal.tender(a, b)
	anzuelo.global_position = b
	anzuelo.visible = true


func _al_acertar(_a: Ataque) -> void:
	Sonido.efecto("agarre", -6.0, 1.4)


func _al_morir(t: String) -> void:
	sedal.visible = false
	anzuelo.visible = false
	super(t)
