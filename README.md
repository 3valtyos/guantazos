# 🥊 Guantazos

Te echan del gimnasio y te tiran tus trastos. Entre ellos, los guantes del campeón. Así que vas a por él: barrio a barrio, a guantazos.

![Guantazos](captura.png)

## ▶️ [Jugar ahora](https://3valtyos.github.io/guantazos/)

🕹️ [Jugar en itch.io](https://3valtyos.itch.io/guantazos) · 💻 [Descargar para Windows](https://3valtyos.github.io/guantazos/descargas/guantazos_windows.zip) · ▶️ [Tráiler](https://youtu.be/_6Q2jdcg4l4) · 📺 [YouTube](https://www.youtube.com/@3valtyos) · 🎵 [TikTok](https://www.tiktok.com/@3valtyos) · 💬 [Cuéntame tu idea o un fallo](https://github.com/3valtyos/guantazos/issues)

Es gratis. Se juega en el navegador (ordenador o móvil en horizontal) o con la versión para Windows. En español, English, Français y Deutsch.

## Qué tiene

- 🥊 Boxeo callejero en primera persona: cuando te van a pegar, el tiempo va a cámara lenta. Esquiva hacia donde marca la flecha y contraataca.
- 🏘️ 9 barrios, 9 jefes y una regla distinta en cada uno: arena en los ojos, tarjetas del árbitro, una grúa, una casa encantada…
- ✍️ Técnicas que se lanzan dibujando con el ratón o el dedo.
- 🦵 Un jefe final que se pincha y crece hasta los 9 metros.
- 🏆 Clasificación mundial por dificultad.

## Controles

| Acción | Ordenador | Móvil |
|---|---|---|
| Andar / esquivar | W A S D | joystick del pulgar izquierdo |
| Mirar | ratón | arrastrar con el pulgar derecho |
| Puños | clic izquierdo y derecho | botones IZQ y DER |
| Cámara lenta | Shift | botón LENTO |
| Técnicas | dibujar con el ratón en cámara lenta | dibujar con el dedo en cámara lenta |
| Comer / usar | Q / E | COMER / USAR |
| Mochila / mapa / menú | Tab / M / Esc | botones de arriba |

Las teclas se cambian en Opciones.

## Privacidad

La partida se guarda en tu navegador u ordenador. Si al final pones tu apodo en la clasificación mundial, se envían el apodo, el tiempo, la dificultad y la versión a una hoja de cálculo de Google (`herramientas/clasificacion_google.gs`). No hay ninguna clave dentro del juego.

## El proyecto

Hecho con [Godot 4.3](https://godotengine.org/) (GL Compatibility). Abre `project.godot` con Godot 4.3. Todo lo técnico está en [LEEME.md](LEEME.md): dónde se cambian los números, cómo exportar y cómo se prueba.

| Carpeta | Qué hay |
|---|---|
| `scripts/` | Todo el juego |
| `datos/`, `config/` | Barrios, técnicas, mensajes y números |
| `idiomas/` | Textos en 4 idiomas |
| `audio/`, `voces/` | Sonidos y música, generados por `tools/` |
| `tests/` | Pruebas: `godot --headless --path . -s res://tests/ejecutar.gd` |
| `docs/` | La versión web que se juega en GitHub Pages |

## Hecho con IA

El código, los textos, los gráficos (hechos con código), la música y los sonidos se han hecho con ayuda de IA. La voz de los vídeos es sintética (Kokoro).
