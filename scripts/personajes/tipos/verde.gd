class_name EnemigoVerde
extends EnemigoMartillo
## El grandote verde ([DOC] Superhéroes, diseño propio): sin camiseta y muy
## fuerte. Su ataque es el golpe fuerte: junta los dos puños por encima de la
## cabeza y los deja caer (como el martillazo, se esquiva con S). Lo carga
## más que un golpe normal y hace casi el doble de daño. Números en [verde].

var golpes_fuertes := 0  ## estadísticas (pruebas)


func _al_crear() -> void:
	seccion = "verde"
	# Sin martillo: pega con los puños.


func _preparar_golpe(lado: String, especial: String = "", factor_aviso: float = 1.0, amago: bool = false) -> void:
	var fuerte := lado == "alto" and especial == "" and not amago
	super(lado, especial, factor_aviso * (Numeros.f("verde", "factor_aviso_fuerte") if fuerte else 1.0), amago)
	if fuerte and ataque:
		ataque.dano *= Numeros.f("verde", "dano_fuerte")
		golpes_fuertes += 1
		cuerpo.aplastar(-2.0)


func _al_acertar(a: Ataque) -> void:
	if a.lado == "alto":
		Sonido.efecto("golpe_fuerte", -1.0, 0.7)
		jugador.camara.temblor(0.4)


func _al_fallar(a: Ataque) -> void:
	super(a)
	if a.lado == "alto" and a.resuelto == "esquivado":
		jugador.camara.temblor(0.2)
