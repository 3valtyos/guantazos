class_name EnemigoBaston
extends EnemigoSenal
## El del Bastón ([DOC] Jubilados, propuesta): pega con el bastón y llega más
## lejos que nadie. Pelea como el de la Señal, con su alcance en [baston].


func _al_crear() -> void:
	seccion = "baston"
	senal = cuerpo.sostener(ModelosObjetos.jubilados("baston"), "d", Vector3(0, -0.06, 0), Vector3(-90, 0, 0))


func _al_acertar(_a: Ataque) -> void:
	Sonido.efecto("golpe_objeto", -3.0, 1.4)
