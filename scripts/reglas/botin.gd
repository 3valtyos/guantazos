class_name Botin
extends RefCounted
## Botín al ganar: de 10 a 30 monedas por matón y comida mala 1 de cada 5.

var monedas := 0
var comida: Array[String] = []
var reto := false


static func calcular(matones: int, rng: RandomNumberGenerator = null) -> Botin:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var b := Botin.new()
	for k in matones:
		b.monedas += rng.randi_range(Numeros.i("botin", "monedas_minimas"), Numeros.i("botin", "monedas_maximas"))
		if rng.randf() < Numeros.f("botin", "probabilidad_comida_mala"):
			b.comida.append("mala")
	return b


static func texto(b: Botin, no_caben: int = 0) -> String:
	var partes := []
	if b.monedas > 0:
		partes.append(TranslationServer.translate("BOTIN_MONEDAS") % b.monedas)
	if not b.comida.is_empty():
		var n := b.comida.size()
		partes.append(TranslationServer.translate("BOTIN_COMIDA_UNA") if n == 1 else TranslationServer.translate("BOTIN_COMIDA_VARIAS") % n)
	var t := TranslationServer.translate("BOTIN_NADA")
	if partes.size() == 1:
		t = TranslationServer.translate("BOTIN_ENTRE_LOS_CUERPOS") % partes[0]
	elif partes.size() == 2:
		t = TranslationServer.translate("BOTIN_ENTRE_LOS_CUERPOS") % (partes[0] + TranslationServer.translate("BOTIN_Y") + partes[1])
	if b.reto:
		t += "\n" + TranslationServer.translate("BOTIN_RETO")
	if no_caben > 0:
		t += "\n" + TranslationServer.translate("BOTIN_NO_CABE")
	return t
