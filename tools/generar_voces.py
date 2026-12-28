"""Genera las 100 voces del juego desde voces/tabla_voces.csv.

La tabla tiene una fila por audio: frase, voz, idioma, archivo
(25 frases x hombre/mujer x es/en). El texto de cada frase sale de
idiomas/textos.csv (clave FRASE_<frase>), así que cambiar una frase en el
archivo de traducciones y volver a ejecutar rehace solo esa.

Solo se regeneran los audios que han cambiado (texto, voz, idioma o
herramienta) o que faltan: se guarda una huella de cada uno en
voces/huellas.json.

PENDIENTE (apartado 13 del documento): qué herramienta de voz usar. Este
script no elige ninguna. Para enchufar una, escribe una función
    def mi_herramienta(texto, voz, idioma, ruta_wav): ...
que cree el .wav en ruta_wav y añádela a HERRAMIENTAS. Regla del documento:
no imitar voces de personas reales.

Mientras no haya audio, el juego muestra la frase como texto y sigue.

Uso:
    python tools/generar_voces.py --herramienta NOMBRE
    python tools/generar_voces.py --lista      # muestra qué falta o cambió
"""
import csv
import hashlib
import json
import os
import sys

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TABLA = os.path.join(RAIZ, "voces", "tabla_voces.csv")
TEXTOS = os.path.join(RAIZ, "idiomas", "textos.csv")
HUELLAS = os.path.join(RAIZ, "voces", "huellas.json")

# nombre -> función(texto, voz, idioma, ruta_wav)
HERRAMIENTAS = {}


def leer_textos():
    with open(TEXTOS, encoding="utf8") as f:
        filas = list(csv.reader(f))
    cab = filas[0]
    col = {idioma: cab.index(idioma) for idioma in cab[1:]}
    return {fila[0]: {i: fila[c] for i, c in col.items()} for fila in filas[1:] if fila}


def leer_tabla():
    with open(TABLA, encoding="utf8") as f:
        return list(csv.DictReader(f))


def huella(texto, voz, idioma, herramienta):
    return hashlib.sha1(f"{herramienta}|{voz}|{idioma}|{texto}".encode("utf8")).hexdigest()


def main():
    herramienta = None
    if "--herramienta" in sys.argv:
        herramienta = sys.argv[sys.argv.index("--herramienta") + 1]
    textos = leer_textos()
    tabla = leer_tabla()
    huellas = {}
    if os.path.exists(HUELLAS):
        with open(HUELLAS, encoding="utf8") as f:
            huellas = json.load(f)
    pendientes = []
    for fila in tabla:
        clave = "FRASE_" + fila["frase"]
        if clave not in textos:
            print("falta el texto", clave, "en idiomas/textos.csv")
            continue
        texto = textos[clave][fila["idioma"]]
        ruta = os.path.join(RAIZ, "voces", fila["archivo"])
        h = huella(texto, fila["voz"], fila["idioma"], herramienta or "")
        if not os.path.exists(ruta) or huellas.get(fila["archivo"]) != h:
            pendientes.append((fila, texto, ruta, h))
    print(f"{len(tabla)} audios en la tabla, {len(pendientes)} por generar")
    if "--lista" in sys.argv or herramienta is None:
        for fila, texto, _, _ in pendientes[:10]:
            print("  ", fila["archivo"], "·", texto)
        if herramienta is None:
            print("\nNo hay herramienta de voz elegida (pendiente en el documento).")
            print("Herramientas disponibles:", ", ".join(HERRAMIENTAS) or "ninguna todavía")
        return
    if herramienta not in HERRAMIENTAS:
        sys.exit(f"Herramienta desconocida: {herramienta}")
    generar = HERRAMIENTAS[herramienta]
    for fila, texto, ruta, h in pendientes:
        os.makedirs(os.path.dirname(ruta), exist_ok=True)
        generar(texto, fila["voz"], fila["idioma"], ruta)
        huellas[fila["archivo"]] = h
        with open(HUELLAS, "w", encoding="utf8") as f:
            json.dump(huellas, f, indent=1, ensure_ascii=False)
        print("generado", fila["archivo"])


if __name__ == "__main__":
    main()
