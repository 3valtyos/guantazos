"""Añade claves a idiomas/textos.csv si no están (uso interno al construir barrios).

Uso: python herramientas/anadir_textos.py archivo_con_lineas.csv
Cada línea: CLAVE,español,inglés,francés,alemán (formato CSV).
Si una línea trae menos idiomas, los que faltan se rellenan con el inglés
(apúntalo para traducirlo después).
"""
import csv
import io
import sys

RUTA = "idiomas/textos.csv"
existentes = set()
with open(RUTA, encoding="utf8") as f:
    for fila in csv.reader(f):
        if fila:
            existentes.add(fila[0])
nuevas = []
with open(sys.argv[1], encoding="utf8") as f:
    for fila in csv.reader(f):
        if fila and fila[0] not in existentes:
            while len(fila) < 5:
                fila.append(fila[2] if len(fila) > 2 else fila[1])
            nuevas.append(fila[:5])
            existentes.add(fila[0])
if nuevas:
    with open(RUTA, encoding="utf8") as f:
        texto = f.read()
    salida = io.StringIO()
    w = csv.writer(salida, lineterminator="\n")
    for fila in nuevas:
        w.writerow(fila)
    with open(RUTA, "a", encoding="utf8") as f:
        if not texto.endswith("\n"):
            f.write("\n")
        f.write(salida.getvalue())
print(f"{len(nuevas)} claves nuevas")
