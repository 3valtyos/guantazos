class_name Poses
extends RefCounted
## Biblioteca de poses (grados). Cada pose es {articulación: Vector3}.
## Convenciones: el personaje mira a -Z y su derecha es +X.
##  - hombro.x > 0 adelanta el brazo; hombro_d.z > 0 lo abre hacia fuera.
##  - codo.x > 0 dobla el antebrazo hacia delante.
##  - torso.x < 0 inclina hacia delante; torso.y > 0 gira el pecho a su izquierda.
##  - cabeza.x > 0 mira hacia arriba.
##  - «cadera_pos» y «raiz_pos» van en metros; «raiz_rot» en grados.

const ARTICULACIONES := ["cadera", "torso", "cabeza", "hombro_d", "codo_d", "mano_d",
	"hombro_i", "codo_i", "mano_i", "pierna_d", "rodilla_d", "pierna_i", "rodilla_i",
	"cadera_pos", "raiz_rot", "raiz_pos"]


static func reposo() -> Dictionary:
	return {"hombro_d": Vector3(0, 0, 6), "hombro_i": Vector3(0, 0, -6), "codo_d": Vector3(8, 0, 0), "codo_i": Vector3(8, 0, 0)}


static func guardia() -> Dictionary:
	return {
		"torso": Vector3(-7, 8, 0), "cabeza": Vector3(-4, -6, 0),
		"hombro_d": Vector3(42, 10, -14), "codo_d": Vector3(118, 0, 0), "mano_d": Vector3(-25, 0, 0),
		"hombro_i": Vector3(52, -10, 12), "codo_i": Vector3(105, 0, 0), "mano_i": Vector3(-20, 0, 0),
		"pierna_d": Vector3(-12, 0, 4), "rodilla_d": Vector3(-14, 0, 0),
		"pierna_i": Vector3(14, 0, -3), "rodilla_i": Vector3(-10, 0, 0),
		"cadera_pos": Vector3(0, -0.04, 0),
	}


## Aviso del golpe: el gesto que se ve venir. lado: "derecha", "izquierda", "alto", "bajo".
static func aviso(lado: String) -> Dictionary:
	match lado:
		"derecha":
			return mezclar(guardia(), {
				"torso": Vector3(4, -38, -6), "cabeza": Vector3(-4, 30, 0),
				"hombro_d": Vector3(18, -20, 62), "codo_d": Vector3(105, 0, 0), "mano_d": Vector3(-10, 0, 0),
				"pierna_d": Vector3(-18, 0, 6), "rodilla_d": Vector3(-28, 0, 0),
				"cadera_pos": Vector3(0.04, -0.08, 0.05),
			})
		"izquierda":
			return espejo(aviso("derecha"))
		"alto":
			return mezclar(guardia(), {
				"torso": Vector3(14, -14, 0), "cabeza": Vector3(-8, 10, 0),
				"hombro_d": Vector3(172, 0, 18), "codo_d": Vector3(78, 0, 0), "mano_d": Vector3(10, 0, 0),
				"cadera_pos": Vector3(0, 0.05, 0.04), "pierna_i": Vector3(4, 0, 0),
			})
		"bajo":
			return mezclar(guardia(), {
				"torso": Vector3(-26, -24, 0), "cabeza": Vector3(16, 20, 0),
				"hombro_d": Vector3(-34, 0, 22), "codo_d": Vector3(62, 0, 0),
				"pierna_d": Vector3(-30, 0, 6), "rodilla_d": Vector3(-55, 0, 0),
				"pierna_i": Vector3(30, 0, -4), "rodilla_i": Vector3(-50, 0, 0),
				"cadera_pos": Vector3(0, -0.2, 0.06),
			})
	return guardia()


## El golpe ya lanzado (brazo estirado hacia el jugador).
static func golpe(lado: String) -> Dictionary:
	match lado:
		"derecha":
			return mezclar(guardia(), {
				"torso": Vector3(-14, 42, 4), "cabeza": Vector3(-4, -20, 0),
				"hombro_d": Vector3(92, 18, -22), "codo_d": Vector3(8, 0, 0), "mano_d": Vector3(0, 0, 0),
				"pierna_d": Vector3(-24, 0, 2), "rodilla_d": Vector3(-6, 0, 0),
				"pierna_i": Vector3(22, 0, 0), "rodilla_i": Vector3(-22, 0, 0),
				"cadera_pos": Vector3(-0.02, -0.08, -0.34),
			})
		"izquierda":
			return espejo(golpe("derecha"))
		"alto":
			return mezclar(guardia(), {
				"torso": Vector3(-30, 18, 0), "cabeza": Vector3(14, -8, 0),
				"hombro_d": Vector3(104, 6, -12), "codo_d": Vector3(4, 0, 0),
				"pierna_i": Vector3(30, 0, 0), "rodilla_i": Vector3(-30, 0, 0),
				"cadera_pos": Vector3(0, -0.08, -0.36),
			})
		"bajo":
			return mezclar(guardia(), {
				"torso": Vector3(-6, 30, 0), "cabeza": Vector3(0, -14, 0),
				"hombro_d": Vector3(58, 10, -14), "codo_d": Vector3(72, 0, 0), "mano_d": Vector3(-30, 0, 0),
				"cadera_pos": Vector3(0, -0.08, -0.32), "pierna_i": Vector3(24, 0, 0), "rodilla_i": Vector3(-26, 0, 0),
			})
	return guardia()


static func aturdido() -> Dictionary:
	return {
		"torso": Vector3(-14, 0, 6), "cabeza": Vector3(-22, 8, 14),
		"hombro_d": Vector3(10, 0, 14), "codo_d": Vector3(25, 0, 0),
		"hombro_i": Vector3(14, 0, -10), "codo_i": Vector3(30, 0, 0),
		"pierna_d": Vector3(-6, 0, 6), "pierna_i": Vector3(8, 0, -6), "rodilla_i": Vector3(-14, 0, 0),
		"cadera_pos": Vector3(0, -0.05, 0),
	}


static func ko() -> Dictionary:
	return {
		"raiz_rot": Vector3(86, 0, 0), "raiz_pos": Vector3(0, 0.12, 0),
		"cabeza": Vector3(12, 0, 22), "torso": Vector3(6, 0, 0),
		"hombro_d": Vector3(150, 0, 70), "codo_d": Vector3(30, 0, 0),
		"hombro_i": Vector3(170, 0, -55), "codo_i": Vector3(50, 0, 0),
		"pierna_d": Vector3(12, 0, 14), "rodilla_d": Vector3(-30, 0, 0),
		"pierna_i": Vector3(4, 0, -10), "rodilla_i": Vector3(-8, 0, 0),
	}


## Rodilla en el suelo, cabeza gacha y una mano en la rodilla: el maestro
## vencido antes de caer.
static func rodilla() -> Dictionary:
	return {
		"cadera_pos": Vector3(0, -0.38, 0.05), "torso": Vector3(-24, 0, 4), "cabeza": Vector3(-32, 0, 6),
		"pierna_d": Vector3(84, 0, 4), "rodilla_d": Vector3(-88, 0, 0),
		"pierna_i": Vector3(-8, 0, -4), "rodilla_i": Vector3(-92, 0, 0),
		"hombro_d": Vector3(48, 0, 8), "codo_d": Vector3(36, 0, 0),
		"hombro_i": Vector3(6, 0, -12), "codo_i": Vector3(14, 0, 0),
	}


static func sentado_dormido() -> Dictionary:
	return {
		"cadera_pos": Vector3(0, -0.36, 0.1), "torso": Vector3(-26, 0, 10), "cabeza": Vector3(-30, 0, 24),
		"pierna_d": Vector3(88, 0, 6), "rodilla_d": Vector3(-84, 0, 0),
		"pierna_i": Vector3(80, 0, -10), "rodilla_i": Vector3(-76, 0, 0),
		"hombro_d": Vector3(18, 0, 10), "codo_d": Vector3(50, 0, 0),
		"hombro_i": Vector3(14, 0, -10), "codo_i": Vector3(60, 0, 0),
	}


static func empujar() -> Dictionary:
	return mezclar(guardia(), {
		"torso": Vector3(-18, 0, 0), "hombro_d": Vector3(88, 0, -8), "codo_d": Vector3(10, 0, 0),
		"hombro_i": Vector3(88, 0, 8), "codo_i": Vector3(10, 0, 0), "mano_d": Vector3(-60, 0, 0), "mano_i": Vector3(-60, 0, 0),
		"cadera_pos": Vector3(0, -0.06, -0.15), "pierna_i": Vector3(30, 0, 0), "rodilla_i": Vector3(-24, 0, 0),
	})


static func brazos_abiertos() -> Dictionary:
	return mezclar(guardia(), {
		"torso": Vector3(6, 0, 0), "cabeza": Vector3(4, 0, 0),
		"hombro_d": Vector3(58, -10, 75), "codo_d": Vector3(25, 0, 0),
		"hombro_i": Vector3(58, 10, -75), "codo_i": Vector3(25, 0, 0),
	})


static func abrazar() -> Dictionary:
	return mezclar(guardia(), {
		"torso": Vector3(-16, 0, 0), "cabeza": Vector3(-10, 0, 0),
		"hombro_d": Vector3(84, 0, -30), "codo_d": Vector3(70, 0, 0),
		"hombro_i": Vector3(84, 0, 30), "codo_i": Vector3(70, 0, 0),
		"cadera_pos": Vector3(0, -0.04, -0.1),
	})


static func cubierto() -> Dictionary:
	return mezclar(guardia(), {
		"torso": Vector3(-10, 0, 0), "cabeza": Vector3(-14, 0, 0),
		"hombro_d": Vector3(60, 0, -24), "codo_d": Vector3(140, 0, 0), "mano_d": Vector3(-40, 0, 0),
		"hombro_i": Vector3(60, 0, 24), "codo_i": Vector3(140, 0, 0), "mano_i": Vector3(-40, 0, 0),
	})


## El camarero sujeta la bandeja en vertical con las dos manos, como un escudo.
static func con_bandeja() -> Dictionary:
	return mezclar(guardia(), {
		"torso": Vector3(-6, 0, 0), "cabeza": Vector3(-8, 0, 0),
		"hombro_d": Vector3(62, 0, -6), "codo_d": Vector3(52, 0, 0), "mano_d": Vector3(-10, 0, 0),
		"hombro_i": Vector3(62, 0, 6), "codo_i": Vector3(52, 0, 0), "mano_i": Vector3(-10, 0, 0),
	})


static func reirse() -> Dictionary:
	return {
		"torso": Vector3(14, 0, 0), "cabeza": Vector3(26, 0, 0),
		"hombro_d": Vector3(30, 0, -14), "codo_d": Vector3(96, 0, 0),
		"hombro_i": Vector3(30, 0, 14), "codo_i": Vector3(96, 0, 0),
		"pierna_d": Vector3(0, 0, 6), "pierna_i": Vector3(0, 0, -6),
	}


static func mano_a_la_espalda() -> Dictionary:
	return mezclar(guardia(), {
		"torso": Vector3(8, -30, 0), "cabeza": Vector3(-6, 26, 0),
		"hombro_d": Vector3(-58, 0, 26), "codo_d": Vector3(96, 0, 0), "mano_d": Vector3(0, 0, 0),
	})


static func animar_publico() -> Dictionary:
	return {"hombro_d": Vector3(160, 0, 20), "codo_d": Vector3(20, 0, 0), "hombro_i": Vector3(150, 0, -25), "codo_i": Vector3(30, 0, 0)}


static func patada_puerta() -> Dictionary:
	return mezclar(guardia(), {"pierna_d": Vector3(95, 0, 0), "rodilla_d": Vector3(-6, 0, 0), "torso": Vector3(14, 0, 0), "cadera_pos": Vector3(0, 0, 0.1)})


static func lanzar() -> Dictionary:
	return mezclar(guardia(), {"torso": Vector3(-10, 30, 0), "hombro_d": Vector3(110, 0, -10), "codo_d": Vector3(10, 0, 0), "mano_d": Vector3(-20, 0, 0)})


## Don Álvaro se sacude el polvo del traje (es su momento indefenso).
static func limpiarse() -> Dictionary:
	return {
		"torso": Vector3(-12, 18, 0), "cabeza": Vector3(-24, 14, 0),
		"hombro_d": Vector3(58, -40, -10), "codo_d": Vector3(112, 0, 0), "mano_d": Vector3(-30, 0, 0),
		"hombro_i": Vector3(14, 0, -18), "codo_i": Vector3(20, 0, 0),
	}


## Clavado en el suelo por el Clavo: hundido, con las rodillas dobladas.
static func clavado() -> Dictionary:
	return {
		"torso": Vector3(-8, 0, 0), "cabeza": Vector3(-14, 0, 0),
		"hombro_d": Vector3(-10, 0, 40), "codo_d": Vector3(30, 0, 0),
		"hombro_i": Vector3(-10, 0, -40), "codo_i": Vector3(30, 0, 0),
		"pierna_d": Vector3(30, 0, 10), "rodilla_d": Vector3(-60, 0, 0),
		"pierna_i": Vector3(30, 0, -10), "rodilla_i": Vector3(-60, 0, 0),
		"cadera_pos": Vector3(0, -0.45, 0),
	}


## Embestida con la cabeza (El del Casco): agachado y lanzado hacia delante.
static func embestida(cargando: bool) -> Dictionary:
	if cargando:
		return mezclar(guardia(), {"torso": Vector3(-40, 0, 0), "cabeza": Vector3(-10, 0, 0), "cadera_pos": Vector3(0, -0.2, 0.15),
			"pierna_d": Vector3(-30, 0, 4), "rodilla_d": Vector3(-50, 0, 0), "hombro_d": Vector3(-30, 0, 30), "hombro_i": Vector3(-30, 0, -30)})
	return mezclar(guardia(), {"torso": Vector3(-62, 0, 0), "cabeza": Vector3(-30, 0, 0), "cadera_pos": Vector3(0, -0.12, -0.35),
		"hombro_d": Vector3(-50, 0, 30), "hombro_i": Vector3(-50, 0, -30), "pierna_i": Vector3(40, 0, 0), "pierna_d": Vector3(-30, 0, 0)})


## Golpe de arriba abajo con las dos manos (martillo, pala, señal).
static func mazazo(arriba: bool) -> Dictionary:
	if arriba:
		return mezclar(guardia(), {"torso": Vector3(18, 0, 0), "cabeza": Vector3(-10, 0, 0),
			"hombro_d": Vector3(175, 0, 10), "codo_d": Vector3(60, 0, 0), "hombro_i": Vector3(170, 0, -10), "codo_i": Vector3(60, 0, 0)})
	return mezclar(guardia(), {"torso": Vector3(-34, 0, 0), "cabeza": Vector3(-14, 0, 0), "cadera_pos": Vector3(0, -0.1, -0.12),
		"hombro_d": Vector3(80, 0, 10), "codo_d": Vector3(10, 0, 0), "hombro_i": Vector3(80, 0, -10), "codo_i": Vector3(10, 0, 0)})


## Brazo atrás para lanzar algo por arriba (ladrillo, bola de helado).
static func tirar(atras: bool) -> Dictionary:
	if atras:
		return mezclar(guardia(), {"torso": Vector3(6, -30, 0), "hombro_d": Vector3(150, 0, 40), "codo_d": Vector3(110, 0, 0)})
	return mezclar(guardia(), {"torso": Vector3(-14, 25, 0), "hombro_d": Vector3(95, 0, -5), "codo_d": Vector3(5, 0, 0)})


## Enterrado en la arena: solo asoma la cabeza (el cuerpo va bajo el suelo).
static func enterrado() -> Dictionary:
	return {"hombro_d": Vector3(0, 0, 4), "hombro_i": Vector3(0, 0, -4), "cabeza": Vector3(6, 0, 0)}


# ---------------------------------------------------------------------
static func mezclar(base: Dictionary, cambios: Dictionary) -> Dictionary:
	var r := base.duplicate()
	for k in cambios:
		r[k] = cambios[k]
	return r


## Refleja una pose de izquierda a derecha.
static func espejo(p: Dictionary) -> Dictionary:
	var r := {}
	for k: String in p:
		var v: Vector3 = p[k]
		var dest := k
		if k.ends_with("_d"):
			dest = k.substr(0, k.length() - 2) + "_i"
		elif k.ends_with("_i"):
			dest = k.substr(0, k.length() - 2) + "_d"
		if k.ends_with("_pos"):
			r[dest] = Vector3(-v.x, v.y, v.z)
		else:
			r[dest] = Vector3(v.x, -v.y, -v.z)
	return r
