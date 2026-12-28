class_name EnemigoDonaPaca
extends Enemigo
## Doña Paca, maestra de Jubilados ([DOC] capítulo 5 provisional): una abuela
## que pega con el bolso. Lo lleva lleno de caramelos y suelta algunos con
## cada bolsazo; los que quedan en el suelo curan un poco al recogerlos.
## Enseña la Lluvia de caramelos si pierde.

var bolso: MeshInstance3D


func _al_crear() -> void:
	bolso = cuerpo.sostener(ModelosObjetos.jubilados("bolso"), "d", Vector3(0, -0.08, 0), Vector3(0, 90, 0), 1.3)


func empezar_ataque() -> void:
	if randf() < Numeros.f("dona_paca", "prob_bolsazo"):
		combo_restante = 0
		_preparar_golpe("derecha" if randf() < 0.6 else "alto", "bolsazo")
	else:
		super()


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "bolsazo":
		return super(lado, especial)
	if lado == "alto":
		return Poses.mazazo(true)
	# El bolso atrás, bien cargado, para soltar el bolsazo de lado.
	return Poses.mezclar(Poses.aviso("derecha"), {"hombro_d": Vector3(10, -30, 80), "codo_d": Vector3(20, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "bolsazo":
		return super(lado, especial)
	if lado == "alto":
		return Poses.mazazo(false)
	return Poses.mezclar(Poses.golpe("derecha"), {"hombro_d": Vector3(80, 40, 10), "codo_d": Vector3(5, 0, 0)})


func _lanzar_golpe() -> void:
	super()
	if ataque and ataque.especial == "bolsazo":
		_soltar_caramelos()


func _al_acertar(a: Ataque) -> void:
	if a.especial == "bolsazo":
		Sonido.efecto("golpe_objeto", -2.0, 0.9)
		jugador.camara.temblor(0.3)


## Con cada bolsazo se le escapan unos caramelos del bolso.
func _soltar_caramelos() -> void:
	if pelea == null:
		return
	var desde := bolso.global_position if bolso else global_position + Vector3(0, 1.2, 0)
	Efectos.caramelos(get_parent(), desde, 10)
	for k in Numeros.i("dona_paca", "caramelos_por_bolsazo"):
		var a := randf() * TAU
		var p := jugador.global_position + Vector3(sin(a), 0, cos(a)) * randf_range(1.2, 2.4)
		Caramelo.soltar(pelea, desde, p)


func _al_morir(_t: String) -> void:
	if bolso:
		Efectos.lanzar_objeto(get_parent(), bolso.mesh, bolso.global_position, Vector3(randf_range(-2, 2), 4, randf_range(-2, 2)))
		bolso.visible = false
