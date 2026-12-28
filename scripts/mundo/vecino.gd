class_name Vecino
extends Node3D
## Vecino del barrio que reacciona a la fama del jugador: al principio se
## ríe de él y después lo respeta. Las frases son provisionales.

const FRASES := {
	"inicio": ["VECINO_RISA_1", "VECINO_RISA_2", "VECINO_RISA_3"],
	"mitad": ["VECINO_DUDA_1", "VECINO_DUDA_2", "VECINO_DUDA_3"],
	"final": ["VECINO_RESPETO_1", "VECINO_RESPETO_2", "VECINO_RESPETO_3"],
}

var cuerpo: Cuerpo
var semilla := 0
var jugador: Node3D
var hud: Hud
var _espera := 0.0
var _mirando := false
var _yaw_base := 0.0


func _ready() -> void:
	cuerpo = Cuerpo.new()
	add_child(cuerpo)
	cuerpo.construir(Aspectos.vecino(semilla))
	cuerpo.respirar = 1.0 + float(semilla % 5) * 0.1
	cuerpo.pose(Poses.reposo(), 0.0)
	_yaw_base = rotation.y


func _process(delta: float) -> void:
	_espera = maxf(_espera - delta, 0.0)
	if jugador == null or not is_instance_valid(jugador):
		return
	var off := jugador.global_position - global_position
	off.y = 0
	var cerca := off.length() < 4.0
	var objetivo := atan2(-off.x, -off.z) if cerca else _yaw_base  # los modelos miran hacia -Z
	rotation.y = lerp_angle(rotation.y, objetivo, 1.0 - exp(-5.0 * delta))
	if cerca and not _mirando and _espera <= 0.0 and hud:
		var fase := Partida.fase_protagonista()
		var lista: Array = FRASES[fase]
		hud.bocadillos.decir(self, tr(lista[(semilla + randi()) % lista.size()]), 3.0, 2.15)
		match fase:
			"inicio":
				cuerpo.pose(Poses.reirse(), 0.25)
				cuerpo.risa = 1.0
			"final":
				cuerpo.pose(Poses.animar_publico(), 0.25)
			_:
				cuerpo.pose(Poses.reposo(), 0.25)
		_espera = 9.0
		get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
			if is_inside_tree():
				cuerpo.risa = 0.0
				cuerpo.pose(Poses.reposo(), 0.5))
	_mirando = cerca
