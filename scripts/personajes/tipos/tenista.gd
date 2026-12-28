class_name EnemigoTenista
extends EnemigoMartillo
## El Tenista ([DOC] Cayetano): pega con la raqueta. Pelea como el del
## Martillo: a veces suelta un raquetazo de arriba, como un saque, que se
## esquiva con S. Números en [tenista].


func _al_crear() -> void:
	seccion = "tenista"
	martillo = cuerpo.sostener(ModelosObjetos.cayetano("raqueta"), "d", Vector3(0, -0.1, -0.02), Vector3(-90, 0, 0))


func _al_acertar(a: Ataque) -> void:
	Sonido.efecto("golpe_objeto", -3.0, 1.5)
	if a.lado == "alto":
		jugador.camara.temblor(0.2)
