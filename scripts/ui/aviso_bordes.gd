class_name AvisoBordes
extends ColorRect
## Aviso de ataque: los bordes de la pantalla se ponen rojos mientras algún
## enemigo prepara un golpe (sirve cuando hay muchos y no se sabe quién va a
## pegar). Late más rápido cuanto más cerca está el golpe y se quita al
## entrar en la cámara lenta, donde mandan las flechas de esquiva.

const SHADER := """
shader_type canvas_item;
uniform vec4 color : source_color = vec4(1.0, 0.1, 0.1, 1.0);
uniform float fuerza = 0.0;
uniform float grosor = 0.22;
void fragment() {
	vec2 d = min(UV, 1.0 - UV);
	float borde = min(d.x * (16.0 / 9.0), d.y);
	float a = 1.0 - smoothstep(0.0, grosor, borde);
	COLOR = vec4(color.rgb, pow(a, 1.4) * fuerza * color.a);
}
"""

var pelea: Node = null  ## la Pelea en curso (la pone el HUD)
var _fuerza := 0.0
var _fase := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	material = ShaderMaterial.new()
	material.shader = sh
	color = Color.WHITE


func _process(_delta: float) -> void:
	var dt := Tiempo.real_delta
	var objetivo := 0.0
	var ritmo := Numeros.f("aviso_bordes", "latido_lejos")
	if pelea != null and is_instance_valid(pelea) and pelea.fase == "pelea" and not Tiempo.lento:
		var lista: Array = pelea.ataques_pendientes()
		if not lista.is_empty():
			var a: Ataque = lista[0]
			var falta := maxf(a.t_impacto - pelea.reloj, 0.0)
			var cerca := 1.0 - clampf(falta / Numeros.f("aviso_bordes", "segundos_para_latir_rapido"), 0.0, 1.0)
			ritmo = lerpf(Numeros.f("aviso_bordes", "latido_lejos"), Numeros.f("aviso_bordes", "latido_cerca"), cerca)
			objetivo = lerpf(Numeros.f("aviso_bordes", "intensidad_minima"), 1.0, cerca)
	# Entra rápido; al pulsar Shift se quita casi al instante.
	var vel := 14.0 if objetivo > _fuerza else (30.0 if Tiempo.lento else 6.0)
	_fuerza = move_toward(_fuerza, objetivo, dt * vel)
	_fase += dt * ritmo * TAU
	var pulso := 0.75 + 0.25 * sin(_fase)
	var col := Color(1.0, 0.08, 0.06) if not Ajustes.colores_alternativos else Color(0.2, 0.6, 1.0)
	var m := material as ShaderMaterial
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("fuerza", _fuerza * pulso * Numeros.f("aviso_bordes", "opacidad"))
	m.set_shader_parameter("grosor", Numeros.f("aviso_bordes", "grosor"))
	visible = _fuerza > 0.001
