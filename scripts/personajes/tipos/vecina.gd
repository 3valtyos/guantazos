class_name EnemigoVecina
extends Enemigo
## La Vecina del Quinto ([DOC] Fantasma): murió hace años y sigue quejándose
## del ruido. Su grito («¡SILENCIO!») empuja al jugador 3 m y le hace 6 de
## daño. Avisa cogiendo aire con las manos en la boca; se esquiva como un
## golpe (su tecla o apartándose del cono). Cuando no grita, da un
## zapatillazo normal. Números en [vecina].

var gritos := 0  ## estadísticas (pruebas)
var empujados := 0
var ultimo_empuje := 0.0  ## metros que movió al jugador el último grito (pruebas)
var empuje_libre := 0.0  ## el mayor empujón sin llegar al borde del corro (pruebas)
var _grita := false


func _acercarse(delta: float, dist: float) -> void:
	if not tiene_turno:
		cambiar("rondar")
		return
	if t_estado <= delta:
		_grita = randf() < Numeros.f("vecina", "prob_grito")
	var lejos := Numeros.f("vecina", "alcance_grito") - 1.0
	if _grita and not detras_del_jugador():
		if dist > lejos:
			_ir_hacia(jugador.global_position, Numeros.f("enemigos", "velocidad"), delta)
			return
		_frenar(delta)
		combo_restante = 0
		_preparar_golpe("izquierda" if randf() < 0.5 else "derecha", "grito", Numeros.f("vecina", "factor_aviso_grito"))
		_grita = false
		return
	_acercarse_cuerpo(delta, dist)


func _pose_aviso(lado: String, especial: String) -> Dictionary:
	if especial != "grito":
		return super(lado, especial)
	# Coge aire: echa el cuerpo atrás con las manos en la boca.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(14, 0, 0), "cabeza": Vector3(-12, 0, 0),
		"hombro_d": Vector3(140, 0, -30), "codo_d": Vector3(120, 0, 0), "hombro_i": Vector3(140, 0, 30), "codo_i": Vector3(120, 0, 0)})


func _pose_golpe(lado: String, especial: String) -> Dictionary:
	if especial != "grito":
		return super(lado, especial)
	# Se inclina hacia delante con los brazos atrás y la boca abierta.
	return Poses.mezclar(Poses.guardia(), {"torso": Vector3(-24, 0, 0), "cabeza": Vector3(8, 0, 0),
		"hombro_d": Vector3(-40, 0, 30), "codo_d": Vector3(10, 0, 0), "hombro_i": Vector3(-40, 0, -30), "codo_i": Vector3(10, 0, 0)})


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	super(lado, especial, factor_aviso, amago)
	if ataque and especial == "grito":
		ataque.dano = Dificultad.dano_recibido(Numeros.f("vecina", "dano_grito"))


func _lanzar_golpe() -> void:
	super()
	if ataque == null or ataque.especial != "grito":
		return
	gritos += 1
	Sonido.efecto("grito_vecina", 0.0, randf_range(0.95, 1.08))
	if pelea and pelea.hud:
		pelea.hud.bocadillos.decir(self, tr("VECINA_SILENCIO"), 1.2)
	_ondas()


## El grito se ve: tres arcos de aire que salen de la boca (como en un
## tebeo; no es magia).
func _ondas() -> void:
	var boca := cuerpo.pos_cabeza() + Vector3(0, 0.0, 0)
	var adelante := -global_basis.z
	for k in 3:
		var arco := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.28
		t.outer_radius = 0.34
		arco.mesh = t
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color(1, 1, 1, 0.7)
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		arco.material_override = mt
		get_parent().add_child(arco)
		arco.global_position = boca
		arco.look_at(boca + Vector3.UP, adelante)
		arco.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		var tw := arco.create_tween()
		tw.tween_interval(k * 0.08)
		tw.tween_property(arco, "global_position", boca + adelante * Numeros.f("vecina", "alcance_grito"), 0.35)
		tw.parallel().tween_property(arco, "scale", Vector3.ONE * 3.5, 0.35)
		tw.parallel().tween_property(mt, "albedo_color:a", 0.0, 0.35)
		tw.tween_callback(arco.queue_free)


func golpe_acierta(a: Ataque) -> bool:
	if a.especial != "grito":
		return super(a)
	if a.resuelto != "":
		return a.resuelto == "fallado"
	if jugador.r.vida <= 0.0:
		return false
	var off := jugador.global_position - global_position
	off.y = 0
	if off.length() > Numeros.f("vecina", "alcance_grito"):
		return false
	# Un cono delante de ella: apartarse a un lado lo esquiva.
	var adelante := -global_basis.z
	adelante.y = 0
	return rad_to_deg(adelante.normalized().angle_to(off.normalized())) < Numeros.f("vecina", "cono_grito")


func _al_acertar(a: Ataque) -> void:
	if a.especial == "grito":
		empujados += 1
		var antes := jugador.global_position
		jugador.empujar_metros(global_position, Numeros.f("vecina", "empuje_grito"))
		get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
			if is_instance_valid(self) and is_instance_valid(jugador):
				ultimo_empuje = Vector2(jugador.global_position.x - antes.x, jugador.global_position.z - antes.z).length()
				var borde := pelea != null and Vector2(jugador.global_position.x - pelea.centro.x, jugador.global_position.z - pelea.centro.z).length() > pelea.radio - 0.6
				if not borde:
					empuje_libre = maxf(empuje_libre, ultimo_empuje))
