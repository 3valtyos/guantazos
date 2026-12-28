class_name EnemigoDentadura
extends Enemigo
## La dentadura de Jubilados ([DOC] regla del barrio, propuesta): salta de la
## boca de un matón vencido, va dando saltitos y ataca a bocados a los
## tobillos. Es más grande de lo normal para que se vea bien. Como al Tapón,
## solo se le da mirando hacia abajo. No cuenta en el contador del barrio.

var dientes: MeshInstance3D
var _t := 0.0


func _al_crear() -> void:
	# El cuerpo no se ve: solo la dentadura. Se encoge para que los efectos
	# (impactos, chiribitas) salgan a su altura.
	cuerpo.visible = false
	cuerpo.scale = Vector3.ONE * 0.3
	radio_golpe = 0.3
	dientes = Materiales.malla_con(ModelosObjetos.jubilados("dentadura"), cuerpo.mat)
	dientes.scale = Vector3.ONE * Numeros.f("dentadura", "escala")
	add_child(dientes)
	_t = randf() * 3.0


func _alcance() -> float:
	return Numeros.f("dentadura", "alcance")


## Muerde siempre abajo (se esquiva como los golpes bajos).
func _elegir_lado() -> String:
	return "bajo"


func _proceso_tipo(delta: float, _dist: float) -> bool:
	_t += delta
	if estado == "ko":
		return false
	# Saltitos y castañeteo: más rápido al ir a morder.
	var ritmo := 9.0 if estado in ["acercarse", "aviso"] else 6.0
	var alto := Numeros.f("dentadura", "altura_salto")
	dientes.position.y = 0.12 + absf(sin(_t * ritmo)) * alto * (0.4 if estado == "aviso" else 1.0)
	var abre := 0.5 + 0.5 * sin(_t * ritmo * 2.0)
	if estado == "aviso":
		abre = 1.0
	elif estado == "golpe":
		abre = 0.0
	dientes.scale = Vector3(1.0, 0.75 + abre * 0.4, 1.0) * Numeros.f("dentadura", "escala")
	dientes.rotation.x = -0.35 if estado == "golpe" else 0.0
	return false


func _lanzar_golpe() -> void:
	super()
	# Se lanza a morder: un salto hacia delante.
	velocity += -global_basis.z * 3.0
	Sonido.efecto("mordisco", -2.0, 1.4)


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	if desde is Jugador and not tipo_golpe.begins_with("tecnica_") and not EnemigoTapon.mira_abajo(desde as Jugador):
		(desde as Jugador).maniobra_fallida.emit("mira_abajo")
		Sonido.efecto("zas", -10.0, 1.6)
		return false
	return super(cantidad, desde, tipo_golpe)


func _al_acertar(_a: Ataque) -> void:
	Sonido.efecto("mordisco", 0.0, 1.1)
	jugador.camara.temblor(0.2)


func _al_morir(_t2: String) -> void:
	# Sale despedida y se rompe en el suelo.
	Efectos.lanzar_objeto(get_parent(), dientes.mesh, dientes.global_position, Vector3(randf_range(-2, 2), 4.5, randf_range(-2, 2)))
	dientes.visible = false
	Sonido.efecto("romper", -4.0, 1.5)
