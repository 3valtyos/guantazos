class_name Chiribitas
extends Node3D
## Estrellitas que giran sobre la cabeza de alguien aturdido o vencido.

var objetivo: Node3D
var altura := 0.0
var _estrellas: Array[MeshInstance3D] = []
var _t := 0.0


static func poner(padre: Node, sobre: Node3D, alto: float = 0.0) -> Chiribitas:
	var c := Chiribitas.new()
	c.objetivo = sobre
	c.altura = alto
	padre.add_child(c)
	return c


func _ready() -> void:
	for k in 4:
		var m := MeshInstance3D.new()
		m.mesh = ModelosObjetos.estrella()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = Color(1, 0.8, 0.2)
		mat.emission_energy_multiplier = 0.6
		m.material_override = mat
		add_child(m)
		_estrellas.append(m)
	scale = Vector3.ONE * 0.01
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(objetivo):
		global_position = objetivo.global_position + Vector3(0, altura, 0)
	for k in _estrellas.size():
		var a := _t * 4.0 + k * TAU / _estrellas.size()
		_estrellas[k].position = Vector3(cos(a) * 0.32, sin(_t * 7.0 + k) * 0.05, sin(a) * 0.32)
		_estrellas[k].rotation.y = _t * 6.0
		_estrellas[k].rotation.z = sin(_t * 5.0 + k) * 0.5


func quitar() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
