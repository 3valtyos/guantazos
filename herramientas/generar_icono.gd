extends SceneTree
## Genera el icono del juego (res://icono.png, 512 px): el guante de la vida
## sobre una explosión amarilla en un cuadrado redondeado oscuro.
##   godot --headless --path . -s res://herramientas/generar_icono.gd

const N := 512


func _init() -> void:
	var estilo: GDScript = load("res://scripts/ui/estilo.gd")
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var centro := Vector2(N, N) * 0.5
	for y in N:
		for x in N:
			var p := Vector2(x, y) + Vector2(0.5, 0.5)
			# Cuadrado redondeado (radio 22 %).
			var q := (p - centro).abs() - centro + Vector2(N * 0.22 + 6, N * 0.22 + 6)
			var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - N * 0.22
			var a := clampf(0.5 - d, 0.0, 1.0)
			if a <= 0.0:
				continue
			# Fondo: de rojo oscuro arriba a casi negro abajo.
			var t := p.y / N
			var c := Color(0.36, 0.07, 0.12).lerp(Color(0.08, 0.04, 0.09), t)
			# Rayos de la explosión.
			var ang := atan2(p.y - centro.y + 20, p.x - centro.x)
			var r := p.distance_to(centro + Vector2(0, -20)) / (N * 0.5)
			var rayo := absf(fposmod(ang * 12.0 / TAU, 1.0) - 0.5) * 2.0  # picos afilados
			var forma := 0.6 + 0.28 * rayo
			if r < forma:
				var k := clampf((forma - r) * N * 0.5, 0.0, 1.0)
				c = c.lerp(Color(1.0, 0.8, 0.2).lerp(Color(1.0, 0.95, 0.6), clampf(1.0 - r * 1.4, 0, 1)), k)
			# Borde fino claro.
			if d > -9.0:
				c = c.lerp(Color(1.0, 0.92, 0.78), 0.85 * clampf(1.0 - absf(d + 5.0) / 3.0, 0.0, 1.0))
			img.set_pixel(x, y, Color(c, a))
	var g: ImageTexture = estilo.textura_guante(Color(0.93, 0.2, 0.22), 200)
	var gi := g.get_image()
	img.blend_rect(gi, Rect2i(Vector2i.ZERO, gi.get_size()), Vector2i((N - gi.get_width()) / 2 + 6, (N - gi.get_height()) / 2 + 4))
	img.save_png("res://icono.png")
	print("icono.png guardado")
	quit()
