"""Dibuja el plano de los barrios desde arriba y comprueba el mapa.

Lee datos/mapas/<barrio>.json y datos/mapas/ciudad.json (lo mismo que lee
el juego) y hace un PNG con calles, peleas, callejones, maestro, jefe y
puesto. Además comprueba:
  - que se puede llegar a todas partes (con el tamaño del jugador),
  - que no hay pasos tan estrechos que te quedes atascado,
  - que a cada pelea se llega al menos por dos caminos,
  - que los sitios de pelea tienen espacio para el corro del público.

Uso:  python tools/plano_barrios.py [salida.png] [barrio barrio ...]
      (sin barrios: todos los de la ciudad)
"""
import json
import math
import os
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPAS = os.path.join(RAIZ, "datos", "mapas")
RES = 0.5            # metros por celda para las comprobaciones
RADIO_JUGADOR = 0.5  # el jugador necesita esto de hueco a cada lado
ANCHO_MINIMO = 2.5   # ningún paso más estrecho que esto
RADIO_PELEA = 5.5    # config/numeros.cfg: radio del corro
MATONES = {"borrachos": 20, "obras": 25, "playa": 25, "futbolero": 25, "jubilados": 25, "cayetano": 25, "superheroes": 25, "fantasma": 25, "rico": 25}


def cargar(nombre):
    with open(os.path.join(MAPAS, nombre + ".json"), encoding="utf8") as f:
        return json.load(f)


# ---------------------------------------------------------------------
#  Geometría (la misma que usará el juego)
# ---------------------------------------------------------------------
def catmull(puntos, paso=1.0):
    """Curva suave que pasa por todos los puntos."""
    p = [np.array(q, float) for q in puntos]
    if len(p) < 3:
        return p
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        n = max(2, int(np.linalg.norm(p2 - p1) / paso))
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(p[-2])
    return out


def catmull_cerrada(puntos, paso=1.0):
    p = [np.array(q, float) for q in puntos]
    n = len(p)
    out = []
    for i in range(n):
        p0, p1, p2, p3 = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        k = max(2, int(np.linalg.norm(p2 - p1) / paso))
        for j in range(k):
            t = j / k
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(out[0])
    return out


def dentro_poligono(X, Z, pol):
    """Máscara de las celdas dentro de un polígono (regla par-impar)."""
    pol = [tuple(q) for q in pol]
    res = np.zeros(X.shape, bool)
    n = len(pol)
    for i in range(n):
        x1, z1 = pol[i]
        x2, z2 = pol[(i + 1) % n]
        cruza = ((z1 > Z) != (z2 > Z))
        with np.errstate(divide="ignore", invalid="ignore"):
            xc = (x2 - x1) * (Z - z1) / (z2 - z1 + 1e-12) + x1
        res ^= cruza & (X < xc)
    return res


def forma(X, Z, f):
    """Máscara de una forma: rect, círculo o polígono."""
    if "rect" in f:
        x0, z0, x1, z1 = f["rect"]
        return (X >= x0) & (X <= x1) & (Z >= z0) & (Z <= z1)
    if "poligono" in f:
        return dentro_poligono(X, Z, f["poligono"])
    cx, cz = f["centro"]
    return (X - cx) ** 2 + (Z - cz) ** 2 <= f["radio"] ** 2


def valla(X, Z, v):
    """Anillo de valla con huecos (puertas)."""
    cx, cz = v["centro"]
    d = np.sqrt((X - cx) ** 2 + (Z - cz) ** 2)
    anillo = np.abs(d - v["radio"]) <= v.get("ancho", 1.0) / 2
    ang = np.degrees(np.arctan2(Z - cz, X - cx))
    medio = np.degrees(v.get("hueco", 6.0) / 2 / v["radio"])
    for a in v.get("puertas", []):
        dif = np.abs((ang - a + 180) % 360 - 180)
        anillo &= dif > medio
    return anillo


def linea_calle(c):
    if c.get("cerrada"):
        return catmull_cerrada(c["puntos"])
    if c.get("tipo") == "anillo":
        cx, cz = c["centro"]
        r = c["radio"]
        return [np.array([cx + r * math.cos(a), cz + r * math.sin(a)]) for a in np.linspace(0, 2 * math.pi, 73)]
    if c.get("curva"):
        return catmull(c["puntos"])
    return [np.array(q, float) for q in c["puntos"]]


def pintar_linea(grid, X, Z, pts, ancho, valor=True):
    r = ancho / 2
    for a, b in zip(pts[:-1], pts[1:]):
        ab = b - a
        l2 = max(float(ab @ ab), 1e-9)
        x0, x1 = min(a[0], b[0]) - r, max(a[0], b[0]) + r
        z0, z1 = min(a[1], b[1]) - r, max(a[1], b[1]) + r
        i0, i1 = max(int(x0 / RES), 0), min(int(x1 / RES) + 2, grid.shape[1])
        j0, j1 = max(int(z0 / RES), 0), min(int(z1 / RES) + 2, grid.shape[0])
        if i0 >= i1 or j0 >= j1:
            continue
        px = X[j0:j1, i0:i1] - a[0]
        pz = Z[j0:j1, i0:i1] - a[1]
        t = np.clip((px * ab[0] + pz * ab[1]) / l2, 0, 1)
        dx = px - t * ab[0]
        dz = pz - t * ab[1]
        grid[j0:j1, i0:i1] |= (dx * dx + dz * dz) <= r * r


def rasterizar(m):
    w, h = m["tam"]
    nx, nz = int(w / RES), int(h / RES)
    X, Z = np.meshgrid((np.arange(nx) + 0.5) * RES, (np.arange(nz) + 0.5) * RES)
    abierto = np.zeros((nz, nx), bool)
    for c in m["calles"]:
        pintar_linea(abierto, X, Z, linea_calle(c), c["ancho"])
    for s in m.get("salidas", []):
        pintar_linea(abierto, X, Z, [np.array(q, float) for q in s["puntos"]], s["ancho"])
    for p in m.get("plazas", []):
        abierto |= forma(X, Z, p)
    for p in m.get("patios", []):
        abierto |= forma(X, Z, p)
    # Lo que no se pisa: agua, zanjas, obstáculos, vallas y edificios especiales
    for a in m.get("agua", []):
        abierto &= ~forma(X, Z, a)
    # La arena y los muelles se pisan aunque estén junto al agua o sobre ella
    for a in m.get("arena", []):
        abierto |= forma(X, Z, a)
    for mu in m.get("muelles", []):
        pintar_linea(abierto, X, Z, [np.array(q, float) for q in mu["puntos"]], mu["ancho"])
    for c in m.get("callejones", []):
        pintar_linea(abierto, X, Z, [np.array(q, float) for q in c["puntos"]], c["ancho"])
    for zj in m.get("zanjas", []) + m.get("obstaculos", []):
        abierto &= ~forma(X, Z, zj)
    for mu in m.get("muros", []):  # tapias (cementerio de Fantasma)
        g = np.zeros_like(abierto)
        pintar_linea(g, X, Z, [np.array(q, float) for q in mu["puntos"]], mu["ancho"])
        abierto &= ~g
    for v in m.get("vallas", []):
        abierto &= ~valla(X, Z, v)
    for e in m.get("edificios", {}).values():
        x0, z0, x1, z1 = e["rect"]
        dentro = (X >= x0) & (X <= x1) & (Z >= z0) & (Z <= z1)
        if e.get("entrable"):
            # Se entra por la puerta: el interior cuenta como abierto
            px, pz = e["puerta"]
            abierto |= dentro
            abierto |= (X - px) ** 2 + (Z - pz) ** 2 <= 1.6 ** 2
        else:
            abierto &= ~dentro
    return abierto, X, Z


def erosionar(g, radio):
    """Celdas donde cabe un círculo de ese radio."""
    n = int(math.ceil(radio / RES))
    out = g.copy()
    for dj in range(-n, n + 1):
        for di in range(-n, n + 1):
            if (dj * dj + di * di) * RES * RES > radio * radio + 1e-6:
                continue
            s = np.zeros_like(g)
            s[max(dj, 0):g.shape[0] + min(dj, 0), max(di, 0):g.shape[1] + min(di, 0)] = \
                g[max(-dj, 0):g.shape[0] + min(-dj, 0), max(-di, 0):g.shape[1] + min(-di, 0)]
            out &= s
    return out


def componentes(g):
    etiqueta = np.zeros(g.shape, int)
    n = 0
    for j, i in zip(*np.nonzero(g)):
        if etiqueta[j, i]:
            continue
        n += 1
        cola = deque([(j, i)])
        etiqueta[j, i] = n
        while cola:
            a, b = cola.popleft()
            for da, db in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                c, d = a + da, b + db
                if 0 <= c < g.shape[0] and 0 <= d < g.shape[1] and g[c, d] and not etiqueta[c, d]:
                    etiqueta[c, d] = n
                    cola.append((c, d))
    return etiqueta


def celda(p):
    return int(p[1] / RES), int(p[0] / RES)


def mas_cercana(etiq, p):
    """Etiqueta de la celda transitable más cercana a p (hasta 2 m)."""
    j, i = celda(p)
    best = None
    for r in range(0, int(2 / RES) + 1):
        for dj in range(-r, r + 1):
            for di in range(-r, r + 1):
                a, b = j + dj, i + di
                if 0 <= a < etiq.shape[0] and 0 <= b < etiq.shape[1] and etiq[a, b]:
                    return etiq[a, b]
    return best


def distancia_a_pared(abierto, p):
    cerr = np.argwhere(~abierto)
    j, i = celda(p)
    d = np.sqrt(((cerr[:, 0] - j) * RES) ** 2 + ((cerr[:, 1] - i) * RES) ** 2)
    return float(d.min()) if len(d) else 999.0


# ---------------------------------------------------------------------
#  Comprobaciones
# ---------------------------------------------------------------------
def objetivos(m):
    t = {"inicio": m["inicio"], "jefe": m["jefe"], "puesto": m["puesto"]}
    if m.get("maestro"):  # el barrio final no tiene maestro
        t["maestro"] = m["maestro"]
    for p in m["peleas"]:
        t[p["id"]] = p["pos"]
    for c in m.get("callejones", []):
        t[c["id"]] = c["puntos"][-1]
    for s in m.get("salidas", []):
        t["salida_" + s["a"]] = s["puntos"][-1]
    return t


def reparto(m, nombre):
    total = MATONES.get(nombre, 0)
    ps = m["peleas"]
    ini = np.array(m["inicio"], float)
    orden = sorted(range(len(ps)), key=lambda k: np.linalg.norm(np.array(ps[k]["pos"]) - ini))
    base, sobra = divmod(total, len(ps))
    cant = [base] * len(ps)
    for k in range(sobra):
        cant[orden[len(ps) - 1 - k]] += 1
    return {ps[k]["id"]: cant[k] for k in range(len(ps))}


def comprobar(m, nombre):
    abierto, X, Z = rasterizar(m)
    informe = []
    ok = True
    # 1. Llegar a todas partes con el tamaño del jugador
    paso = erosionar(abierto, RADIO_JUGADOR)
    et = componentes(paso)
    ini = mas_cercana(et, m["inicio"])
    for k, p in objetivos(m).items():
        e = mas_cercana(et, p)
        if e != ini:
            ok = False
            informe.append(f"  NO se llega a {k} {p}")
    # 2. Pasos estrechos: con un ancho mínimo todo sigue conectado
    ancho = erosionar(abierto, ANCHO_MINIMO / 2)
    et2 = componentes(ancho)
    ini2 = mas_cercana(et2, m["inicio"])
    for k, p in objetivos(m).items():
        if mas_cercana(et2, p) != ini2:
            ok = False
            informe.append(f"  Paso de menos de {ANCHO_MINIMO} m antes de {k}")
    # Zonas abiertas sueltas (rincones sin salida a los que no se llega)
    sueltas = (abierto & ~((et == ini) | ~paso))
    # 3 y 4. Peleas: espacio y dos caminos
    for p in m["peleas"]:
        c = np.array(p["pos"], float)
        hueco = distancia_a_pared(abierto, c)
        R = max(RADIO_PELEA + 1.0, hueco + 0.5)
        disco = (X - c[0]) ** 2 + (Z - c[1]) ** 2 <= R * R
        fuera = paso & ~disco
        etf = componentes(fuera)
        ini_f = mas_cercana(etf, m["inicio"]) if np.linalg.norm(c - np.array(m["inicio"])) > R + 2 else None
        dist = np.sqrt((X - c[0]) ** 2 + (Z - c[1]) ** 2)
        anillo = paso & (dist > R) & (dist <= R + 2.0)
        eta = componentes(anillo)
        bocas = 0
        total_anillo = ((dist > R) & (dist <= R + 2.0)).sum()
        abierto_todo = anillo.sum() > 0.8 * total_anillo
        for n in range(1, 0 if abierto_todo else eta.max() + 1):
            celdas = np.argwhere(eta == n)
            if len(celdas) < 3:
                continue
            labs = set(etf[a, b] for a, b in celdas)
            if ini_f is None or ini_f in labs:
                bocas += 1
        if abierto_todo:
            bocas = 99  # claro abierto: se llega desde cualquier lado
        bien = bocas >= 2 and hueco >= RADIO_PELEA + 1.0
        ok &= bien
        txt = "abierto por todos lados" if bocas == 99 else f"{bocas} caminos"
        informe.append(f"  {p['id']}: {txt}, {hueco:.1f} m libres alrededor" + ("" if bien else "  <-- MAL"))
    return ok, informe, abierto


# ---------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------
COL = {
    "fondo": (34, 30, 38), "edificio": (84, 72, 76), "ancha": (226, 214, 190), "media": (214, 200, 174),
    "estrecha": (196, 180, 152), "pasaje": (176, 160, 134), "anillo": (214, 200, 174), "plaza": (236, 226, 204),
    "patio": (196, 214, 170), "callejon": (230, 150, 80), "zanja": (110, 84, 60), "salida": (150, 200, 240),
    "agua": (60, 120, 190), "arena": (238, 214, 150), "roca": (120, 110, 100), "caseta": (200, 90, 80),
    "cesped": (118, 176, 92), "pista": (196, 120, 90), "tenis": (90, 150, 190), "golf": (140, 196, 110),
    "tierra": (196, 160, 110), "grada": (150, 130, 140), "cementerio": (150, 168, 120),
}
SUELOS = ("arena", "cesped", "pista", "tenis", "golf", "tierra", "cementerio")


def fuente(tam):
    for f in ("arialbd.ttf", "arial.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(f, tam)
        except OSError:
            pass
    return ImageFont.load_default()


def dibujar_barrio(m, nombre, titulo, escala=5):
    w, h = m["tam"]
    margen = 24
    img = Image.new("RGB", (int(w * escala) + margen * 2, int(h * escala) + margen * 2 + 60), COL["fondo"])
    d = ImageDraw.Draw(img)
    f_t, f, f_p = fuente(22), fuente(13), fuente(11)
    d.text((margen, 8), titulo, fill=(255, 255, 255), font=f_t)

    def P(q):
        return (margen + q[0] * escala, margen + 40 + q[1] * escala)

    # Capas pintadas en la misma rejilla que las comprobaciones
    abierto, X, Z = rasterizar(m)
    rgb = np.zeros(abierto.shape + (3,), np.uint8)
    rgb[:] = COL["edificio"]

    def capa(mask, col):
        rgb[mask & abierto] = col

    orden = {"pasaje": 0, "estrecha": 1, "media": 2, "anillo": 2, "ancha": 3}
    for c in sorted(m["calles"], key=lambda c: orden.get(c.get("tipo"), 2)):
        g = np.zeros_like(abierto)
        pintar_linea(g, X, Z, linea_calle(c), c["ancho"])
        capa(g, COL.get(c.get("tipo"), COL["media"]))
    for a in m.get("arena", []):
        capa(forma(X, Z, a), COL["arena"])
    for p in m.get("patios", []):
        capa(forma(X, Z, p), COL["patio"])
    for p in m.get("plazas", []):
        capa(forma(X, Z, p), COL[p["suelo"]] if p.get("suelo") in SUELOS else COL["plaza"])
    for sa in m.get("salidas", []):
        g = np.zeros_like(abierto)
        pintar_linea(g, X, Z, [np.array(q, float) for q in sa["puntos"][1:]] if len(sa["puntos"]) > 2 else [np.array(q, float) for q in sa["puntos"]], sa["ancho"])
        capa(g, COL["salida"])
    for c in m.get("callejones", []):
        g = np.zeros_like(abierto)
        pintar_linea(g, X, Z, [np.array(q, float) for q in c["puntos"]], c["ancho"])
        capa(g, COL["callejon"])
    capa(abierto & (rgb == np.array(COL["edificio"], np.uint8)).all(axis=2), COL["media"])
    for a in m.get("agua", []):
        rgb[forma(X, Z, a) & ~abierto] = COL["agua"]
    for mu in m.get("muelles", []):
        g = np.zeros_like(abierto)
        pintar_linea(g, X, Z, [np.array(q, float) for q in mu["puntos"]], mu["ancho"])
        rgb[g] = (150, 110, 70)
    for o in m.get("obstaculos", []):
        rgb[forma(X, Z, o)] = {"roca": COL["roca"], "chiringuito": (90, 160, 150)}.get(o.get("tipo"), COL["caseta"])
    for zj in m.get("zanjas", []):
        rgb[forma(X, Z, zj)] = COL["zanja"]
    if "estadio" in m:  # gradas
        rgb[forma(X, Z, m["estadio"]) & ~abierto] = COL["grada"]
    if "plaza_toros" in m:
        pt = m["plaza_toros"]
        rgb[forma(X, Z, {"centro": pt["centro"], "radio": pt["grada"]}) & ~abierto] = COL["grada"]
    for v in m.get("vallas", []):
        rgb[valla(X, Z, v)] = (240, 200, 40)
    for mu in m.get("muros", []):
        g = np.zeros_like(abierto)
        pintar_linea(g, X, Z, [np.array(q, float) for q in mu["puntos"]], mu["ancho"] + 0.4)
        rgb[g] = (70, 66, 70)
    if "cuesta" in m:  # la cuesta (solo se ve): rayas en lo que no se pisa
        cu = forma(X, Z, m["cuesta"]) & ~abierto
        rayas = ((X + Z) % 3.0) < 1.0
        rgb[cu & rayas] = (112, 96, 84)
    capa_img = Image.fromarray(rgb).resize((int(w * escala), int(h * escala)), Image.NEAREST)
    img.paste(capa_img, (int(P((0, 0))[0]), int(P((0, 0))[1])))
    for zj in m.get("zanjas", []):
        q = zj.get("centro") or zj["rect"][:2]
        d.text(P((q[0] - 4, q[1] - 2)), "zanja", fill=(255, 230, 150), font=f_p)
    for et in m.get("etiquetas", []):
        x, z = P(et["pos"])
        d.text((x, z), et["texto"], fill=tuple(et.get("color", [255, 255, 255])), font=f)
    # Azoteas: rascacielos cuyas azoteas se ven desde la calle (Superhéroes)
    for a in m.get("azoteas", []):
        x0, z0, x1, z1 = a["rect"]
        d.rectangle([P((x0, z0)), P((x1, z1))], fill=(58, 52, 70), outline=(150, 140, 190), width=2)
        for k in range(int(x0), int(x1), 4):
            d.line([P((k, z0)), P((min(k + (z1 - z0), x1), min(z0 + (x1 - k), z1)))], fill=(80, 72, 100), width=1)
    if "cuesta" in m:
        q = m["cuesta"]["poligono"][0]
        d.text(P((q[0] + 2, q[1] + 4)), "cuesta arriba hacia la casa", fill=(230, 210, 190), font=f_p)
    if m.get("estilo") == "fantasma":  # lápidas del cementerio (solo dibujo)
        for pl in m.get("plazas", []):
            if pl.get("suelo") == "cementerio":
                x0, z0, x1, z1 = pl["rect"]
                for zz in (z0 + 3, z1 - 3):
                    for xx in range(int(x0) + 3, int(x1) - 1, 4):
                        d.rectangle([P((xx - 0.7, zz - 1)), P((xx + 0.7, zz + 1))], fill=(190, 190, 195), outline=(60, 60, 60))
    for k, e in m.get("edificios", {}).items():
        x0, z0, x1, z1 = e["rect"]
        if e.get("uso") == "reservado_campeon":
            d.rectangle([P((x0, z0)), P((x1, z1))], outline=(220, 120, 120), width=3)
            d.text(P((x0 + 6, (z0 + z1) / 2 - 6)), "MANZANA CENTRAL (reservada al campeón)", fill=(255, 200, 200), font=f)
            d.text(P((x0 + 6, (z0 + z1) / 2 + 2)), "rascacielos con azotea", fill=(200, 190, 230), font=f_p)
            continue
        d.rectangle([P((x0, z0)), P((x1, z1))], fill=(120, 60, 60), outline=(255, 255, 255), width=2)
        etiqueta = {"gimnasio": "GIMNASIO", "bar_jefe": "BAR DEL JEFE", "bodega": "BAR CERRADO",
                    "caseta_maestro": "CASETA", "grua": "GRÚA", "barco": "BARCO PIRATA", "vestuario": "VESTUARIO",
                    "palco": "PALCO", "casa_costurera": "COSTURERA", "toriles": "TORILES", "cuartel": "CUARTEL",
                    "casa_encantada": "CASA ENCANTADA (se pelea dentro)"}.get(k, k)
        d.text(P((x0 + 0.5, z0 + 0.5)), etiqueta, fill=(255, 255, 255), font=f_p)
    for a in m.get("arcos", []):
        x, z = P(a["pos"])
        d.rectangle([x - 9, z - 4, x + 9, z + 4], outline=(60, 50, 60), width=3)
        d.text((x + 11, z - 7), a.get("tipo", "arco"), fill=(40, 30, 40), font=f_p)
    # Marcas
    rep = reparto(m, nombre)

    def circulo(q, r, fill, txt, col_txt=(255, 255, 255)):
        x, z = P(q)
        d.ellipse([x - r, z - r, x + r, z + r], fill=fill, outline=(255, 255, 255), width=2)
        tw = d.textlength(txt, font=f)
        d.text((x - tw / 2, z - 8), txt, fill=col_txt, font=f)

    for p in m["peleas"]:
        x, z = P(p["pos"])
        r = RADIO_PELEA * escala
        d.ellipse([x - r, z - r, x + r, z + r], outline=(220, 40, 40), width=3)
        circulo(p["pos"], 14, (200, 40, 40), f"{rep[p['id']]}")
        x, z = P(p["pos"])
        d.text((x + 16, z - 22), p["id"].upper() + (" · reto" if p.get("reto") else ""), fill=(120, 0, 0), font=f)
    circulo(m["jefe"], 16, (40, 40, 40), "JEFE")
    if m.get("maestro"):
        circulo(m["maestro"], 13, (40, 90, 170), "M")
    circulo(m["puesto"], 13, (40, 140, 70), "€")
    circulo(m["inicio"], 11, (240, 200, 40), "I", (0, 0, 0))
    hito = m.get("hito")
    if hito:
        x, z = P(hito["pos"])
        d.polygon([(x, z - 16), (x - 9, z + 8), (x + 9, z + 8)], fill=(250, 220, 60), outline=(0, 0, 0))
        d.text((x - 60, z + 10), f"{hito['tipo']} ({hito['alto']} m)", fill=(255, 240, 160), font=f_p)
    premio = {"maestro": "maestro", "comida": "comida", "dinero": "dinero", "atajo": "atajo"}
    for c in m.get("callejones", []):
        x, z = P(c["puntos"][-1])
        d.text((x + 6, z + 2), "* " + premio[c["premio"]], fill=(255, 190, 110), font=f)
    for s in m.get("salidas", []):
        x, z = P(s["puntos"][-1])
        txt = "hacia " + s["a"].upper() + (" (se abre al vencer al jefe)" if s["abre"] != "siempre" else "")
        tw = d.textlength(txt, font=f)
        d.text((min(x - tw / 2, img.width - tw - 4), z + 12), txt, fill=(170, 220, 255), font=f)
    # Leyenda
    ly = img.height - 18
    lx = margen + 120
    for txt, col in (("I inicio", (240, 200, 40)), ("número = matones de la pelea", (200, 40, 40)), ("M maestro", (40, 90, 170)),
                     ("€ puesto", (40, 140, 70)), ("callejón oculto", COL["callejon"]), ("patio", COL["patio"]), ("hito alto", (250, 220, 60))) + ((("azotea", (150, 140, 190)),) if m.get("azoteas") else ()):
        d.rectangle([lx, ly + 2, lx + 10, ly + 12], fill=col)
        d.text((lx + 14, ly), txt, fill=(230, 230, 230), font=f_p)
        lx += d.textlength(txt, font=f_p) + 30
    # Escala: 10 m
    x, z = P((2, h - 3))
    d.line([x, z, x + 10 * escala, z], fill=(255, 255, 255), width=3)
    d.text((x, z - 16), "10 m", fill=(255, 255, 255), font=f_p)
    return img


def dibujar_ciudad(c, escala=0.9):
    # Los barrios planeados (aún sin construir en el juego) se dibujan como los construidos
    c = dict(c, barrios=c["barrios"] + c.get("planeados", []))
    xs = [b["origen"][0] for b in c["barrios"] + c["reservados"]] + [b["origen"][0] + b["tam"][0] for b in c["barrios"] + c["reservados"]]
    zs = [b["origen"][1] for b in c["barrios"] + c["reservados"]] + [b["origen"][1] + b["tam"][1] for b in c["barrios"] + c["reservados"]]
    x0, z0 = min(xs) - 20, min(zs) - 20
    w, h = max(xs) - x0 + 20, max(zs) - z0 + 20
    img = Image.new("RGB", (int(w * escala), int(h * escala) + 34), COL["fondo"])
    d = ImageDraw.Draw(img)
    f, f_t = fuente(13), fuente(18)
    d.text((8, 6), "LA CIUDAD (crece hacia fuera)", fill=(255, 255, 255), font=f_t)

    def P(q):
        return ((q[0] - x0) * escala, (q[1] - z0) * escala + 34)

    centros = []
    centro_de = {}
    # Orden de la espiral: los construidos, el 7 reservado, los planeados y el campeón
    construidos = [b for b in c["barrios"] if b not in c.get("planeados", [])]
    resto = [b for b in c["reservados"] if b["id"] != "campeon"]
    campeon = [b for b in c["reservados"] if b["id"] == "campeon"]
    for b in construidos + resto + c.get("planeados", []) + campeon:
        ox, oz = b["origen"]
        tw_, th_ = b["tam"]
        construido = b in c["barrios"]
        campeon = b["id"] == "campeon"
        col = (200, 150, 90) if construido else ((150, 60, 60) if campeon else (70, 64, 74))
        d.rectangle([P((ox, oz)), P((ox + tw_, oz + th_))], fill=col, outline=(255, 255, 255) if construido else (130, 120, 140), width=2)
        nombre = {"borrachos": "1 BORRACHOS", "obras": "2 OBRAS", "playa": "3 PLAYA", "futbolero": "4 FUTBOLERO",
                  "jubilados": "5 JUBILADOS", "cayetano": "6 CAYETANO", "superheroes": "8 SUPERHÉROES", "fantasma": "7 FANTASMA", "rico": "FINAL: RICO",
                  "campeon": "CAMPEÓN", "reservado_7": "7 AJEDREZ (sin hacer)"}.get(b["id"], "reservado")
        cx, cz = P((ox + tw_ / 2, oz + th_ * (0.15 if b["id"] == "superheroes" else 0.5)))
        tw = d.textlength(nombre, font=f)
        d.text((cx - tw / 2, cz - 8), nombre, fill=(255, 255, 255), font=f)
        centros.append((cx, cz))
        centro_de[b["id"]] = (cx, cz)
    # El orden: una línea por cada calle que abre el barrio siguiente; en gris,
    # lo que llegará cuando exista Ajedrez (del 7 se pasará a Superhéroes).
    for e in c.get("enlaces", []):
        if e.get("de") in centro_de and e.get("a") in centro_de:
            d.line([centro_de[e["de"]], centro_de[e["a"]]], fill=(250, 220, 60), width=2)
    if "reservado_7" in centro_de and "superheroes" in centro_de:
        d.line([centro_de["reservado_7"], centro_de["superheroes"]], fill=(120, 110, 130), width=2)
    for e in c.get("enlaces", []):
        if "puntos" in e:
            d.line([P(q) for q in e["puntos"]], fill=(170, 220, 255), width=6)
    return img


TITULOS = {"borrachos": "CAPÍTULO 1 · BARRIO DE LOS BORRACHOS", "obras": "CAPÍTULO 2 · OBRAS", "playa": "CAPÍTULO 3 · PLAYA",
           "futbolero": "CAPÍTULO 4 · FUTBOLERO", "jubilados": "CAPÍTULO 5 · JUBILADOS", "cayetano": "CAPÍTULO 6 · CAYETANO",
           "superheroes": "CAPÍTULO 8 · SUPERHÉROES", "fantasma": "FANTASMA", "rico": "BARRIO FINAL · RICO ABANDONADO (plano propuesto)"}


def main():
    salida = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "plano_barrios.png")
    ciudad = cargar("ciudad")
    imgs = []
    todo_ok = True
    elegidos = sys.argv[2:] or [x["id"] for x in ciudad["barrios"]]
    for b in elegidos:
        m = cargar(b)
        ok, informe, _ = comprobar(m, b)
        todo_ok &= ok
        print(f"{b}: {'BIEN' if ok else 'HAY PROBLEMAS'}")
        print("\n".join(informe))
        imgs.append(dibujar_barrio(m, b, TITULOS.get(b, b.upper())))
    imgs.append(dibujar_ciudad(ciudad))
    # Dos columnas
    filas = [imgs[i:i + 2] for i in range(0, len(imgs), 2)]
    W = max(sum(im.width for im in f) for f in filas)
    H = sum(max(im.height for im in f) for f in filas) + 10 * len(filas)
    lienzo = Image.new("RGB", (W, H), COL["fondo"])
    y = 0
    for f in filas:
        x = (W - sum(im.width for im in f)) // 2
        for im in f:
            lienzo.paste(im, (x, y))
            x += im.width
        y += max(im.height for im in f) + 10
    lienzo.save(salida)
    print("Plano:", salida)
    sys.exit(0 if todo_ok else 1)


if __name__ == "__main__":
    main()
