class_name ParteCasa
extends Node3D
## Un trozo de la Casa Encantada que se puede golpear ([DOC] Fantasma: «vale
## pegar a cualquier cosa»): un punto de pared, una puerta o una lámpara. El
## daño va a la vida de la Casa. Se golpea como un enemigo más (grupos
## "golpeable" y "objetivo_pelea").

var casa: EnemigoCasa
var radio_golpe := 0.8
var tipo := "pared"  ## pared, puerta, lampara
var lampara: Node3D  ## si es una lámpara: solo se le da cuando está abajo


func montar(c: EnemigoCasa, t: String) -> void:
	casa = c
	tipo = t
	add_to_group("golpeable")
	add_to_group("objetivo_pelea")


func se_puede_golpear() -> bool:
	if casa == null or not is_instance_valid(casa) or casa.estado == "ko" or casa.vida <= 0.0:
		return false
	if lampara:
		return casa.lampara_baja(lampara)
	return true


func recibir_golpe(cantidad: float, desde: Node3D, tipo_golpe: String = "normal") -> bool:
	if not se_puede_golpear():
		return false
	return casa.golpe_en_parte(self, cantidad, desde, tipo_golpe)
