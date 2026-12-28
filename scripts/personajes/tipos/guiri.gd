class_name EnemigoGuiri
extends Enemigo
## El Guiri ([DOC] Playa): está quemado por el sol. Si le pegan, grita y se
## enfada más: cada golpe que le entra le hace pegar más fuerte y descansar
## menos entre ataques, hasta un máximo. Los avisos no se acortan (sigue siendo
## justo esquivarle).

var enfado := 0


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	var acerto := super(cantidad, desde, tipo_golpe)
	if acerto and vida > 0.0:
		_gritar()
	return acerto


func _gritar() -> void:
	var antes := enfado
	enfado = mini(enfado + 1, Numeros.i("guiri", "enfado_maximo"))
	cuerpo.destellar(0.8)
	cuerpo.aplastar(-1.5)
	Sonido.efecto("no", -2.0, 1.35)
	if pelea and pelea.hud and enfado > antes:
		pelea.hud.bocadillos.decir(cuerpo, tr("GUIRI_GRITA_%d" % enfado), 0.9)
	# Más rojo cuanto más enfadado.
	cuerpo.brillo(0.15 * enfado, Color(1.0, 0.2, 0.1))


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque:
		ataque.dano *= 1.0 + Numeros.f("guiri", "dano_por_enfado") * enfado


func _fin_ataque() -> void:
	super()
	descanso *= maxf(1.0 - Numeros.f("guiri", "descanso_menos_por_enfado") * enfado, 0.2)
