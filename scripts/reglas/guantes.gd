class_name Guantes
extends RefCounted
## Efecto de cada par de guantes. Cada mano puede llevar uno distinto.
## Los números están en numeros.cfg, sección [guantes].

const LISTA := ["campeon", "cristal", "dorado_cristal", "hormigon", "dorado_hormigon", "garfio", "dorado_garfio",
	"portero", "dorado_portero", "lana", "dorado_lana", "cuernos", "dorado_cuernos", "trueno", "dorado_trueno",
	"cadenas", "dorado_cadenas", "campeon_2"]


static func multiplicador_dano(id: String) -> float:
	match id:
		"cristal", "dorado_cristal":
			return Numeros.f("guantes", "cristal_multiplicador_dano")
		"hormigon", "dorado_hormigon":
			return Numeros.f("guantes", "hormigon_multiplicador_dano")
		"garfio", "dorado_garfio":
			return Numeros.f("guantes", "garfio_multiplicador_dano")
		"portero", "dorado_portero":
			return Numeros.f("guantes", "portero_multiplicador_dano")
		"lana", "dorado_lana":
			return Numeros.f("guantes", "lana_multiplicador_dano")
		"cuernos", "dorado_cuernos":
			return Numeros.f("guantes", "cuernos_multiplicador_dano")
		"trueno", "dorado_trueno":
			return Numeros.f("guantes", "trueno_multiplicador_dano")
		"cadenas", "dorado_cadenas":
			return Numeros.f("guantes", "cadenas_multiplicador_dano")
		"campeon_2":
			return Numeros.f("guantes_2", "dano_rojo") if luz_2() == "rojo" else Numeros.f("guantes", "campeon_multiplicador_dano")
	return Numeros.f("guantes", "campeon_multiplicador_dano")


## Guantes del campeón 2.0 ([DOC]): luces gamer que cambian cada 5 segundos.
## Roja: más daño. Azul: recarga más concentración. Verde: recarga más
## energía. La misma luz para todos (también las del campeón).
static func luz_2() -> String:
	var paso := maxf(Numeros.f("guantes_2", "segundos_luz"), 0.5)
	return ["rojo", "azul", "verde"][int(Time.get_ticks_msec() / 1000.0 / paso) % 3]


static func color_luz_2(luz: String) -> Color:
	match luz:
		"rojo":
			return Color(1.0, 0.15, 0.2)
		"azul":
			return Color(0.2, 0.5, 1.0)
	return Color(0.2, 1.0, 0.35)


static func lleva_2() -> bool:
	return "campeon_2" in (Partida.d.guantes as Dictionary).values()


## Multiplicador de la recarga de concentración (luz azul) o de energía
## (luz verde) si se llevan los 2.0 en alguna mano.
static func recarga_2(que: String) -> float:
	if not lleva_2():
		return 1.0
	if que == "concentracion" and luz_2() == "azul":
		return Numeros.f("guantes_2", "recarga_azul")
	if que == "energia" and luz_2() == "verde":
		return Numeros.f("guantes_2", "recarga_verde")
	return 1.0


## Velocidad del puñetazo (1 = normal). Los de hormigón pesan: van a la mitad.
static func velocidad(id: String) -> float:
	if id in ["hormigon", "dorado_hormigon"]:
		return Numeros.f("guantes", "hormigon_velocidad_punetazo")
	if id in ["cadenas", "dorado_cadenas"]:
		return Numeros.f("guantes", "cadenas_velocidad_punetazo")
	return 1.0


## Hasta dónde llega el puñetazo. Los de cadenas (Fantasma) llegan lejos: el
## puño sale atado a su cadena.
static func alcance(id: String) -> float:
	if id in ["cadenas", "dorado_cadenas"]:
		return Numeros.f("guantes", "cadenas_alcance")
	return Numeros.f("punetazo", "alcance")


static func cadenas(id: String) -> bool:
	return id in ["cadenas", "dorado_cadenas"]


## Lo que tarda la mano en volver a estar lista tras el golpe (1 = normal).
## Los de portero tardan más en recargarse ([DOC]).
static func factor_recarga(id: String) -> float:
	if id in ["portero", "dorado_portero"]:
		return Numeros.f("guantes", "portero_factor_recarga")
	return 1.0


## Guantes de lana: cada cuántos golpes de una mano se ata al rival (0 = nunca).
static func golpes_para_atar(id: String) -> int:
	if id in ["lana", "dorado_lana"]:
		return Numeros.i("guantes", "lana_golpes_para_atar")
	return 0


## Los de cuernos lanzan al matón por los aires (y a veces se clavan).
static func cuernos(id: String) -> bool:
	return id in ["cuernos", "dorado_cuernos"]


## Los martillo (Superhéroes) salen volando al pegar y vuelven a la mano.
static func vuela(id: String) -> bool:
	return id in ["trueno", "dorado_trueno"]


## Los de portero dan tortazos con la mano abierta en vez de puñetazos.
static func tortazo(id: String) -> bool:
	return id in ["portero", "dorado_portero"]


## Los de garfio enganchan de lejos y acercan al matón (0 = no enganchan).
static func alcance_gancho(id: String) -> float:
	if id in ["garfio", "dorado_garfio"]:
		return Numeros.f("guantes", "garfio_alcance")
	return 0.0


## Segundos que la mano tarda en soltarse tras acertar (los de garfio).
static func segundos_soltar(id: String) -> float:
	if id in ["garfio", "dorado_garfio"]:
		return Numeros.f("guantes", "garfio_segundos_soltar")
	if id in ["portero", "dorado_portero"]:
		return Numeros.f("guantes", "portero_segundos_pegado")
	return 0.0


## Los de cristal se agrietan y se rompen tras X golpes acertados.
static func golpes_para_romperse(id: String) -> int:
	if id in ["cristal", "dorado_cristal"]:
		return Numeros.i("guantes", "cristal_golpes_para_romperse")
	return 0


## Clave de texto con el nombre del par.
static func clave_nombre(id: String) -> String:
	return "GUANTES_" + id.to_upper()


## Estilo visual con las grietas según los golpes dados (0..3).
static func estilo(id: String, golpes: int) -> String:
	if id == "campeon_2":
		return "campeon_2_" + luz_2()
	var limite := golpes_para_romperse(id)
	if limite <= 0:
		return id
	var fase := clampi(int(floor(float(golpes) / float(limite) * 4.0)), 0, 3)
	return id if fase == 0 else "%s%d" % [id, fase]
