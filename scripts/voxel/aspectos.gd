class_name Aspectos
extends RefCounted
## Aspecto visual de cada personaje (colores y rasgos).
## Son modelos provisionales hechos con cubos: se pueden sustituir después.

const PIEL_CLARA := Color(0.96, 0.78, 0.64)
const PIEL_MEDIA := Color(0.86, 0.64, 0.48)
const PIEL_MORENA := Color(0.66, 0.46, 0.33)
const PIEL_OSCURA := Color(0.45, 0.3, 0.22)
## Fantasma: piel pálida algo azulada (los fantasmas del capítulo provisional).
const PIEL_FANTASMA := Color(0.82, 0.88, 0.94)
const NEGRO_PELO := Color(0.1, 0.08, 0.08)


static func de(tipo: String) -> Dictionary:
	match tipo:
		"tambaleante":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.45, 0.3, 0.18), "peinado": "alborotado",
				"ojos": "entornados", "cejas": "tristes", "boca": "mueca", "nariz_roja": true,
				"mejillas": Color(0.95, 0.55, 0.5), "barba": "barba_corta",
				"camiseta": Color(0.92, 0.9, 0.82), "ropa": "tirantes", "manga": "ninguna",
				"pantalon": Color(0.28, 0.36, 0.55), "zapatos": Color(0.2, 0.5, 0.35), "chanclas": true,
				"extras": ["mancha"], "escala": 0.97,
			}
		"cunado":
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.2, 0.14, 0.1), "peinado": "repeinado",
				"boca": "abierta", "cejas": "rectas", "barba": "bigote", "barriga": 2,
				"camiseta": Color(0.96, 0.55, 0.52), "ropa": "polo", "manga": "corta",
				"pantalon": Color(0.85, 0.76, 0.58), "zapatos": Color(0.42, 0.25, 0.14),
				"cinturon": Color(0.35, 0.2, 0.1), "extras": ["gafas_en_la_cabeza"], "escala": 1.0,
			}
		"abrazafarolas":
			return {
				"piel": PIEL_CLARA.darkened(0.05), "pelo": Color(0.55, 0.25, 0.12), "peinado": "gorro",
				"color_gorro": Color(0.75, 0.2, 0.2), "barba": "barba", "boca": "sonrisa",
				"mejillas": Color(0.96, 0.5, 0.48), "nariz_roja": true, "ancho": 2, "barriga": 1,
				"camiseta": Color(0.2, 0.28, 0.5), "ropa": "rayas", "color_rayas": Color(0.92, 0.9, 0.85),
				"manga": "larga", "pantalon": Color(0.3, 0.26, 0.22), "zapatos": Color(0.25, 0.18, 0.12),
				"escala": 1.06,
			}
		"camarero":
			return {
				"piel": PIEL_MORENA, "pelo": Color(0.08, 0.07, 0.08), "peinado": "repeinado",
				"cejas": "enfadadas", "boca": "triste", "ojos": "normal",
				"camiseta": Color(0.95, 0.95, 0.93), "ropa": "chaleco", "manga": "larga",
				"color_chaleco": Color(0.1, 0.1, 0.12), "pantalon": Color(0.1, 0.1, 0.12),
				"zapatos": Color(0.05, 0.05, 0.06), "extras": ["pajarita", "delantal"], "escala": 1.08,
			}
		"dormido":
			return {
				"piel": PIEL_OSCURA, "pelo": Color(0.08, 0.06, 0.06), "peinado": "gorra_atras",
				"color_gorro": Color(0.95, 0.75, 0.2), "ojos": "cerrados", "boca": "abierta",
				"camiseta": Color(0.42, 0.45, 0.48), "ropa": "sudadera", "manga": "larga",
				"pantalon": Color(0.25, 0.3, 0.42), "zapatos": Color(0.9, 0.9, 0.9), "escala": 1.0,
			}
		"abstemio":
			return {
				"piel": PIEL_CLARA.darkened(0.08), "pelo": Color(0.9, 0.9, 0.88), "peinado": "coronilla",
				"barba": "bigote", "cejas": "rectas", "boca": "normal", "ojos": "entornados",
				"camiseta": Color(0.93, 0.93, 0.9), "ropa": "chaleco", "manga": "larga",
				"color_chaleco": Color(0.35, 0.12, 0.14), "pantalon": Color(0.12, 0.12, 0.14),
				"zapatos": Color(0.08, 0.06, 0.06), "extras": ["trapo_hombro", "pajarita"], "escala": 0.98,
			}
		"borracho":
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.15, 0.12, 0.1), "peinado": "calvo",
				"barba": "barba", "color_barba": Color(0.22, 0.16, 0.12), "nariz_roja": true,
				"nariz_grande": true, "cejas": "enfadadas", "ojos": "entornados", "boca": "normal",
				"mejillas": Color(0.95, 0.5, 0.45), "barriga": 3, "ancho": 2,
				"camiseta": Color(0.9, 0.88, 0.78), "ropa": "tirantes", "manga": "ninguna",
				"pantalon": Color(0.22, 0.22, 0.26), "zapatos": Color(0.15, 0.12, 0.1),
				"extras": ["cadena", "mancha", "tatuaje"], "escala": 1.2,
			}
		"peor_que_tu":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.85, 0.65, 0.3), "peinado": "gorra_atras",
				"color_gorro": Color(0.2, 0.55, 0.85), "cejas": "tristes", "boca": "triste",
				"barriga": 1, "camiseta": Color(0.55, 0.8, 0.35), "ropa": "chandal", "manga": "larga",
				"pantalon": Color(0.55, 0.8, 0.35), "zapatos": Color(0.95, 0.95, 0.95), "escala": 0.9,
			}
		# --- Barrio final: los Aprendices y el campeón (diseño propio) ---
		# Chavales en chándal que imitan al campeón; cada uno con una copia de
		# los guantes de un jefe, del color de los de verdad.
		"aprendiz_cristal":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.9, 0.78, 0.4), "peinado": "repeinado",
				"cejas": "enfadadas", "boca": "sonrisa", "extras": ["gafas_sol"],
				"camiseta": Color(0.55, 0.85, 0.7), "ropa": "chandal", "manga": "larga",
				"pantalon": Color(0.55, 0.85, 0.7), "zapatos": Color(0.95, 0.95, 0.95),
				"color_guante": Color(0.42, 0.72, 0.5), "escala": 0.97,
			}
		"aprendiz_hormigon":
			return {
				"piel": PIEL_MEDIA, "peinado": "calvo", "cinta": Color(0.95, 0.6, 0.15),
				"cejas": "enfadadas", "boca": "mueca", "barriga": 1,
				"camiseta": Color(0.5, 0.5, 0.52), "ropa": "chandal", "manga": "larga",
				"pantalon": Color(0.5, 0.5, 0.52), "zapatos": Color(0.2, 0.2, 0.2),
				"color_guante": Color(0.6, 0.6, 0.57), "escala": 1.08,
			}
		"aprendiz_garfio":
			return {
				"piel": PIEL_MORENA, "pelo": Color(0.12, 0.08, 0.06), "peinado": "alborotado",
				"cejas": "enfadadas", "boca": "abierta", "extras": ["parche"],
				"camiseta": Color(0.5, 0.16, 0.2), "ropa": "chandal", "manga": "larga",
				"pantalon": Color(0.5, 0.16, 0.2), "zapatos": Color(0.95, 0.95, 0.95),
				"color_guante": Color(0.42, 0.25, 0.13), "escala": 1.0,
			}
		"aprendiz_lana":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.55, 0.2, 0.1), "peinado": "gorra_atras",
				"color_gorro": Color(0.72, 0.52, 0.88), "cejas": "rectas", "boca": "sonrisa",
				"camiseta": Color(0.72, 0.52, 0.88), "ropa": "chandal", "manga": "larga",
				"pantalon": Color(0.3, 0.25, 0.45), "zapatos": Color(0.95, 0.95, 0.95),
				"color_guante": Color(0.96, 0.6, 0.35), "escala": 0.94,
			}
		"aprendiz_cuernos":
			return {
				"piel": PIEL_OSCURA, "pelo": Color(0.06, 0.05, 0.05), "peinado": "repeinado",
				"cejas": "enfadadas", "boca": "mueca", "extras": ["cadena"],
				"camiseta": Color(0.12, 0.1, 0.1), "ropa": "chandal", "manga": "larga",
				"pantalon": Color(0.55, 0.1, 0.1), "zapatos": Color(0.12, 0.1, 0.1),
				"color_guante": Color(0.16, 0.12, 0.1), "escala": 1.04,
			}
		# El campeón: de tu tamaño, en camiseta de tirantes negra, pantalón
		# dorado de campeón, cadena y los guantes 2.0 (negros; las luces van
		# aparte, en campeon.gd).
		"campeon":
			return {
				"piel": PIEL_MORENA, "pelo": Color(0.08, 0.06, 0.05), "peinado": "repeinado",
				"barba": "barba_corta", "color_barba": Color(0.1, 0.08, 0.06),
				"cejas": "enfadadas", "boca": "sonrisa",
				"camiseta": Color(0.1, 0.1, 0.12), "ropa": "tirantes", "manga": "ninguna",
				"pantalon": Color(0.92, 0.72, 0.2), "zapatos": Color(0.1, 0.1, 0.12),
				"color_guante": Color(0.13, 0.13, 0.16), "extras": ["cadena"], "escala": 1.05,
			}
		"encargado":  # el encargado nuevo del gimnasio (escena final) [SUSTITUTO]
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.55, 0.35, 0.15), "peinado": "repeinado",
				"barba": "ninguna", "cejas": "rectas", "boca": "mueca",
				"camiseta": Color(0.95, 0.95, 0.95), "ropa": "polo", "manga": "corta",
				"pantalon": Color(0.12, 0.12, 0.14), "zapatos": Color(0.95, 0.95, 0.95),
				"extras": ["silbato"], "escala": 1.0,
			}
		"entrenador":
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.3, 0.3, 0.3), "peinado": "gorra",
				"color_gorro": Color(0.8, 0.12, 0.12), "barba": "bigote", "color_barba": Color(0.35, 0.35, 0.35),
				"cejas": "enfadadas", "boca": "abierta", "barriga": 1,
				"camiseta": Color(0.15, 0.2, 0.45), "ropa": "chandal", "manga": "larga",
				"pantalon": Color(0.15, 0.2, 0.45), "zapatos": Color(0.95, 0.95, 0.95),
				"extras": ["silbato"], "escala": 1.0,
			}
		# --- Obras (capítulo 2 provisional) ---
		"casco":
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.15, 0.1, 0.08), "peinado": "casco",
				"color_gorro": Color(1.0, 0.8, 0.1), "cejas": "enfadadas", "boca": "mueca",
				"barba": "barba_corta", "ancho": 2, "barriga": 1,
				"camiseta": Color(0.45, 0.47, 0.5), "ropa": "chaleco_obra", "manga": "corta",
				"color_chaleco": Color(1.0, 0.5, 0.1), "pantalon": Color(0.25, 0.32, 0.5),
				"zapatos": Color(0.4, 0.28, 0.15), "escala": 1.1,
			}
		"carretilla":
			return {
				"piel": PIEL_CLARA.darkened(0.06), "pelo": Color(0.55, 0.3, 0.15), "peinado": "gorra_atras",
				"color_gorro": Color(0.8, 0.15, 0.15), "cejas": "rectas", "boca": "abierta",
				"mejillas": Color(0.92, 0.55, 0.45), "camiseta": Color(0.55, 0.55, 0.52),
				"ropa": "sudadera", "manga": "larga", "pantalon": Color(0.2, 0.35, 0.6),
				"zapatos": Color(0.35, 0.25, 0.15), "escala": 0.95,
			}
		"martillo":
			return {
				"piel": PIEL_MORENA, "pelo": Color(0.1, 0.08, 0.06), "peinado": "casco",
				"color_gorro": Color(0.95, 0.95, 0.92), "cejas": "enfadadas", "barba": "bigote",
				"boca": "normal", "ancho": 1, "camiseta": Color(0.92, 0.9, 0.84), "ropa": "tirantes",
				"manga": "ninguna", "pantalon": Color(0.55, 0.45, 0.32), "cinturon": Color(0.45, 0.28, 0.12),
				"zapatos": Color(0.3, 0.2, 0.12), "extras": ["tatuaje"], "escala": 1.03,
			}
		"taladro":
			return {
				"piel": PIEL_OSCURA, "pelo": Color(0.08, 0.06, 0.06), "peinado": "casco",
				"color_gorro": Color(0.95, 0.45, 0.1), "cejas": "rectas", "boca": "abierta",
				"camiseta": Color(0.2, 0.22, 0.26), "ropa": "chaleco_obra", "manga": "larga",
				"color_chaleco": Color(0.85, 0.95, 0.2), "pantalon": Color(0.22, 0.22, 0.24),
				"zapatos": Color(0.15, 0.12, 0.1), "extras": ["gafas_proteccion"], "escala": 1.0,
			}
		"senal":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.85, 0.7, 0.35), "peinado": "gorra",
				"color_gorro": Color(0.95, 0.85, 0.15), "cejas": "tristes", "boca": "sonrisa",
				"barba": "barba", "color_barba": Color(0.75, 0.6, 0.3), "barriga": 2,
				"camiseta": Color(0.92, 0.92, 0.9), "ropa": "chaleco_obra", "manga": "corta",
				"color_chaleco": Color(0.85, 0.95, 0.2), "pantalon": Color(0.3, 0.35, 0.42),
				"zapatos": Color(0.25, 0.2, 0.15), "escala": 1.02,
			}
		"capataz":
			return {
				"piel": PIEL_MEDIA.darkened(0.05), "pelo": Color(0.35, 0.33, 0.3), "peinado": "casco",
				"color_gorro": Color(0.96, 0.96, 0.94), "cejas": "enfadadas", "boca": "abierta",
				"barba": "bigote", "color_barba": Color(0.3, 0.28, 0.26), "nariz_grande": true,
				"mejillas": Color(0.9, 0.5, 0.42), "barriga": 3, "ancho": 2,
				"camiseta": Color(0.35, 0.5, 0.7), "ropa": "camisa_abierta", "color_interior": Color(0.9, 0.88, 0.82),
				"manga": "corta", "pantalon": Color(0.4, 0.36, 0.3), "zapatos": Color(0.35, 0.22, 0.12),
				"color_guante": Color(0.62, 0.62, 0.6), "extras": ["cadena"], "escala": 1.22,
			}
		"alvaro":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.85, 0.72, 0.4), "peinado": "repeinado",
				"cejas": "rectas", "boca": "triste", "ojos": "entornados",
				"camiseta": Color(0.16, 0.2, 0.36), "ropa": "traje", "manga": "larga",
				"color_corbata": Color(0.75, 0.15, 0.25), "pantalon": Color(0.16, 0.2, 0.36),
				"zapatos": Color(0.35, 0.18, 0.1), "cinturon": Color(0.3, 0.15, 0.08), "escala": 1.04,
			}
		# --- Playa ([DOC] capítulo 3 provisional) ---
		"surfista":
			return {
				"piel": PIEL_MORENA.lightened(0.08), "pelo": Color(0.95, 0.85, 0.45), "peinado": "melena",
				"cejas": "rectas", "boca": "sonrisa", "camiseta": PIEL_MORENA.lightened(0.08), "manga": "ninguna",
				"pantalon": Color(0.1, 0.65, 0.7), "pantalon_corto": true, "zapatos": PIEL_MORENA, "chanclas": true,
				"extras": ["tatuaje"], "ancho": 1, "escala": 1.04,
			}
		"guiri":
			# Quemado por el sol: rojo como una gamba.
			return {
				"piel": Color(0.95, 0.5, 0.42), "pelo": Color(0.92, 0.82, 0.55), "peinado": "coronilla",
				"cejas": "enfadadas", "boca": "abierta", "mejillas": Color(0.95, 0.3, 0.28), "nariz_roja": true,
				"camiseta": Color(0.98, 0.9, 0.3), "ropa": "camisa_abierta", "color_interior": Color(0.95, 0.5, 0.42),
				"manga": "corta", "pantalon": Color(0.9, 0.45, 0.55), "pantalon_corto": true,
				"zapatos": Color(0.95, 0.95, 0.95), "chanclas": false, "barriga": 2, "extras": ["gafas_sol"], "escala": 1.06,
			}
		"palas":
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.12, 0.08, 0.06), "peinado": "gorra",
				"color_gorro": Color(0.95, 0.95, 0.92), "cejas": "rectas", "boca": "mueca",
				"camiseta": Color(0.95, 0.55, 0.2), "ropa": "polo", "manga": "corta",
				"pantalon": Color(0.25, 0.25, 0.3), "pantalon_corto": true, "zapatos": Color(0.9, 0.9, 0.92), "escala": 1.0,
			}
		"helados":
			return {
				"piel": PIEL_OSCURA, "pelo": Color(0.06, 0.05, 0.05), "peinado": "gorra",
				"color_gorro": Color(0.2, 0.45, 0.85), "cejas": "rectas", "boca": "sonrisa", "barba": "bigote",
				"camiseta": Color(0.96, 0.96, 0.98), "ropa": "rayas", "color_rayas": Color(0.2, 0.45, 0.85), "manga": "corta",
				"pantalon": Color(0.92, 0.92, 0.9), "zapatos": Color(0.3, 0.3, 0.35), "barriga": 1, "escala": 1.02,
			}
		"pescador":
			return {
				"piel": PIEL_MORENA, "pelo": Color(0.7, 0.7, 0.7), "peinado": "gorro",
				"color_gorro": Color(0.35, 0.4, 0.3), "cejas": "tristes", "boca": "triste", "barba": "barba",
				"color_barba": Color(0.78, 0.78, 0.76), "camiseta": Color(0.3, 0.38, 0.3), "ropa": "chaleco",
				"manga": "larga", "pantalon": Color(0.3, 0.32, 0.36), "zapatos": Color(0.25, 0.4, 0.3), "escala": 1.0,
			}
		"pirata":
			return {
				"piel": PIEL_MEDIA.darkened(0.08), "pelo": Color(0.05, 0.04, 0.04), "peinado": "pirata",
				"cejas": "enfadadas", "boca": "abierta", "barba": "barba", "color_barba": Color(0.05, 0.04, 0.04),
				"nariz_grande": true, "camiseta": Color(0.92, 0.9, 0.82), "ropa": "camisa_abierta",
				"color_interior": PIEL_MEDIA.darkened(0.08), "manga": "larga", "color_manga": Color(0.55, 0.1, 0.12),
				"pantalon": Color(0.2, 0.18, 0.2), "cinturon": Color(0.85, 0.15, 0.15), "hebilla": true,
				"zapatos": Color(0.18, 0.12, 0.08), "extras": ["parche", "tatuaje"], "ancho": 2, "barriga": 2, "escala": 1.2,
			}
		"enterrado":
			# Viejo de playa, moreno de tantos años al sol: se confunde con la arena.
			return {
				"piel": Color(0.72, 0.52, 0.36), "pelo": Color(0.85, 0.82, 0.75), "peinado": "calvo",
				"cejas": "rectas", "ojos": "entornados", "boca": "normal", "barba": "barba",
				"color_barba": Color(0.88, 0.86, 0.8), "camiseta": Color(0.85, 0.75, 0.55), "manga": "ninguna",
				"pantalon": Color(0.7, 0.6, 0.42), "pantalon_corto": true, "zapatos": Color(0.72, 0.52, 0.36),
				"chanclas": true, "escala": 0.98,
			}
		# --- Futbolero ([DOC] capítulo 4 provisional) ---
		# Personajes inventados: camisetas lisas o de rayas con número, sin
		# escudos ni marcas; los colores son los de la tabla del documento.
		"cabezazos":
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.12, 0.08, 0.06), "peinado": "alborotado",
				"cinta": Color(0.96, 0.96, 0.94), "cejas": "enfadadas", "boca": "abierta",
				"camiseta": Color(0.12, 0.35, 0.85), "manga": "corta", "numero": 10,
				"pantalon": Color(0.96, 0.96, 0.94), "pantalon_corto": true, "medias": Color(0.85, 0.12, 0.12),
				"zapatos": Color(0.12, 0.12, 0.12), "extras": ["tiritas"], "escala": 1.02,
			}
		"portero":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.35, 0.22, 0.12), "peinado": "corto",
				"cejas": "rectas", "boca": "mueca", "barba": "barba_corta",
				"camiseta": Color(0.08, 0.1, 0.3), "manga": "larga", "numero": 1,
				"pantalon": Color(0.08, 0.1, 0.3), "pantalon_corto": true, "medias": Color(0.08, 0.1, 0.3),
				"rodilleras": true, "zapatos": Color(0.12, 0.12, 0.12), "color_guante": Color(0.95, 0.75, 0.15),
				"escala": Numeros.f("portero", "escala"),
			}
		"regates":
			return {
				"piel": PIEL_MORENA, "pelo": Color(1.0, 0.45, 0.72), "peinado": "alborotado",
				"cejas": "rectas", "boca": "sonrisa",
				"camiseta": Color(0.97, 0.97, 0.97), "manga": "corta", "numero": 7, "color_numero": Color(0.1, 0.1, 0.12),
				"pantalon": Color(0.97, 0.97, 0.97), "pantalon_corto": true, "medias": Color(0.97, 0.97, 0.97),
				"zapatos": Color(1.0, 0.55, 0.1), "zapatos_i": Color(0.1, 0.85, 0.85), "escala": 0.98,
			}
		"tapon":
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.1, 0.07, 0.05), "peinado": "corto",
				"barba": "bigote", "cejas": "enfadadas", "boca": "mueca",
				"camiseta": Color(0.3, 0.6, 0.92), "ropa": "rayas_verticales", "color_rayas": Color(0.97, 0.97, 0.97),
				"manga": "corta", "numero": 10, "color_numero": Color(0.1, 0.15, 0.4), "camiseta_larga": true,
				"pantalon": Color(0.1, 0.1, 0.12), "zapatos": Color(0.12, 0.12, 0.12),
				"escala": Numeros.f("tapon", "escala"),
			}
		"mister":
			# El Entrenador: chándal granate, silbato y gorra.
			return {
				"piel": PIEL_CLARA.darkened(0.04), "pelo": Color(0.5, 0.5, 0.5), "peinado": "gorra",
				"color_gorro": Color(0.4, 0.05, 0.12), "cejas": "enfadadas", "boca": "abierta", "barriga": 1,
				"camiseta": Color(0.4, 0.05, 0.12), "ropa": "chandal", "manga": "larga",
				"pantalon": Color(0.4, 0.05, 0.12), "zapatos": Color(0.95, 0.95, 0.95),
				"extras": ["silbato"], "escala": 1.0,
			}
		"arbitro", "linier":
			# Árbitro y linieres: de negro entero, como siempre. El árbitro con
			# silbato; los linieres llevan el banderín en la mano.
			var arb := tipo == "arbitro"
			return {
				"piel": PIEL_MEDIA if arb else PIEL_CLARA, "pelo": Color(0.1, 0.08, 0.06) if arb else Color(0.55, 0.35, 0.2),
				"peinado": "calvo" if arb else "corto", "cejas": "enfadadas" if arb else "rectas", "boca": "mueca" if arb else "normal",
				"camiseta": Color(0.08, 0.08, 0.1), "manga": "corta", "pantalon": Color(0.08, 0.08, 0.1), "pantalon_corto": true,
				"medias": Color(0.08, 0.08, 0.1), "zapatos": Color(0.1, 0.1, 0.1), "extras": ["silbato"] if arb else [],
				"barba": "barba_corta" if arb else "", "escala": 1.05 if arb else 0.98,
			}
		"don_palco":
			# Presidente de un club inventado: bigote enorme, bufanda de su
			# equipo (verde y blanco, sin escudo) y el cojín de palco.
			return {
				"piel": PIEL_CLARA.darkened(0.02), "pelo": Color(0.82, 0.82, 0.8), "peinado": "coronilla",
				"cejas": "rectas", "boca": "sonrisa", "barba": "bigotazo", "color_barba": Color(0.32, 0.3, 0.28),
				"mejillas": Color(0.95, 0.6, 0.55), "camiseta": Color(0.22, 0.22, 0.26), "ropa": "traje", "manga": "larga",
				"color_corbata": Color(0.15, 0.5, 0.25), "pantalon": Color(0.22, 0.22, 0.26), "zapatos": Color(0.1, 0.08, 0.06),
				"bufanda": Color(0.12, 0.55, 0.28), "bufanda_2": Color(0.96, 0.96, 0.94), "bajo_el_brazo": "cojin",
				"barriga": 2, "escala": 1.0,
			}
		# --- Jubilados ([DOC] capítulo 5 provisional): abuelos inventados ---
		"petanca":
			return {
				"piel": PIEL_MEDIA.darkened(0.04), "pelo": Color(0.85, 0.85, 0.83), "peinado": "coronilla",
				"cejas": "rectas", "boca": "mueca", "barba": "bigote", "barriga": 2,
				"camiseta": Color(0.62, 0.78, 0.9), "ropa": "polo", "manga": "corta",
				"pantalon": Color(0.45, 0.38, 0.3), "zapatos": Color(0.12, 0.1, 0.08),
				"cinturon": Color(0.2, 0.12, 0.08), "escala": 0.97,
			}
		"baston":
			return {
				"piel": PIEL_CLARA.darkened(0.06), "pelo": Color(0.93, 0.93, 0.92), "peinado": "repeinado",
				"cejas": "enfadadas", "boca": "triste", "ojos": "entornados",
				"camiseta": Color(0.42, 0.36, 0.3), "ropa": "traje", "manga": "larga", "color_corbata": Color(0.5, 0.1, 0.12),
				"pantalon": Color(0.3, 0.28, 0.26), "zapatos": Color(0.1, 0.08, 0.06), "escala": 1.0,
			}
		"silla":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.78, 0.78, 0.8), "peinado": "rulos",
				"cejas": "enfadadas", "boca": "abierta", "mejillas": Color(0.95, 0.6, 0.6),
				"camiseta": Color(0.92, 0.55, 0.68), "ropa": "sudadera", "manga": "larga", "camiseta_larga": true,
				"pantalon": Color(0.92, 0.55, 0.68), "zapatos": Color(0.6, 0.35, 0.45), "escala": 0.95,
			}
		"tacataca":
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.9, 0.9, 0.9), "peinado": "moño",
				"cejas": "tristes", "boca": "normal", "ojos": "entornados",
				"camiseta": Color(0.3, 0.45, 0.35), "ropa": "chaleco", "color_chaleco": Color(0.55, 0.42, 0.62), "manga": "larga",
				"camiseta_larga": true, "pantalon": Color(0.3, 0.45, 0.35), "medias": Color(0.85, 0.72, 0.62),
				"zapatos": Color(0.2, 0.16, 0.14), "escala": 0.93,
			}
		"boina":
			return {
				"piel": PIEL_MORENA, "pelo": Color(0.6, 0.6, 0.6), "peinado": "boina", "color_gorro": Color(0.18, 0.17, 0.2),
				"cejas": "enfadadas", "boca": "mueca", "barba": "barba_corta",
				"camiseta": Color(0.95, 0.94, 0.9), "ropa": "chaleco", "color_chaleco": Color(0.15, 0.15, 0.16), "manga": "larga",
				"pantalon": Color(0.15, 0.15, 0.16), "zapatos": Color(0.08, 0.07, 0.06), "barriga": 1, "escala": 1.0,
			}
		"costurera":
			# Doña Puntada: vestido de luto, rebeca, gafas de leer y delantal.
			return {
				"piel": PIEL_CLARA.darkened(0.03), "pelo": Color(0.7, 0.7, 0.72), "peinado": "moño",
				"cejas": "enfadadas", "boca": "sonrisa", "ojos": "entornados", "mejillas": Color(0.93, 0.62, 0.6),
				"camiseta": Color(0.12, 0.12, 0.14), "ropa": "chaleco", "color_chaleco": Color(0.45, 0.2, 0.45), "manga": "larga",
				"camiseta_larga": true, "pantalon": Color(0.12, 0.12, 0.14), "medias": Color(0.15, 0.15, 0.16),
				"zapatos": Color(0.08, 0.08, 0.08), "extras": ["gafas_lectura", "delantal"], "barriga": 1, "escala": 0.95,
			}
		"dona_paca":
			# Doña Paca: rulos, vestido de flores (rayas de colores) y bolso.
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.6, 0.35, 0.5), "peinado": "rulos",
				"cejas": "rectas", "boca": "sonrisa", "mejillas": Color(0.95, 0.55, 0.55),
				"camiseta": Color(0.28, 0.35, 0.6), "ropa": "rayas", "color_rayas": Color(0.95, 0.75, 0.3), "manga": "corta",
				"camiseta_larga": true, "pantalon": Color(0.28, 0.35, 0.6), "medias": Color(0.85, 0.7, 0.6),
				"zapatos": Color(0.35, 0.15, 0.15), "barriga": 2, "escala": 0.94,
			}
		# --- Cayetano ([DOC] capítulo 6 provisional): pijos inventados, sin
		# marcas ni escudos y sin parecido con nadie real ---
		"tenista":
			return {
				"piel": PIEL_CLARA.darkened(0.03), "pelo": Color(0.75, 0.6, 0.35), "peinado": "corto",
				"cejas": "rectas", "boca": "sonrisa", "cinta": Color(0.2, 0.45, 0.75),
				"camiseta": Color(0.97, 0.97, 0.95), "ropa": "polo", "manga": "corta",
				"pantalon": Color(0.97, 0.97, 0.95), "pantalon_corto": true, "medias": Color(0.97, 0.97, 0.95),
				"zapatos": Color(0.95, 0.95, 0.95), "escala": 1.02,
			}
		"coleta":
			return {
				"piel": PIEL_CLARA, "pelo": Color(0.88, 0.72, 0.42), "peinado": "coleta", "color_gorro": Color(0.85, 0.2, 0.3),
				"cejas": "enfadadas", "boca": "mueca", "mejillas": Color(0.95, 0.65, 0.65), "extras": ["gafas_en_la_cabeza"],
				"camiseta": Color(0.98, 0.84, 0.88), "ropa": "polo", "manga": "corta",
				"pantalon": Color(0.15, 0.2, 0.42), "minifalda": true, "zapatos": Color(0.45, 0.28, 0.16), "escala": 0.95,
			}
		"engominado":
			return {
				"piel": PIEL_CLARA.darkened(0.05), "pelo": Color(0.22, 0.15, 0.1), "peinado": "engominado",
				"cejas": "rectas", "boca": "sonrisa", "ojos": "entornados", "extras": ["jersey_hombros"],
				"color_jersey": Color(0.92, 0.8, 0.45),
				"camiseta": Color(0.62, 0.76, 0.94), "ropa": "polo", "manga": "larga",
				"pantalon": Color(0.86, 0.78, 0.62), "zapatos": Color(0.45, 0.25, 0.12), "escala": 1.0,
			}
		"champan":
			# Vestido de fiesta (verde brillante) y collar dorado.
			return {
				"piel": PIEL_MEDIA.lightened(0.05), "pelo": Color(0.18, 0.1, 0.08), "peinado": "melena",
				"cejas": "rectas", "boca": "abierta", "mejillas": Color(0.95, 0.6, 0.6), "extras": ["cadena"],
				"camiseta": Color(0.08, 0.55, 0.45), "manga": "corta", "camiseta_larga": true,
				"pantalon": Color(0.08, 0.55, 0.45), "zapatos": Color(0.92, 0.75, 0.3), "escala": 0.97,
			}
		"golf":
			# Visera, pantalón de cuadros (sustituto: liso, granate) y un solo guante.
			return {
				"piel": PIEL_CLARA.darkened(0.1), "pelo": Color(0.6, 0.45, 0.3), "peinado": "visera", "color_gorro": Color(0.96, 0.96, 0.94),
				"cejas": "rectas", "boca": "normal", "barriga": 1,
				"camiseta": Color(0.96, 0.88, 0.4), "ropa": "polo", "manga": "corta",
				"pantalon": Color(0.62, 0.2, 0.22), "zapatos": Color(0.95, 0.95, 0.93), "guante_solo": Color(0.97, 0.97, 0.95),
				"escala": 1.0,
			}
		"torero":
			# Borja Mari, «el Niño del Polo»: traje de luces turquesa y oro, medias rosas y montera.
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.5, 0.36, 0.22), "peinado": "montera",
				"cejas": "rectas", "boca": "sonrisa", "ojos": "entornados",
				"camiseta": Color(0.1, 0.55, 0.62), "ropa": "luces", "manga": "larga",
				"pantalon": Color(0.1, 0.55, 0.62), "medias": Color(0.96, 0.62, 0.72),
				"zapatos": Color(0.08, 0.08, 0.08), "escala": 1.05,
			}
		"mayordomo":
			# El Mayordomo: frac negro, pajarita, guantes blancos y bigote fino.
			return {
				"piel": PIEL_CLARA.darkened(0.04), "pelo": Color(0.72, 0.72, 0.74), "peinado": "repeinado",
				"cejas": "rectas", "boca": "normal", "ojos": "entornados", "barba": "bigote", "color_barba": Color(0.55, 0.55, 0.57),
				"camiseta": Color(0.07, 0.07, 0.09), "ropa": "traje", "manga": "larga", "color_corbata": Color(0.96, 0.96, 0.95),
				"extras": ["pajarita"], "color_guante": Color(0.97, 0.97, 0.95),
				"pantalon": Color(0.07, 0.07, 0.09), "zapatos": Color(0.05, 0.05, 0.05), "escala": 1.06,
			}
		# --- Superhéroes ([DOC] capítulo 8 provisional): diseño propio y sin
		# nombres (decisión del autor). Se quedan los colores, la silueta y
		# el papel; ningún emblema, telaraña, orejas ni gemas de nadie.
		"rayas":
			# Traje ceñido rojo y azul con anillos negros en el pecho y dos
			# líneas que se cruzan en el centro; capucha con visera negra.
			return {
				"piel": PIEL_CLARA, "pelo": NEGRO_PELO, "peinado": "capucha_visor", "color_gorro": Color(0.78, 0.1, 0.12),
				"cejas": "rectas", "boca": "normal",
				"camiseta": Color(0.78, 0.1, 0.12), "ropa": "anillos", "color_lados": Color(0.14, 0.24, 0.62), "manga": "larga",
				"color_manga": Color(0.14, 0.24, 0.62), "color_guante": Color(0.78, 0.1, 0.12),
				"pantalon": Color(0.14, 0.24, 0.62), "cinturon": Color(0.1, 0.1, 0.12), "hebilla": false,
				"zapatos": Color(0.78, 0.1, 0.12), "escala": 0.98,
			}
		"verde":
			# Grandote verde, sin camiseta, con un pantalón gris roto.
			var verde := Color(0.36, 0.62, 0.3)
			return {
				"piel": verde, "pelo": Color(0.12, 0.14, 0.1), "peinado": "alborotado",
				"cejas": "enfadadas", "boca": "mueca", "ojos": "entornados",
				"camiseta": verde, "ropa": "sin_camiseta", "manga": "ninguna",
				"pantalon": Color(0.42, 0.42, 0.45), "pantalon_roto": true, "hebilla": false,
				"zapatos": verde.darkened(0.15), "descalzo": true, "ancho": 2, "escala": 1.22,
			}
		"capa":
			# Traje azul liso, capa roja larga, botas y cinturón rojos. Sin emblema.
			return {
				"piel": PIEL_MEDIA, "pelo": Color(0.2, 0.14, 0.1), "peinado": "repeinado",
				"cejas": "rectas", "boca": "sonrisa",
				"camiseta": Color(0.16, 0.32, 0.72), "manga": "larga", "extras": ["capa"], "color_capa": Color(0.8, 0.1, 0.12),
				"pantalon": Color(0.16, 0.32, 0.72), "cinturon": Color(0.8, 0.1, 0.12), "hebilla": false,
				"zapatos": Color(0.8, 0.1, 0.12), "botas": true, "ancho": 1, "escala": 1.06,
			}
		"pasamontanas", "pasamontanas_rojo":
			# Traje entero y pasamontañas con una rendija para los ojos. El
			# primero gris y negro; el otro, el mismo, en azul y rojo.
			var rojo := tipo == "pasamontanas_rojo"
			var traje := Color(0.5, 0.5, 0.53) if not rojo else Color(0.16, 0.26, 0.66)
			var mascara := Color(0.08, 0.08, 0.09) if not rojo else Color(0.75, 0.1, 0.12)
			return {
				"piel": PIEL_MORENA if not rojo else PIEL_CLARA.darkened(0.05), "pelo": NEGRO_PELO, "peinado": "pasamontanas", "color_gorro": mascara,
				"cejas": "enfadadas", "boca": "normal",
				"camiseta": traje, "manga": "larga", "color_guante": mascara,
				"pantalon": traje, "cinturon": mascara.lightened(0.15), "hebilla": false,
				"zapatos": mascara, "botas": true, "escala": 1.0 if not rojo else 1.04,
			}
		"morado":
			# El jefe: gigante morado, muy fuerte, con un puño dorado (la
			# armadura dorada son piezas aparte que se rompen: EnemigoMorado).
			var morado := Color(0.5, 0.3, 0.6)
			return {
				"piel": morado, "pelo": morado.darkened(0.3), "peinado": "calvo",
				"cejas": "enfadadas", "boca": "sonrisa", "ojos": "entornados",
				"camiseta": Color(0.14, 0.16, 0.3), "manga": "larga", "guante_derecho": Color(0.95, 0.75, 0.2),
				"pantalon": Color(0.14, 0.16, 0.3), "cinturon": Color(0.85, 0.65, 0.2), "hebilla": false,
				"zapatos": Color(0.85, 0.65, 0.2), "botas": true, "ancho": 2, "escala": 1.45,
			}
		"calvo":
			# El maestro: calvo, bigote canoso, gafas, rebeca de punto naranja
			# y una manta de cuadros en las rodillas (va en silla de ruedas).
			return {
				"piel": PIEL_CLARA.darkened(0.06), "pelo": Color(0.75, 0.74, 0.72), "peinado": "calvo",
				"cejas": "rectas", "boca": "normal", "ojos": "entornados", "barba": "bigote", "color_barba": Color(0.8, 0.79, 0.76),
				"extras": ["gafas_lectura"],
				"camiseta": Color(0.92, 0.9, 0.84), "ropa": "chaleco", "color_chaleco": Color(0.85, 0.48, 0.2), "manga": "larga",
				"color_manga": Color(0.85, 0.48, 0.2),
				"pantalon": Color(0.3, 0.42, 0.3), "cuadros": Color(0.7, 0.18, 0.16),
				"zapatos": Color(0.3, 0.2, 0.14), "escala": 1.0,
			}
		# --- Fantasma (capítulo provisional): personajes inventados, cómicos.
		# La piel es pálida y algo azulada; lo transparente lo pone el
		# material (EnemigoFantasma), no el aspecto.
		"sin_cabeza":
			# Caballero antiguo de levita verde botella, chorrera blanca y
			# bigote retorcido. La cabeza la lleva en la mano (EnemigoSinCabeza).
			return {
				"piel": PIEL_FANTASMA, "pelo": Color(0.55, 0.55, 0.6), "peinado": "repeinado",
				"cejas": "rectas", "boca": "sonrisa", "barba": "bigotazo", "color_barba": Color(0.6, 0.6, 0.65),
				"camiseta": Color(0.18, 0.32, 0.26), "ropa": "traje", "manga": "larga", "color_corbata": Color(0.95, 0.95, 0.92),
				"pantalon": Color(0.2, 0.22, 0.24), "zapatos": Color(0.1, 0.1, 0.12), "botas": true, "escala": 1.04,
			}
		"vecina":
			# Señora del quinto: bata de casa de flores, rulos y zapatillas.
			return {
				"piel": PIEL_FANTASMA, "pelo": Color(0.7, 0.68, 0.74), "peinado": "rulos",
				"cejas": "enfadadas", "boca": "abierta", "ojos": "entornados",
				"camiseta": Color(0.62, 0.72, 0.86), "ropa": "rayas", "color_rayas": Color(0.92, 0.7, 0.8), "manga": "larga",
				"camiseta_larga": true, "pantalon": Color(0.62, 0.72, 0.86),
				"zapatos": Color(0.85, 0.55, 0.65), "escala": 0.94,
			}
		"ascensor":
			# Ascensorista de hotel antiguo: chaqueta granate con botones
			# dorados y gorra a juego.
			return {
				"piel": PIEL_FANTASMA, "pelo": Color(0.35, 0.35, 0.4), "peinado": "gorra", "color_gorro": Color(0.5, 0.12, 0.16),
				"cejas": "rectas", "boca": "sonrisa",
				"camiseta": Color(0.5, 0.12, 0.16), "ropa": "chaleco", "color_chaleco": Color(0.85, 0.68, 0.25), "manga": "larga",
				"color_manga": Color(0.5, 0.12, 0.16), "color_guante": Color(0.95, 0.95, 0.93),
				"pantalon": Color(0.14, 0.14, 0.18), "zapatos": Color(0.08, 0.08, 0.1), "escala": 1.0,
			}
		"armadura_vacia":
			# Armadura de acero de pies a cabeza; detrás de la visera no hay nadie.
			var acero := Color(0.48, 0.5, 0.55)
			return {
				"piel": acero, "pelo": acero, "peinado": "capucha_visor", "color_gorro": acero.darkened(0.08),
				"cejas": "rectas", "boca": "normal",
				"camiseta": acero, "ropa": "chaleco", "color_chaleco": acero.lightened(0.12), "manga": "larga",
				"color_manga": acero.darkened(0.1), "color_guante": acero.darkened(0.15),
				"pantalon": acero.darkened(0.12), "cinturon": Color(0.45, 0.3, 0.2), "hebilla": false,
				"zapatos": acero.darkened(0.2), "botas": true, "ancho": 1, "escala": 1.12,
			}
		"forzudo":
			# Forzudo de circo antiguo: malla de rayas rojas y blancas,
			# calvo, bigotazo y brazos enormes.
			return {
				"piel": PIEL_FANTASMA, "pelo": Color(0.2, 0.2, 0.24), "peinado": "calvo",
				"cejas": "enfadadas", "boca": "sonrisa", "barba": "bigotazo", "color_barba": Color(0.2, 0.2, 0.24),
				"camiseta": Color(0.85, 0.2, 0.2), "ropa": "rayas", "color_rayas": Color(0.96, 0.94, 0.9), "manga": "ninguna",
				"pantalon": Color(0.85, 0.2, 0.2), "cinturon": Color(0.15, 0.12, 0.1),
				"zapatos": Color(0.15, 0.12, 0.1), "botas": true, "ancho": 2, "escala": 1.2,
			}
		"medium":
			# La Médium: pañuelo morado en la cabeza, chal de flecos y grandes
			# gafas redondas. Va sentada a su mesa camilla (EnemigoMedium).
			return {
				"piel": PIEL_CLARA.darkened(0.04), "pelo": Color(0.25, 0.12, 0.1), "peinado": "gorro", "color_gorro": Color(0.45, 0.2, 0.55),
				"cejas": "rectas", "boca": "sonrisa", "ojos": "entornados", "extras": ["gafas_lectura"],
				"camiseta": Color(0.42, 0.1, 0.18), "ropa": "chaleco", "color_chaleco": Color(0.12, 0.1, 0.14), "manga": "larga",
				"color_manga": Color(0.42, 0.1, 0.18),
				"pantalon": Color(0.12, 0.1, 0.14), "zapatos": Color(0.1, 0.08, 0.08), "escala": 1.0,
			}
	return vecino(hash(tipo))


## Muñeco de lana (Doña Puntada): el mismo matón, pero todo de lana, piel
## incluida (ModelosPersonajes lo enrolla en hebras al ver "lana").
static func en_lana(a: Dictionary, semilla: int) -> Dictionary:
	var r := a.duplicate(true)
	var paleta := [Color(0.88, 0.36, 0.45), Color(0.4, 0.58, 0.9), Color(0.96, 0.8, 0.38), Color(0.5, 0.78, 0.5), Color(0.72, 0.52, 0.88), Color(0.96, 0.6, 0.35)]
	var k := absi(semilla)
	var principal: Color = paleta[k % paleta.size()]
	r["lana"] = principal
	for clave in r.keys():
		if r[clave] is Color:
			var c: Color = r[clave]
			if clave == "piel":
				# La «piel» es el ovillo principal; algo más clara que la ropa.
				r[clave] = principal.lightened(0.12)
				continue
			if clave == "lana":
				continue
			var p: Color = paleta[k % paleta.size()]
			k += 1
			r[clave] = p.darkened(0.3).lerp(p.lightened(0.15), c.get_luminance())
	r["ojos"] = "normal"
	r["boca"] = "sonrisa"
	r["barba"] = ""
	r["extras"] = []
	return r


## Vecinos y público: combinaciones al azar, estables por semilla.
static func vecino(semilla: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var pieles := [PIEL_CLARA, PIEL_MEDIA, PIEL_MORENA, PIEL_OSCURA, PIEL_CLARA.darkened(0.05)]
	var pelos := [Color(0.08, 0.06, 0.05), Color(0.35, 0.22, 0.12), Color(0.85, 0.7, 0.35), Color(0.75, 0.75, 0.75), Color(0.55, 0.2, 0.1)]
	var ropas := [Color(0.8, 0.25, 0.25), Color(0.25, 0.5, 0.75), Color(0.95, 0.85, 0.4), Color(0.4, 0.65, 0.4),
		Color(0.6, 0.4, 0.65), Color(0.9, 0.9, 0.88), Color(0.95, 0.6, 0.3), Color(0.3, 0.3, 0.35)]
	var peinados := ["corto", "calvo", "moño", "rulos", "melena", "gorra", "coronilla", "alborotado"]
	var ropa_tipos := ["camiseta", "polo", "sudadera", "rayas", "camisa_abierta"]
	var bocas := ["normal", "sonrisa", "abierta"]
	var a := {
		"piel": pieles[r.randi() % pieles.size()],
		"pelo": pelos[r.randi() % pelos.size()],
		"peinado": peinados[r.randi() % peinados.size()],
		"color_gorro": ropas[r.randi() % ropas.size()],
		"camiseta": ropas[r.randi() % ropas.size()],
		"ropa": ropa_tipos[r.randi() % ropa_tipos.size()],
		"color_rayas": ropas[r.randi() % ropas.size()].lightened(0.3),
		"manga": "corta" if r.randf() < 0.6 else "larga",
		"pantalon": [Color(0.25, 0.3, 0.45), Color(0.2, 0.2, 0.22), Color(0.6, 0.5, 0.38), Color(0.35, 0.28, 0.2)][r.randi() % 4],
		"zapatos": [Color(0.12, 0.1, 0.08), Color(0.9, 0.9, 0.9), Color(0.4, 0.25, 0.15)][r.randi() % 3],
		"boca": bocas[r.randi() % bocas.size()],
		"barriga": r.randi() % 3,
		"barba": ["", "", "bigote", "barba_corta", "barba"][r.randi() % 5],
		"escala": r.randf_range(0.9, 1.06),
	}
	return a


## Lista de matones que se pueden elegir como skin en esta versión.
static func skins_disponibles() -> Array[String]:
	return ["tambaleante", "cunado", "abrazafarolas", "camarero", "dormido",
		"casco", "carretilla", "martillo", "taladro", "senal",
		"surfista", "guiri", "palas", "helados", "pescador",
		"cabezazos", "portero", "regates", "tapon", "mister",
		"petanca", "baston", "silla", "tacataca", "boina",
		"tenista", "coleta", "engominado", "champan", "golf",
		"rayas", "verde", "capa", "pasamontanas", "pasamontanas_rojo"]
