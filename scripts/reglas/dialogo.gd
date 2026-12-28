class_name Dialogo
extends RefCounted
## Frases habladas antes de cada pelea. El texto sale de la traducción
## (FRASE_<id>) y la voz de voces/<idioma>/<id>_<voz>.(ogg|wav).
## Si falta el audio, sale solo el texto y el juego sigue.

const PROTAGONISTA := {
	"inicio": ["P01", "P02", "P03", "P04"],
	"mitad": ["P05", "P06", "P07"],
	"final": ["P08", "P09", "P10"],
}


static func voz_de(tipo: String) -> String:
	return str(Barrios.valor(Partida.d.barrio_actual, "voces", tipo, "hombre"))


static func frase_de(tipo: String) -> String:
	return str(Barrios.valor(Partida.d.barrio_actual, "frases", tipo, "M01"))


## Dice la frase de un personaje. Devuelve cuánto hay que esperar.
static func decir(hud: Hud, id_frase: String, voz: String, sobre: Node3D) -> float:
	var texto := tr_frase(id_frase)
	var dur := Sonido.voz("%s_%s" % [id_frase, voz])
	var espera := maxf(dur + 0.35, 1.0 + texto.length() * 0.045)
	if hud:
		if sobre:
			hud.bocadillos.decir(sobre, texto, espera)
		else:
			hud.decir_subtitulo(texto, espera)
	return espera


static func tr_frase(id_frase: String) -> String:
	return TranslationServer.translate("FRASE_" + id_frase)


static func del_protagonista() -> String:
	var lista: Array = PROTAGONISTA[Partida.fase_protagonista()]
	return lista[randi() % lista.size()]
