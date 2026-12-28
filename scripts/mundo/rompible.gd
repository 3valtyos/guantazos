class_name Rompible
extends StaticBody3D
## Basura y otros objetos que se rompen a puñetazos y sueltan dinero y
## comida. Los especiales, escondidos, dan comida muy buena y mucho dinero.

signal roto(r: Rompible)

var id := ""
var especial := false
var radio_golpe := 0.35
var golpes := 0
var _modelo: MeshInstance3D
var _brillo: CPUParticles3D
var _roto := false
var _resorte := 0.0
var _vel := 0.0


func _ready() -> void:
	add_to_group("golpeable")
	collision_layer = 1
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.8, 0.9, 0.8)
	f.shape = b
	f.position.y = 0.45
	add_child(f)
	var semilla := hash(id)
	var malla: Mesh
	if especial:
		malla = ModelosObjetos.caja_escondida()
	elif semilla % 3 == 0:
		malla = ModelosObjetos.caja_carton(semilla)
	else:
		malla = ModelosObjetos.bolsa_basura(semilla)
	_modelo = Materiales.malla_con(malla, Materiales.personaje())
	_modelo.rotation.y = float(semilla % 628) / 100.0
	add_child(_modelo)
	if especial:
		_brillo = CPUParticles3D.new()
		_brillo.amount = 10
		_brillo.lifetime = 1.4
		_brillo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_brillo.emission_box_extents = Vector3(0.5, 0.4, 0.4)
		_brillo.direction = Vector3.UP
		_brillo.gravity = Vector3(0, 0.6, 0)
		_brillo.initial_velocity_min = 0.1
		_brillo.initial_velocity_max = 0.3
		_brillo.scale_amount_min = 0.05
		_brillo.scale_amount_max = 0.09
		_brillo.mesh = ModelosObjetos.cubito(Color(1.0, 0.85, 0.3))
		_brillo.position.y = 0.5
		add_child(_brillo)


func se_puede_golpear() -> bool:
	return not _roto


func recibir_golpe(_cantidad: float, desde: Node3D, _tipo: String = "normal") -> bool:
	if _roto:
		return false
	golpes += 1
	_vel += 9.0
	Efectos.basura(get_parent(), global_position + Vector3(0, 0.5, 0))
	Sonido.efecto("golpe_objeto", -3.0)
	if golpes >= Numeros.i("objetos", "golpes_para_romper"):
		_romper(desde)
	return true


func _romper(desde: Node3D) -> void:
	_roto = true
	collision_layer = 0
	Sonido.efecto("romper", 0.0)
	Efectos.basura(get_parent(), global_position + Vector3(0, 0.4, 0))
	Efectos.polvo(get_parent(), global_position, 12)
	var monedas := 0
	var comida := ""
	if especial:
		monedas = Numeros.i("objetos", "escondido_monedas")
		comida = "muy_buena"
	else:
		monedas = randi_range(0, Numeros.i("objetos", "basura_monedas_maximas"))
		if randf() < Numeros.f("objetos", "basura_probabilidad_comida"):
			comida = "mala"
	if monedas > 0:
		Partida.anadir_dinero(monedas)
		if desde:
			Efectos.monedas(get_parent(), global_position + Vector3(0, 0.5, 0), desde, monedas)
	if comida != "":
		ComidaSuelo.soltar(get_parent(), global_position + Vector3(0.3, 0, 0.3), comida)
	roto.emit(self)
	var tw := create_tween()
	tw.tween_property(_modelo, "scale", Vector3(1.4, 0.2, 1.4), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_modelo, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	var pasos := ceili(delta * 120.0)  # pasos cortos: estable con pocos fps
	var h := delta / maxf(pasos, 1)
	for _i in pasos:
		_vel += (-_resorte * 260.0 - _vel * 14.0) * h
		_resorte += _vel * h
	if _modelo and not _roto:
		_modelo.scale = Vector3(1.0 + _resorte * 0.12, 1.0 - _resorte * 0.2, 1.0 + _resorte * 0.12)
