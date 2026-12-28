# Guantazos: el juego completo (prólogo, 8 barrios y el barrio final)

Orden: prólogo → Borrachos → Obras → Playa → Futbolero → Jubilados → Cayetano →
Fantasma → Superhéroes → Rico abandonado (el campeón) → escena final →
estadísticas y clasificación mundial.

## Cómo abrir el juego

1. Abre **Godot 4.3** (el ejecutable que tienes en `Descargas\Godot_v4.3-stable_win64.exe\`).
2. En el gestor de proyectos: **Importar** → elige `C:\ruta\a\guantazos\project.godot`.
3. Pulsa **F5** (o el botón ▶). Empieza en el menú principal.

Sin abrir el editor (desde PowerShell):

```
& "$env:USERPROFILE\Downloads\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64.exe" --path C:\ruta\a\guantazos
```

Controles por defecto (se cambian en Opciones): WASD andar/esquivar, clic izquierdo/derecho
puños, Shift cámara lenta, Q comer, E interactuar, Tab inventario, M mapa, Esc menú.

## Versión para navegador (HTML)

Se exporta con un solo hilo y el modo gráfico Compatibility (preset «Web» en `export_presets.cfg`):

```
& "$env:USERPROFILE\Downloads\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64_console.exe" --headless --path C:\ruta\a\guantazos --export-release "Web" build/web/index.html
```

Para probarla en tu PC hace falta un servidor (no vale abrir el archivo con doble clic):

```
python -m http.server 8060 --directory C:\ruta\a\guantazos\build\web
```

y abrir `http://127.0.0.1:8060`. La carpeta `build/` no se sube al repositorio.

- **Carga**: barra de carga y botón «Jugar» (`web/shell.html`, imagen `web/pantalla_carga.png`). El clic deja al navegador activar el sonido y el ratón.
- **Ratón**: el navegador solo lo atrapa durante un clic; si se suelta (Esc), se abre la pausa y al clicar se vuelve a atrapar.
- **Fluidez**: en `[web]` de `config/numeros.cfg`: sin sombras del sol, sin contorno negro en los personajes, 60 % del público, barrios a menos de 50 m y física a 30 pasos por segundo. Para ver en PC cómo se ve con esos ajustes: variable de entorno `GUANTAZOS_WEB=1`.
- **Mayús repetida**: la primera vez que la pulsas 4 veces seguidas en Windows, un aviso explica el de «teclas especiales» y que la tecla se puede cambiar en Opciones.
- **Partida**: se guarda en el navegador. Si se borran sus datos, se pierde. En el navegador no hay botón «Salir».

## Jugar con el móvil (en horizontal)

En un móvil o tableta (o al tocar la pantalla) salen controles táctiles (`scripts/ui/controles_tactiles.gd`, números en `[movil]` de `config/numeros.cfg`):

- **Pulgar izquierdo**: joystick que aparece donde pones el dedo. Al borde, corres. En cámara lenta, desliza el pulgar hacia la flecha para esquivar (las indicaciones salen con flechas en vez de letras).
- **Pulgar derecho**: arrastra para mirar. Botones grandes **IZQ** y **DER** para los puños. **LENTO** (en las peleas) se toca una vez para la cámara lenta y otra para salir; mientras, arrastrar el dedo derecho dibuja la técnica. **COMER** y **USAR**.
- **Arriba**, junto al minimapa: pausa, mochila y mapa. Con un menú abierto, la **X** vuelve atrás (como Esc).
- En presentaciones y escenas, tocar la pantalla hace de clic.
- Los menús y textos se ven un 30 % más grandes; las ayudas dicen «toca» y «arrastra» en vez de tecla y clic; en Opciones no salen las teclas.
- En el navegador del móvil, «Jugar» pone pantalla completa y en horizontal si el navegador deja; en vertical sale un aviso para girar el móvil.
- Para probarlo en el PC: `--tactil` tras `--`, y el guion de prueba `tactil`.

## Final, estadísticas y clasificación mundial

- **Estadísticas**: se cuentan desde que empieza la partida (`scripts/reglas/estadisticas.gd`)
  y salen tras el «Fin». El tiempo es solo el jugado, sin pausas; se para al vencer al campeón.
  Prueba con datos falsos: `-- --pantalla=estadisticas` (solo desde Godot).
- **Dificultad progresiva**: cada barrio tiene su fila `[curva_<barrio>]` en `config/numeros.cfg`
  (aviso, golpes seguidos, cuántos atacan, técnicas del jefe y ritmo). Sube un poco en cada
  capítulo en vez de a saltos. Si borras la fila de un barrio, usa la del documento.
- **Modo Leyenda**: se abre al ver el final (queda guardado en los ajustes, no en la partida).
  Números en `[nivel_leyenda]`.
- **Clasificación mundial** (hoja de cálculo de Google, gratis). **Ya está conectada**: la hoja
  «Guantazos - clasificación» de tu Google Drive, con el programa `herramientas/clasificacion_google.gs`
  publicado como aplicación web. Su dirección está en `datos/clasificacion.cfg` (`url`); no lleva
  ninguna clave. La hoja es privada y el programa solo puede tocar esa hoja: deja leer y añadir
  marcas válidas (tiempo mínimo 20 min, apodos de hasta 12 letras, dificultades que existen,
  como mucho 30 marcas por minuto), nunca cambiar ni borrar. Sin conexión, el juego enseña la
  clasificación de este ordenador y guarda las marcas para enviarlas después.
  - Borrar una marca: abre la hoja y borra su fila (pestaña «marcas»). Las filas con versión
    «prueba» son de la comprobación y no salen en el juego.
  - Si cambias el programa: pégalo en la hoja (Extensiones → Apps Script) y en
    **Implementar → Gestionar implementaciones → editar → Versión nueva**, así la dirección no cambia.
  Apodos: con filtro (`datos/apodos_prohibidos.txt`).

## Dónde se cambian las cosas

| Qué | Dónde |
|---|---|
| Todos los números del juego | `config/numeros.cfg` (cada línea dice si es **[DOC]** del documento, **[SUSTITUTO]** puesto por mí o **[JUGABILIDAD]** ajuste para que se pueda jugar) |
| Datos de cada barrio (matones, jefe, maestro, técnica, guantes, regla) | `datos/barrios/borrachos.cfg`, `obras.cfg`, `playa.cfg` |
| Mapas de los barrios | `datos/mapas/*.json` (plano: `python tools/plano_barrios.py plano.png`) |
| Todos los textos (español, inglés, francés y alemán; la primera vez sale el idioma del sistema) | `idiomas/textos.csv` |
| Tabla de las 100 voces | `voces/tabla_voces.csv` |

## Herramientas

- `python tools/generar_sonidos.py` genera los efectos y la música (sintetizados, sin muestras de nadie) en `audio/`. Usa `--todo` para rehacerlos todos.
- `python tools/generar_voces.py` lee la tabla de voces y genera solo los audios que faltan o han cambiado. **No hay herramienta de voz elegida** (pendiente en el documento): el script dice cómo enchufar una. Mientras no haya audio, el juego enseña la frase como texto y sigue.
- Pruebas automáticas: `Godot_v4.3-stable_win64_console.exe --headless --path . -s res://tests/ejecutar.gd`
- `herramientas/` tiene una calle de pruebas y guiones que juegan solos (para comprobar peleas, derrota, jefe, etc.).

## Sustitutos que he puesto (pendientes o propuestas del documento)

Están marcados en el código y en `numeros.cfg`. Los principales:

- **Aviso de golpe**: solo los bordes rojos de la pantalla (`[aviso_bordes]` en `config/numeros.cfg`). Late más rápido al acercarse el golpe y se quita con Mayús.
- **Razón de una maniobra fallida**: texto bajo la mira (`segundos_razon_fallo` en `[efectos]`, textos `FALLO_*` en `idiomas/textos.csv`).
- **Público**: llega y se va andando, con dos posturas fijas (andando y animando) en vez de animación completa (`[publico]`).
- **Duración y detalles de la cámara lenta, daños, vidas, tiempos de aviso**: números provisionales marcados [SUSTITUTO].
- **Mapa del barrio**: la propuesta del apartado 10 (tres calles en cuadrícula), marcada como provisional en `borrachos.cfg`.
- **Nombres y precios de la comida**: Bocadillo, Pizza, Tarta, Lentejas; precio 50. Provisionales.
- **Frases de los vecinos** y frases del entrenador y del prólogo: provisionales.
- **Voces**: ninguna generada (herramienta pendiente). Todos los personajes usan la voz "hombre" por defecto; se cambia por personaje en una sección `[voces]` de `borrachos.cfg`.
- **Sonidos y música**: sintetizados por el script, provisionales.
- **Modelos**: personajes y objetos hechos con cubos (vóxel), provisionales.
- **Cinemática del jefe**: solo presentación (decisión tuya).
- **Skin**: se quita ese tipo de matón y los otros cuatro salen 5 veces cada uno (decisión tuya).
- **Tras vencer al jefe**: se abre el camino al barrio siguiente (Borrachos → Obras → Playa → Futbolero → Jubilados → Cayetano). Tras Borja Mari sale "Continuará".

## Decisiones tuyas que no están en el documento

- **Jefe de Obras con 5 o menos matones (o siempre):** los relevos pelean primero, de 9 en 9. Después entran los 5 reservados junto con la grúa. Cuando se rompe la puerta, sale el capataz.
- **Matones del capítulo 1:** 20, de los 5 tipos, sin el tipo de tu skin; los demás salen más veces.

## Entrar directamente en un barrio o fase (pruebas)

El juego publicado ya no tiene el panel de pruebas ni las teclas F6-F10: todo esto funciona solo abriendo el proyecto desde Godot (versión de depuración), desde PowerShell:

```
& "$env:USERPROFILE\Downloads\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64.exe" --path C:\ruta\a\guantazos -- --pantalla=barrio --barrio=playa
```

Añade `--fase=jefe`, `--fase=pirata` o `--fase=maestro` para ir directo a esa pelea (en Obras: `jefe`, `grua`, `capataz`, `maestro`; en el Futbolero: `jefe`, `arbitro`, `maestro`; en Jubilados: `jefe`, `costurera`, `maestro`; en Cayetano: `jefe`, `torero`, `maestro`).
En Superhéroes: `jefe`, `morado` (el jefe directo) y `maestro`.
`jefe` empieza con los relevos; `grua`, `capataz`, `pirata`, `arbitro`, `costurera`, `torero` y `morado` van directos al jefe con sus 5 reservados.
Antes, durante una pelea, **F6** forzaba la regla del barrio (arena, objeto que cae, dentadura, billete), **F7** el compañero del jefe (el loro, el láser de un linier, un muñeco de lana, el toro), **F8** un amago del enemigo libre más cercano y **F9** una tarjeta del árbitro.
El billete solo sale antes de que entre el jefe ([DOC]: nunca con sus últimos 5); con el jefe en la pelea F6 lo dice y no pasa nada.

Futbolero directo:

```
& "$env:USERPROFILE\Downloads\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64.exe" --path C:\ruta\a\guantazos -- --pantalla=barrio --barrio=futbolero
```

Jubilados y Cayetano directos:

```
& "$env:USERPROFILE\Downloads\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64.exe" --path C:\ruta\a\guantazos -- --pantalla=barrio --barrio=jubilados
& "$env:USERPROFILE\Downloads\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64.exe" --path C:\ruta\a\guantazos -- --pantalla=barrio --barrio=cayetano --fase=torero
```

## Mano a mano con los maestros: tres fases, series y guardia ([PROPUESTA], provisional)

Vale para los 6 maestros. Código en `scripts/combate/maestria.gd`; números en `[maestria]` de `config/numeros.cfg`.

- **Vida ×1,5** sobre la del documento (por «tienen poca vida»): `multiplicador_vida`.
- **Tres fases**: al bajar de 2/3 y de 1/3 de la vida, el maestro se para 1,3 s (no se le puede dañar), salen jirones de ropa y dice una frase. Cambia de modelo: en la fase 2, un moratón, arañazos, la ropa rota por delante y por detrás y manchas; en la fase 3, ojo morado, labio partido, chichón y la ropa hecha jirones. La barra de vida tiene dos marcas donde cambia de fase, y junto al nombre pone «Fase 2/3».
- **Series de golpes**: 1 golpe en la fase 1, 2 seguidos en la fase 2 y 3 en la fase 3, con un aviso algo más corto en cada fase. Los golpes que siguen en una serie avisan con el 75 % del tiempo. La serie sigue aunque esquives un golpe, y el contraataque no la corta (las técnicas sí).
- **Guardia**: a veces para tus puñetazos de frente (35 %, 50 % y 65 % según la fase). Cuando pega, se queda descubierto, pero solo le entran 3 golpes por ataque suyo; al cuarto se cubre y te la devuelve enseguida. Si le pegas contra la guardia, a veces también te la devuelve.
- **Guardia rota**: la barra naranja «GUARDIA» se llena con cada esquiva con tecla (mucho), cada golpe en el hueco y cada golpe parado (poco). Llena, sale «¡Guardia rota!»: queda aturdido 2,5 s, recibe un 50 % más de daño y le puedes pegar todo lo que quieras.
- **Muñecos de lana**: ahora son enteros de lana (ver Capítulo 5).

Para ver los daños sin pelear: `herramientas/vitrina.tscn -- --tipos=alvaro@0,alvaro@1,alvaro@2` (el número es el nivel de daño).

## Interfaz ([PROPUESTA], provisional)

- **Arriba a la izquierda**: el barrio en un cartel crema algo torcido y, debajo, una etiqueta negra con «Quedan N» y una barrita de progreso (sale de `matones` en `[barrio_<id>]`).
- **Arriba en el centro**: la barra del rival, como en los juegos de lucha: su cara en un recuadro (se rehace en cada fase, con los golpes), nombre, rombos de fase de los maestros (los que le quedan), vida con las marcas de fase y la guardia en 5 tramos.
- **Abajo a la izquierda**, solo lo tuyo: el guante de vida con el número dentro, energía (rayo) y concentración (ojo), y monedas y comida en chapas.
- **Abajo a la derecha**: las técnicas equipadas como cartas (trazo, nombre y coste). Se ven siempre en pelea y más grandes en cámara lenta; apagadas si no llega la energía.
- **Radar** con aro crema y muesca hacia donde miras. Los avisos grandes (`aviso_grande`, el cartel del barrio) salen torcidos, en dorado con borde de tinta.
- **Inventario con huecos**: 3 cartas de técnica (clic en un hueco y luego en una aprendida, o arrastrarla; clic derecho vacía), los guantes de cada mano en dos huecos grandes con su ficha («Guantes de cristal: daño ×1.5 · se rompen · récord 14», sacada de las reglas de `guantes.gd`) y la colección debajo; la comida en casillas con su número y huecos punteados libres.
- Piezas nuevas: `scripts/ui/vista_objeto.gd` (un modelo vóxel dentro de la interfaz, se pinta una vez) e `icono_hud.gd` (iconos dibujados y el trazo de cada técnica).

## Sensación de golpe ([PROPUESTA], provisional; números en `[sensacion]`)

- **Parón según la fuerza**: poco en un puñetazo, más en un golpe fuerte (contraataque, cristal, hormigón), bastante en una técnica y largo en el último golpe de la pelea.
- **La cámara acompaña al golpe** con un muelle: hacia el centro desde la mano que pega y hacia abajo si es al cuerpo. Cada técnica tiene su gesto: gancho hacia arriba, clavo hacia abajo, ola de lado, ovación hacia delante, bolso al cielo, bandeja de lado.
- **Cara o cuerpo**: mirando un poco hacia abajo pegas al cuerpo. En la cara, la cabeza se va atrás y el cuerpo se estira; en el cuerpo, se dobla y se aplasta. Suena distinto (`golpe_cuerpo`).
- **Sonido en capas**: el golpe, el quejido del matón (cada uno con su tono; los jefes más grave) y, en los fuertes, el «¡uy!» del público. Las variantes no se repiten dos veces seguidas.
- **Último KO**: cámara lenta con zoom, mirando al caído, y el público a tope. Los **maestros** caen primero de rodillas, aguantan un momento y se desploman, con el cartel «¡Maestro vencido!».
- **Al recibir**: la cabeza gira hacia donde empuja el golpe, la vista se emborrona (visión doble) y los guantes se apartan. Todo se escala con la opción de movimiento de cámara.
- **Pulsación recordada**: un puñetazo pulsado hasta 0,2 s antes de que la mano esté lista sale en cuanto puede.
- **Imán**: la comida del suelo (si cabe) y los caramelos vienen hacia ti a 3 m.
- **Técnica reconocida**: el trazo se ilumina en dorado, crece, suelta chispas y un anillo en la punta.
- Sonidos nuevos sintetizados en `tools/generar_sonidos.py`: `golpe_cuerpo_1-2`, `quejido_1-4`, `publico_uy`.

## Capítulo provisional, Fantasma: sustitutos y decisiones provisionales

Todo lo de Fantasma está en `datos/barrios/fantasma.cfg`, `datos/mapas/fantasma.json` y en las secciones de `config/numeros.cfg`
`[barrio_fantasma]`, `[fantasmas]`, `[sin_cabeza]`, `[vecina]`, `[ascensor]`, `[armadura_vacia]`, `[forzudo]`, `[medium]`, `[casa]`, `[tecnica_posesion]`, la línea `tolerancia_estrella` de `[tecnicas]` y las líneas `cadenas_*` de `[guantes]`. El plano está en `plano_fantasma.png`.

Entrar directo:

```
& "$env:USERPROFILE\Downloads\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64.exe" --path C:\ruta\a\guantazos -- --pantalla=barrio --barrio=fantasma
```

Con `--fase=jefe` (relevos y luego la casa con sus 5), `--fase=casa` (la casa directa) o `--fase=maestro` (la Médium). En una pelea, **F6** cambia los fantasmas: normales → siempre transparentes → siempre sólidos → normales (sale un aviso con el modo). **F7**, contra la casa, lanza ya un ataque (una vez puerta y otra lámpara).

- **Orden** (decisión tuya): va detrás de Cayetano; al vencer a su jefe se abre la salida hacia Fantasma (el único cambio en Cayetano: `siguiente = "fantasma"` y su salida). Superhéroes sigue fuera de la cadena. Etiqueta de capítulo: `CAPITULO_10` (el 7 sigue reservado a Ajedrez). Detrás de Fantasma sale «Continuará».
- **Magia** (decisión tuya): fantasmas de verdad, como excepción cómica. Sin rayos ni brillos: la transparencia es un tramado de puntos y la posesión se ve en los ojos (en blanco) y en la postura (brazos de sonámbulo).
- **Regla: a ratos transparentes.** Transparentes, los golpes los atraviesan (sonido y aviso «¡lo atraviesas!»). Se vuelven sólidos desde que empiezan a atacar hasta 1,2 s después; luego vuelven a ser transparentes al menos 3 s. Siempre parecen fantasmas: medio transparentes de verdad (se ve lo de detrás, una sola capa), flotando y balanceándose, con los pies borrados como una cola y su sombra en el suelo. Transparentes: casi invisibles (30 %), azul pálido, contorno pálido y flotan alto (45 cm). Sólidos: casi opacos (75 %), sus colores, contorno negro y bajan casi al suelo (15 cm). La diferencia se ve también a cámara lenta. Los números están en `[fantasmas]` (`opacidad_*`, `altura_flotar*`, `balanceo`, `metros_pies_desvanecidos`). En las pruebas la ventana más corta para pegar ha sido 2,7 s. Un golpe entre fantasmas (la posesión) vuelve sólido al que lo recibe.
- **Mapa**: calles estrechas y torcidas con farolas que parpadean, cementerio con muro y dos puertas, patios y pasadizos, y una calle en zigzag que sube hasta la Casa Encantada (el punto alto). La cuesta solo se ve, el suelo es llano [SUSTITUTO]. No es de noche: el cielo es el atardecer de todo el juego [SUSTITUTO].
- **Personajes sin nombre** (decisión tuya): en pantalla salen con una descripción.
- **Matones (25, Últimos), cada uno con su ataque**: el sin cabeza lleva la cabeza en la mano y a veces te la lanza (se esquiva como los vasos); la vecina coge aire y grita: si te pilla delante, te empuja 3 m; el del ascensor se hunde en el suelo y sale delante de ti tras 1 s de aviso (una luz que parpadea en el suelo y un «ding»), nunca dentro de una pared (probado: 31 salidas en peleas estrechas, 0 dentro); la armadura vacía pierde una pieza con cada golpe y al quitarle el casco se ve que no hay nadie; el forzudo lanza su pesa o pega con ella (la pesa le vuelve a los 2 s).
- **La Médium, maestra** (vida 290, daño 13): sentada en su silla de enea, flota un poco con su mesa camilla. Lanza velas o levanta la mesa y te la echa encima. La mesa choca: no te puedes meter dentro.
- **Posesión** (estrella con círculo, 35 de energía, 6 m): el matón poseído pone los ojos en blanco y pelea 5 s a tu favor, solo: va a por el enemigo más cercano y le pega; tú sigues con tu cámara y tus puños. Luego vuelve a ser enemigo (con 1 s de descanso). Mientras está poseído no le puedes pegar tú. A los maestros y jefes solo los deja quietos 2 s.
- **La estrella**: cinco puntas y un círculo, de un solo trazo, en cualquier orden (estrella y luego círculo o al revés), desde cualquier punta y en los dos sentidos; se acepta torcida, girada y con el círculo algo más grande o más pequeño. Es más larga que las otras: con la posesión equipada, la concentración baja a la mitad de velocidad mientras dibujas (`factor_concentracion`). Probado: con la barra llena se dibuja en unos 5 s y sobra un cuarto de barra.
- **La Casa Encantada, jefe** (vida 500, daño 18): la pelea es dentro del salón. No tiene cuerpo: se le pega a todo (paredes, puertas y lámparas cuando están abajo). Ataca con portazos (la puerta tiembla 1 s y sale volando hacia ti) y lamparazos (una sombra crece en el suelo 1 s y cae la lámpara; se queda abajo 1,6 s y se le puede pegar). Los dos se esquivan con la tecla o apartándote. Entran los 5 matones reservados a la vez que ella. En su recuadro sale una casita.
- **Guantes de cadenas** (y dorados): cuero negro con cadena de hierro; el dorado, con cadena de oro. Llegan a 4 m (el puño sale atado a su cadena), pegan ×1,3 y van a la mitad de velocidad.
- **Sustitutos**: música generada (órgano y silbidos); sonidos nuevos generados (ding, grito, cadenas, chirrido, atravesar, sólido, posesión); voces, solo texto.

## Capítulo 8, Superhéroes: sustitutos y decisiones provisionales

Todo lo de Superhéroes está en `datos/barrios/superheroes.cfg`, `datos/mapas/superheroes.json` y en las secciones de `config/numeros.cfg`
`[barrio_superheroes]`, `[aterrizaje]`, `[rayas]`, `[verde]`, `[capa]`, `[pasamontanas]`, `[pasamontanas_rojo]`, `[morado]`, `[armadura]`, `[calvo]`, `[tecnica_puno_al_suelo]` y las líneas `trueno_*` de `[guantes]`.

Entrar directo:

```
& "$env:USERPROFILE\Downloads\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64.exe" --path C:\ruta\a\guantazos -- --pantalla=barrio --barrio=superheroes
```

Con `--fase=jefe` (relevos y jefe), `--fase=morado` (el jefe directo) o `--fase=maestro`. En una pelea, **F6** hace caer a un superhéroe del cielo (si ya no quedan por caer, cae uno de más que no cuenta) y **F7** rompe una pieza de la armadura del jefe.

- **Sin barrio final** (decisión tuya): la ciudad crece hacia fuera y no hay hueco reservado para un campeón. Superhéroes está al oeste de Cayetano, debajo del hueco del capítulo 7 (Ajedrez, sin hacer), con la entrada mirando hacia él. Hasta que exista Ajedrez no se llega andando: solo con la prueba. Cayetano no cambia (sigue saliendo «Continuará»).
- **Mapa**: azoteas altas al fondo (5 a 8 plantas más, con depósitos de agua, antenas con luz roja, aparatos de aire y focos), calles anchas entre rascacielos, una calle en zigzag, callejones escondidos (el del maestro, detrás de la imprenta) y la antena de acero como punto alto. El jefe espera delante de un búnker de hormigón con puerta morada.
- **Personajes sin nombre** (decisión tuya): diseño propio, sin emblemas ni parecidos. En la pantalla salen con una descripción («el del traje de rayas», «el gigante morado», «el calvo de la silla»...).
- **Matones (25, Intermedios), cada uno con su ataque**: el del traje de rayas lanza una bola de cinta pegajosa desde lejos (se esquiva como los vasos); el grandote verde junta los puños y los deja caer (golpe fuerte, casi el doble de daño, avisa algo más: S); el de la capa se agacha, despega y embiste volando en línea recta (A o D); el del pasamontañas gris desaparece en una nube y sale a tu lado, dentro de lo que ves, ya pegando (aviso algo más corto); el del pasamontañas rojo baja el hombro y te empuja con el cuerpo (A o D).
- **Regla: matones que llegan volando**: un silbido y una sombra que crece en el suelo durante 1,5 s; al caer, 20 de daño a quien esté debajo (también a los matones). Se queda 1 s con la rodilla en el suelo: un golpe lo tumba. Uno por pelea de calle y dos contra el jefe (cuando ya está él); nunca contra el maestro. Los que caen son matones de esa misma pelea, así que el contador cuadra. Si contra el jefe ya no te quedan matones, no cae ninguno. La sombra mide 1,6 m de radio y se anda a 3 m/s: siempre da tiempo de salir (probado también pegado al borde, saliendo de lado).
- **El calvo de la silla, maestro** (vida 280, daño 13): calvo, con bigote, gafas y una manta de cuadros, en silla de ruedas. Rueda, pega desde la silla y a veces da un puñetazo al suelo que manda piedras por el suelo hacia ti (A o D).
- **Puño al suelo** (zigzag, 30 de energía, 25 de daño, 6 m): las piedras salen en línea hacia delante, 2,6 m de ancho, y dañan a cada rival que pillen según les llegan. El zigzag vale de 3 a 6 tramos, en los dos sentidos, y también una Z; tiene sus pruebas para no confundirse con U, ∩, 8 ni con las rectas.
- **El gigante morado, jefe** (vida 460, daño 20): enorme, con armadura dorada en 4 piezas (casco, peto y dos hombreras) y el puño derecho dorado. Solo recibe daño donde ya no tiene armadura: de frente, a la cara pega en el casco y al cuerpo (mirando abajo) en el peto; de lado (más de 35°), en la hombrera de ese lado. Cada pieza aguanta 45. Cada pieza rota lo hace un 12 % más rápido, descansa un 12 % menos y avisa un 4 % antes (nunca menos del 80 %). Los rombos junto a su nombre son las piezas que le quedan.
- **Guantes martillo** (y dorados): el guante es la cabeza de un martillo con runas inventadas, unida a la muñequera (sin dedos ni mango). Al pegar sale volando hasta 8 m (o hasta dar a alguien) y vuelve; pega a la ida y a la vuelta, una vez a cada rival en cada sentido. Hasta que vuelve, esa mano se queda vacía y no puede pegar. Siempre vuelve: si choca con una pared se da la vuelta, va a buscar la mano esté donde esté y a los 3 s vuelve sí o sí. El dorado: oro con runas blancas, se gana venciendo al jefe con todo el barrio limpio.
- **Sustitutos**: música base del juego (no hay música propia del barrio); sonidos nuevos generados (silbido de la caída, martillo en vuelo, piedras, armadura rota); la sombra de la caída usa la misma que los objetos que caen de Obras; la nube del pasamontañas es polvo; voces, solo texto.

## Capítulo 6, Cayetano: sustitutos y decisiones provisionales

Todo lo de Cayetano está en `datos/barrios/cayetano.cfg`, `datos/mapas/cayetano.json` y en las secciones de `config/numeros.cfg`
`[barrio_cayetano]`, `[billete]`, `[tenista]`, `[coleta]`, `[engominado]`, `[champan]`, `[golf]`, `[torero]`, `[toro]`, `[mayordomo]`, `[tecnica_la_bandeja]` y las líneas `cuernos_*` de `[guantes]`.
Se llega desde Jubilados por la salida del oeste, que se abre al vencer a Doña Puntada (`siguiente = "cayetano"` en `jubilados.cfg`).

- **Mapa**: avenida de chalés en diagonal; cada manzana es un chalé blanco con tejado de teja detrás de un seto alto, y los setos forman los pasillos. Club de tenis con su pista (líneas y red), campo de golf con el hoyo, la bandera y un búnker, cipreses en las calles y la plaza de toros pequeña al sur (barrera roja, tendidos, muro blanco con zócalo albero y ruedo de albero), con los toriles detrás. El punto alto es la bandera de la plaza (inventada: azul marino y blanca). El Mayordomo espera de pie, con las manos a la espalda, al final del callejón de detrás del seto.
- **Billetes**: 1 de cada 4 matones caídos. El billete sale del público y tarda 1,2 s en llegar; si se le pega en el aire, el matón se queda en el suelo; si llega, se levanta con media vida. Cada matón, una vez; nunca con el jefe ya en la pelea; nunca contra el maestro. Solo cuenta en el contador al caer del todo, y la pelea no se gana mientras haya un billete en el aire.
- **Matones**: el Tenista (raqueta; a veces un raquetazo de arriba, como un saque: S), la de la Coleta (látigo de 3 m, de lado o de arriba; se ve la coleta estirarse), el Engominado (golpes normales; si le das en la cabeza —un puñetazo normal, sin mirar abajo— a veces, un 35 %, se para 1,2 s a peinarse y no se defiende), la del Champán (vestido de fiesta y botella enorme; la agita y dispara el corcho desde lejos: daño 10, se esquiva como los vasos) y el del Golf (visera, pantalón granate —sustituto de los cuadros— y un solo guante; a veces un palazo a ras de suelo: W).
- **Borja Mari, «el Niño del Polo»** (vida 430, daño 18): traje de luces turquesa y oro, montera y capa. Pelea con golpes normales y, cada 8 s, saca la capa a un lado: el toro trota hasta ese lado (se ve venir), se marca una línea roja en el suelo y a los 1,2 s embiste. Se esquiva con la tecla del lado contrario o saliendo de la línea. Daño 25 al jugador y 30 a los matones que pille. No se le puede pegar ni le pasa nada; si falla, frena y vuelve a su sitio. Mientras torea, Borja Mari no pega. Los 5 reservados entran con él.
- **El Mayordomo** (vida 260, daño 12): frac, pajarita, guantes blancos y la mano izquierda siempre a la espalda. Solo pega con la derecha y se recupera algo antes que los demás («impecable»).
- **La Bandeja** (un 8): 30 de energía; la bandeja va al primer rival, rebota hasta 4 rivales distintos (18 de daño a cada uno) y vuelve a la mano. El 8 tiene más tolerancia que la U ([DOC]: «sé tolerante con el trazo»).
- **Guantes de cuernos** (y dorados): cuero negro con dos cuernos; daño ×1,2. Cada golpe lanza al matón 3 m por los aires (no a jefes ni maestros). 1 de cada 5 golpes el cuerno se queda clavado: esa mano tarda 1,2 s en soltarse y ese golpe no lanza.
- **Siguiente barrio**: hasta que exista el capítulo 7, al vencer a Borja Mari sale «Continuará».
- **Música y voces**: la música base del juego (sin piano de cóctel ni pasodoble todavía); voces, solo texto.

## Capítulo 5, Jubilados: sustitutos y decisiones provisionales

Todo lo de Jubilados está en `datos/barrios/jubilados.cfg`, `datos/mapas/jubilados.json` y en las secciones de `config/numeros.cfg`
`[barrio_jubilados]`, `[dentadura]`, `[boina]`, `[petanca]`, `[baston]`, `[silla]`, `[tacataca]`, `[costurera]`, `[muneco]`, `[dona_paca]`, `[caramelos]`, `[tecnica_lluvia_de_caramelos]` y las líneas `lana_*` de `[guantes]`.
Se llega desde el Futbolero por la salida del sur, que se abre al vencer al árbitro (`siguiente = "jubilados"` en `futbolero.cfg`).

- **Mapa**: parque con estanque (borde de piedra) y campo de petanca, soportales con columnas, patios con ropa tendida, bancos en las plazas y la torre del reloj (marca siempre las doce menos diez). Doña Puntada cose en la corrala del suroeste; Doña Paca espera sentada en un banco al fondo del callejón de los bancos.
- **Dentadura**: 1 de cada 5 matones vencidos (no la maestra, no los muñecos) suelta la dentadura: 1,4 veces más grande que el modelo base, da saltitos y muerde a los tobillos (golpe bajo). Como al Tapón, solo se le da mirando hacia abajo (las técnicas sí le dan). Vida 16, daño 6, como mucho 2 a la vez. No cuenta en el contador ni da botín, y la pelea no acaba hasta que cae.
- **Matones**: Petanca (lanza la bola a ras de suelo, rueda y llega de lado: A o D), Bastón (como el de la Señal, alcance 3,4 m), Silla de ruedas (embiste como el del Casco, más rápido, y si falla se pasa de largo derrapando), Taca-taca (se cubre de frente con el andador y empuja: si te da, te echa atrás), Boina (lanza la boina como los vasos del Camarero; si te da, te tapa el 80 % de la pantalla como la arena: agitar 0,7 s, la tecla de la opción o sola a los 5 s). Los números que no dice el documento son míos.
- **Doña Puntada** (vida 380, daño 18): no va a por ti; se queda tejiendo y no se defiende. Empieza con 2 muñecos y teje uno cada 6 s (3 a la vez como máximo). Si te acercas a menos de 2,5 m te pincha (0,8 s de aviso, se esquiva de lado). Si lo esquivas, la aguja se queda clavada 1,5 s. Los 5 reservados entran con ella. Al caer ella, sus muñecos se deshacen.
- **Muñecos de lana**: copian la ropa y la forma de un matón al azar de los barrios anteriores, pero hechos enteros de lana: hebras enrolladas por todo el cuerpo, la cabeza es un ovillo redondo (sin pelo, nariz ni orejas) con ojos de botón, boca cosida y una hebra suelta. Vida 20, daño 6, pelean a puñetazos. Al caer se deshacen en un ovillo. No cuentan, no dan botín y no sueltan dentadura.
- **Doña Paca** (vida 250, daño 12): pega bolsazos (60 %, de lado o de arriba) y golpes normales. Con cada bolsazo se le escapan 2 caramelos que caen junto a ti.
- **Lluvia de caramelos** (U invertida): 30 de energía; lanza el bolso al cielo y hace 20 de daño a todos los rivales a menos de 5 m (alrededor, no solo delante). Deja 6 caramelos en el suelo. Cada caramelo recogido cura un 2 %, como mucho un 10 % por pelea; no hacen daño al jugador.
- **Guantes de lana** (y dorados): manoplas de punto; daño ×0,8. Cada mano lleva su propia cuenta: cada 10 golpes acertados con esa mano, al que recibe el golpe le atas las manos 5 s (1,5 s a jefes y maestros) y no puede pegar. En los guantes se ve la lana que se va enrollando.
- **Música y voces**: la música base del juego (sin pasodoble todavía); voces, solo texto.

## Capítulo 4, Futbolero: sustitutos y decisiones provisionales

Todo lo del Futbolero está en `datos/barrios/futbolero.cfg`, `datos/mapas/futbolero.json` y en las secciones de `config/numeros.cfg`
`[barrio_futbolero]`, `[amagos]`, `[cabezazos]`, `[portero]`, `[regates]`, `[tapon]`, `[mister]`, `[arbitro]`, `[tarjetas]`, `[linieres]`, `[don_palco]`, `[tecnica_la_ovacion]` y las líneas `portero_*` de `[guantes]`.
Se llega desde Playa por la salida del sur, que se abre al vencer al pirata (único cambio en Playa: esa salida y `siguiente = "futbolero"`).

- **Mapa**: estadio viejo en el centro (gradas escalonadas, césped con líneas, portería, cuatro torres de focos como punto alto), túneles de vestuarios, palco, bar de peña y dos pistas de barrio con porterías. Los colores del césped, pistas y gradas son sustitutos.
- **Amagos** (sistema general, sirve para cualquier enemigo: basta con que su tipo diga con qué probabilidad amaga). En cámara lenta el lado se marca en **morado**, parpadea y tiembla (glitch), con un círculo tachado sin tecla. Si no pulsas nada, el golpe no llega y el enemigo se queda **vendido 1,6 s** (sustituto: «un momento»). Si pulsas W, A, S o D, te cae **el combo entero: 3 golpes seguidos** con 0,35 s entre ellos (sustitutos). Si a la vez viene un golpe de verdad, la tecla esquiva ese golpe y no cuenta como picar. **La primera vez**: el primer enemigo que amaga en la partida no mete combo; al acabar esa pelea ya se cuenta como aprendido.
- **Matones**: Cabezazos (embestida como el del Casco, con sus números), Portero (1,3 veces más alto; rodillazo a la cabeza, se esquiva con S), Regates (1 de cada 4 ataques es amago; regatea de lado mientras ronda), Tapón (mide 0,62; solo se le da con la vista **22º o más hacia abajo**, si no el golpe le pasa por encima y te lo dice), Entrenador (pizarra de tácticas como escudo de frente: quita el 85 %). El id interno del Entrenador es `mister` porque `entrenador` ya era el del prólogo. Colores, números y aspecto, los de la tabla; los que la tabla no dice (color de la cinta, de la gorra, de las botas del Regates) son míos.
- **Don Palco** (vida 240): espera sentado en su palco. Pelea con La Ovación (30 % de sus ataques: brazos abiertos arriba y palmada en la cabeza, se esquiva con S); su manera de pelear no está en el documento.
- **La Ovación** (U): aplauso con las dos manos; 25 de energía, daño 25, aturde 3 s (1 s a jefes y maestros).
- **Trazos curvos**: la U, la U invertida y el 8 se reconocen comparando el dibujo con plantillas, **solo con las formas de las 3 técnicas equipadas**. Las líneas rectas de los capítulos 1 a 3 siguen igual. Si dibujas la forma de una técnica que sabes pero no llevas equipada, te avisa «no está equipada» (no se lanza). Tolerancias en `[tecnicas]`: `tolerancia_curva`, `tolerancia_ocho` (el 8 más tolerante) y `proporcion_minima_curva` (una línea algo torcida sigue siendo línea).
- **Árbitro** (vida 420): golpes normales, 1 de cada 6 ataques es amago, y el 35 % de sus turnos saca tarjeta desde unos 4,5 m (se esquiva como los vasos del Camarero: andando o con su tecla). Amarilla 8; con una amarilla encima, la siguiente es roja: 18 y 1 s aturdido (no te mueves, no pegas y la vista se tambalea). Tras la roja se vuelve a empezar.
- **Linieres**: uno en cada banda del corro (este y oeste), corren para ponerse a tu altura. Cada 8–12 s (el primero a los 5 s, sustituto) uno levanta el banderín y se marca una franja roja en el suelo de 1,4 m durante 1,5 s; después sale el rayo a la altura del pecho. Se esquiva **saliendo de la franja o agachándote (S)**. Se turnan y nunca disparan a la vez. No se les puede pegar (no son enemigos de la pelea). Sin sonido de silbato: suena el aviso normal (sustituto).
- **Fase final**: tras los relevos (de 9 en 9) entran a la vez el árbitro, los linieres y los 5 reservados.
- **Guantes de portero** (y dorados): cinco dedos; dan **tortazos** de fuera hacia dentro en vez de puñetazos. Daño ×1,6, la mano se queda pegada 0,6 s y vuelve un 60 % más despacio («tardan más en recargarse», sustituto).
- **Música y voces**: la música base del juego (sin bombos ni cánticos todavía); voces, solo texto.

## Capítulo 3, Playa: sustitutos y decisiones provisionales

Todo lo de Playa está en `datos/barrios/playa.cfg`, `datos/mapas/playa.json` y en las secciones de `config/numeros.cfg`
`[arena]`, `[surfista]`, `[guiri]`, `[palas]`, `[helados]`, `[pescador]`, `[pirata]`, `[loro]`, `[enterrado]`, `[tecnica_la_ola]` y las líneas `garfio_*` de `[guantes]`.

- **Arena en los ojos**: cae de golpe cada 10–15 s (ráfaga de viento o la levanta un matón cercano); nunca en cámara lenta. Se limpia moviendo la cámara de lado a lado 0,7 s o sola a los 6 s. Opción **"Limpiar la arena con una tecla"** en Opciones (tecla R por defecto, se cambia en Controles). El dibujo de la arena es un sombreado de ruido (sustituto).
- **Surfista**: se cubre con la tabla por delante (quita el 85 % del daño) y pega tablazos de lado. **Guiri**: cada golpe que recibe grita y se enfada más (hasta 3: pega un 20 % más fuerte y descansa menos por nivel). **Palas**: como el del martillo de Obras, con una pala de playa. **Helados**: lanza bolas de helado (daño 8). **Pescador**: como el de la señal de Obras, con caña; se ve el sedal y el anzuelo.
- **La Ola**: se dibuja hacia un lado (izquierda o derecha) y aparta 3 m hacia ese lado a todos los que tengas delante (3 m de alcance, 70º a cada lado: sustituto). Cada puñetazo acertado le suma +3 de daño (de 15 hasta 45) y pone los guantes más azules; con carga gotean agua. Al lanzarla sale agua de los puños y la carga vuelve a cero. Solo carga si la tienes aprendida.
- **El Enterrado**: solo asoma la cabeza (del color de la arena) en la cala escondida. Sale de la arena para pelear y vuelve a enterrarse después (ganes o pierdas). **Su manera de pelear no está en el documento: pelea como un matón normal** con vida 230 y daño 12 (sustituto). En el mapa aparece al liberar el barrio.
- **Pirata**: vida 400, garfio en la mano izquierda, pata de palo, parche, tatuaje y loro. El garfio llega de 2,4 a 5 m con 1 s de aviso; se esquiva de lado (A o D). Si engancha, te arrastra hasta él y te da un cabezazo (daño 18). Más cerca pega puñetazos normales.
- **Loro**: va en el hombro del pirata y ataca cada 12–18 s con 1 s de aviso (daño 12). Se esquiva agachándose (S). De frente cae con 2 puñetazos y vuelve a los 20 s. De lado (40 % de las veces, sustituto) te giras solo hacia él, con el mismo giro que el empujón y la bola de Obras. Se va volando cuando cae el pirata.
- **Guantes de garfio** (y dorados): daño ×1,2. Si no hay nadie al alcance del puño, el garfio engancha a un matón hasta a 4 m y lo trae a 1,3 m. Tras acertar, la mano se queda enganchada 1 s antes de volver.
- **Música y voces**: la música de Playa es la sintetizada provisional; las voces, solo texto.

## Capítulo 2, Obras: sustitutos

Todo en `datos/barrios/obras.cfg`, `datos/mapas/obras.json` y las secciones `[caida]`, `[casco]`, `[carretilla]`, `[martillo]`, `[taladro]`, `[senal]`, `[alvaro]`, `[grua]`, `[capataz]` y `hormigon_*` de `numeros.cfg`.

- **La grúa**: la bola pasa cada 6 s con 1 s de aviso (daño 25) y siempre se esquiva agachándose (S, en cámara lenta, como todos los golpes). Si viene por detrás, te giras solo. La puerta tiene 200 de vida; al romperla sale el capataz.
- **Capataz**: vida 350, daño 18; a veces da un mazazo por arriba (se esquiva con S).
- **Guantes de hormigón** (y dorados): daño ×1,7, puñetazo a mitad de velocidad.

## La ciudad unida

- **Un solo mapa.** Los tres barrios se montan juntos y pegados, como dice `datos/mapas/ciudad.json`: la calle de salida de uno sigue en la del siguiente, sin hueco. Se pasa andando, sin fundido ni carga: al cruzar la raya cambian el cartel (la primera vez, «Capítulo N»), el contador, la música, el minimapa y el peligro del barrio. Volver atrás siempre se puede.
- **Barrera.** La salida al barrio siguiente tiene la barrera «Prohibido el paso» de pared a pared hasta vencer al jefe; entonces baja.
- **Lo que no se ve no se dibuja.** Un barrio a más de `[ciudad] distancia_ver` metros (110) no se dibuja y sus vecinos no se mueven; su hito (botella, grúa, barco) sí se ve de lejos. Medido en la entrada de Borrachos mirando hacia los otros barrios: 1181 llamadas de dibujo y 51 fps, frente a 1715 y 38 fps dibujándolo todo (gráfica Intel UHD).
- **Cómo funciona por dentro.** El barrio donde estás queda siempre en el origen, así que sus posiciones (plano, sitios, guardado) son las de siempre; al cruzar se corre todo el mundo (11 ms). Cargar los tres barrios tarda unos 3 s al entrar en la partida.
- **Mapa de la ciudad (M).** Sale la ciudad entera: los barrios construidos con lo explorado, un candado en los cerrados y «?» en los huecos de barrios que aún no existen. Clic (o rueda) en un barrio: se amplía y sale su ficha (capítulo, estado, matones vencidos, peleas ganadas, jefe, guantes del jefe, maestro, peligro, escondites, calles vistas y leyenda). Clic derecho, rueda hacia atrás o Esc: vuelta a la ciudad; Esc o M otra vez: se cierra. Las marcas de peleas y comida solo salen donde ya has estado, como en el minimapa; el maestro no sale hasta liberar el barrio.
- **Sustituto:** dónde van los barrios que aún no existen (los «?») y su tamaño. El documento no dice cuántos barrios habrá (apartado 13).
- **Minimapa** arriba a la derecha (y el radar de la pelea también). Dibuja también el barrio de al lado.

## Otros cambios de esta tanda

- **Flechas para volver a casa.** Al echarte del gimnasio hay flechas amarillas en el suelo que siguen las calles; al final está la pandilla. Al llegar por primera vez a Borrachos, otras flechas llevan a la pelea más cercana (se quitan al empezar una pelea).
- **Guante de cristal roto.** Ya no desaparece la mano: el guante revienta, el puño se queda desnudo, la mano sube una botella nueva, le rompe el culo y se la encaja girándola. Siguen siendo `cristal_segundos_sin_pegar` (10 s) sin pegar con esa mano.
- **Guantes azules (La Ola).** La carga sube con cada puñetazo acertado, pero el azul solo se ve con Shift (concentración) y al lanzarla.
- **Skins.** Se pueden elegir los tipos de matón de cada barrio (30 con Cayetano).

## Arreglos que tocan capítulos anteriores

- **Prólogo**: al echarte del gimnasio miras hacia la calle que lleva a la pandilla (con el mapa nuevo, mirar siempre al este chocaba con una pared).
- **Inventario**: ahora se pueden equipar todos los guantes dorados ganados. Antes solo salía el de cristal, así que el de hormigón dorado no se podía poner.
- **Obras → Playa**: al vencer al capataz se abre el camino a Playa (`siguiente = "playa"` en `obras.cfg`).
- **Barrera de las salidas**: estaba en un cruce y se podía rodear; ahora va junto al borde y de pared a pared (también se ha acercado al borde el poste con el nombre del barrio).
- **Concentración al dibujar (todas las técnicas)**: el tiempo real se contaba por fotograma en lugar de por paso de física. Por debajo de 60 fps la barra bajaba más rápido de lo debido, y por encima más lenta. Ahora va igual a cualquier velocidad.

## Versión para Windows

`build/windows/Guantazos.exe` es el juego entero en un solo archivo, con el
icono del guante (`icono.ico`) en el propio ejecutable: así sale en la barra
de tareas. Se rehace con:

    Godot_v4.3-stable_win64_console.exe --headless --path . --export-release "Windows" build/windows/Guantazos.exe

Guarda la partida en el mismo sitio que cuando se juega desde Godot.
