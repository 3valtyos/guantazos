class_name ParpadeoFarolas
extends Node3D
## Fantasma: las bombillas de las farolas parpadean ([DOC] «farolas que
## parpadean»). Tres grupos con su propio material: cada uno, de vez en
## cuando, tiembla un momento entre apagado y encendido.

const GRUPOS := 3
const ENCENDIDA := 2.4

var _mats: Array[StandardMaterial3D] = []
var _temblor: Array[float] = [0.0, 0.0, 0.0]


func montar(posiciones: Array) -> void:
	var caja := BoxMesh.new()
	caja.size = Vector3(0.36, 0.44, 0.36)
	for k in GRUPOS:
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(1.0, 0.9, 0.62)
		mt.emission_enabled = true
		mt.emission = Color(1.0, 0.85, 0.55)
		mt.emission_energy_multiplier = ENCENDIDA
		_mats.append(mt)
	var i := 0
	for p: Vector3 in posiciones:
		var mi := MeshInstance3D.new()
		mi.mesh = caja
		mi.material_override = _mats[i % GRUPOS]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = p
		add_child(mi)
		i += 1


func _process(delta: float) -> void:
	var prob := Numeros.f("barrio_fantasma", "parpadeo_farolas")
	for k in _mats.size():
		if _temblor[k] > 0.0:
			_temblor[k] -= delta
			var apagada := randf() < 0.5
			_mats[k].emission_energy_multiplier = 0.05 if apagada else ENCENDIDA
			_mats[k].albedo_color = Color(0.25, 0.23, 0.2) if apagada else Color(1.0, 0.9, 0.62)
			if _temblor[k] <= 0.0:
				_mats[k].emission_energy_multiplier = ENCENDIDA
				_mats[k].albedo_color = Color(1.0, 0.9, 0.62)
		elif randf() < prob * delta:
			_temblor[k] = randf_range(0.3, 0.9)
