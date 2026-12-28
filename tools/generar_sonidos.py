"""Genera los efectos y la música provisional del juego (audio/*.wav).

Todo está sintetizado aquí mismo (sin muestras de nadie): son SUSTITUTOS
para poder jugar con sonido hasta que haya audio definitivo. Para cambiar un
sonido, edita su función y vuelve a ejecutar:

    python tools/generar_sonidos.py            # genera solo los que faltan
    python tools/generar_sonidos.py --todo     # los rehace todos

Necesita numpy.
"""
import os
import sys
import wave

import numpy as np

SR = 22050
CARPETA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
rng = np.random.default_rng(7)


# ---------------------------------------------------------------- utilidades

def t(seg):
    return np.arange(int(SR * seg)) / SR


def env(n, ataque=0.005, caida=0.2, forma=1.0):
    """Envolvente ataque rápido + caída exponencial."""
    x = np.arange(n) / SR
    a = np.clip(x / max(ataque, 1e-4), 0, 1)
    d = np.exp(-x / max(caida, 1e-4)) ** forma
    return a * d


def ruido(seg):
    return rng.uniform(-1, 1, int(SR * seg))


def paso_bajo(x, corte):
    """Filtro de un polo (suave, barato)."""
    a = np.exp(-2 * np.pi * corte / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def paso_alto(x, corte):
    return x - paso_bajo(x, corte)


def barrido(f0, f1, seg, forma="sin"):
    tt = t(seg)
    f = f0 * (f1 / f0) ** (tt / seg)
    fase = 2 * np.pi * np.cumsum(f) / SR
    if forma == "sierra":
        return 2 * ((fase / (2 * np.pi)) % 1.0) - 1
    if forma == "cuadrada":
        return np.sign(np.sin(fase))
    return np.sin(fase)


def tono(f, seg, forma="sin"):
    return barrido(f, f * 1.0001, seg, forma)


def mezclar(*partes):
    n = max(len(p) for p in partes)
    y = np.zeros(n)
    for p in partes:
        y[: len(p)] += p
    return y


def silencio(seg):
    return np.zeros(int(SR * seg))


def unir(*partes):
    return np.concatenate(partes)


def normalizar(x, pico=0.85):
    m = np.max(np.abs(x)) or 1.0
    return x / m * pico


def guardar(nombre, x, pico=0.85):
    x = normalizar(np.asarray(x, dtype=np.float64), pico)
    datos = (x * 32767).astype(np.int16)
    ruta = os.path.join(CARPETA, nombre + ".wav")
    with wave.open(ruta, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(datos.tobytes())


# ---------------------------------------------------------------- golpes

def golpe(tonal=1.0):
    s = 0.2
    cuerpo = barrido(170 * tonal, 55 * tonal, s) * env(int(SR * s), 0.002, 0.06)
    chasquido = paso_bajo(ruido(s), 2500) * env(int(SR * s), 0.001, 0.02) * 1.4
    return mezclar(cuerpo, chasquido)


def golpe_fuerte():
    s = 0.38
    cuerpo = barrido(140, 40, s) * env(int(SR * s), 0.002, 0.11)
    crujido = paso_bajo(ruido(s), 3500) * env(int(SR * s), 0.001, 0.05) * 1.6
    sub = tono(48, s) * env(int(SR * s), 0.004, 0.16) * 0.8
    return mezclar(cuerpo, crujido, sub)


def zas(alto=1.0, seg=0.22):
    n = int(SR * seg)
    x = ruido(seg)
    # silbido: ruido filtrado que sube y baja
    centro = np.sin(np.linspace(0, np.pi, n))
    y = paso_bajo(x, 900 * alto) * 0.6 + paso_alto(paso_bajo(x, 3500 * alto), 700 * alto) * centro
    return y * np.sin(np.linspace(0, np.pi, n)) ** 1.5


def recibir():
    s = 0.3
    golpe_ = golpe(0.8)
    quejido = barrido(220, 140, s, "sierra") * env(int(SR * s), 0.02, 0.1) * 0.25
    quejido = paso_bajo(quejido, 900)
    return mezclar(golpe_, unir(silencio(0.03), quejido))


def ko():
    s = 1.4
    golpe_ = golpe_fuerte()
    campana = mezclar(*[tono(f, s) * env(int(SR * s), 0.002, 0.35) * a for f, a in [(880, 0.5), (1320, 0.3), (2210, 0.2)]])
    pitido = tono(3100, s) * env(int(SR * s), 0.2, 0.5) * 0.08
    return mezclar(golpe_ * 1.2, unir(silencio(0.05), campana), pitido)


def caida():
    s = 0.5
    golpe_ = barrido(110, 45, s) * env(int(SR * s), 0.003, 0.09)
    traqueteo = paso_bajo(ruido(s), 1200) * env(int(SR * s), 0.01, 0.12) * 0.6
    return mezclar(golpe_, unir(silencio(0.06), traqueteo))


def bloqueo():
    s = 0.2
    sordo = barrido(120, 70, s) * env(int(SR * s), 0.002, 0.05)
    clic = paso_alto(ruido(s), 1500) * env(int(SR * s), 0.001, 0.01) * 0.6
    return mezclar(sordo, clic)


def empujon():
    return mezclar(zas(0.6, 0.25) * 0.7, unir(silencio(0.08), golpe(0.6) * 0.6))


def golpe_objeto():
    s = 0.18
    return mezclar(barrido(260, 120, s) * env(int(SR * s), 0.002, 0.04),
                   paso_bajo(ruido(s), 1800) * env(int(SR * s), 0.001, 0.03))


def romper():
    s = 0.45
    partes = [golpe_objeto()]
    for k in range(5):
        d = 0.03 + k * 0.05
        c = paso_alto(ruido(0.06), 600) * env(int(SR * 0.06), 0.001, 0.015) * (0.8 - k * 0.12)
        partes.append(unir(silencio(d), c))
    return mezclar(*partes)


def puerta():
    s = 0.5
    golpe_ = barrido(90, 50, s) * env(int(SR * s), 0.002, 0.12)
    madera = paso_bajo(ruido(s), 700) * env(int(SR * s), 0.002, 0.08)
    vibra = tono(160, s) * env(int(SR * s), 0.01, 0.15) * np.sin(2 * np.pi * 18 * t(s)) * 0.3
    return mezclar(golpe_, madera, vibra)


# ---------------------------------------------------------------- cristal y metal

def tintineo(f, seg=0.4, a=1.0):
    return mezclar(tono(f, seg) * env(int(SR * seg), 0.001, seg / 4) * a,
                   tono(f * 2.76, seg) * env(int(SR * seg), 0.001, seg / 7) * a * 0.5)


def cristal_roto():
    partes = [paso_alto(ruido(0.12), 2500) * env(int(SR * 0.12), 0.001, 0.03)]
    for k in range(9):
        f = rng.uniform(2500, 6000)
        partes.append(unir(silencio(rng.uniform(0.0, 0.35)), tintineo(f, 0.3, rng.uniform(0.2, 0.5))))
    return mezclar(*partes)


def cristal_grieta():
    return mezclar(paso_alto(ruido(0.08), 3000) * env(int(SR * 0.08), 0.001, 0.012), tintineo(4200, 0.2, 0.3))


def botella_saca():
    return mezclar(tintineo(2500, 0.35, 0.7), unir(silencio(0.06), tintineo(3300, 0.3, 0.4)))


def bandeja():
    s = 0.7
    return mezclar(*[tono(f, s) * env(int(SR * s), 0.001, d) * a for f, a, d in [(610, 0.6, 0.25), (1370, 0.4, 0.15), (2430, 0.3, 0.1), (3550, 0.15, 0.06)]],
                   paso_alto(ruido(0.05), 2000) * env(int(SR * 0.05), 0.001, 0.01))


# ---------------------------------------------------------------- jugador

def esquiva():
    return zas(1.3, 0.16)


def esquiva_perfecta():
    s = 0.45
    notas = [unir(silencio(i * 0.06), tono(f, 0.3, "sin") * env(int(SR * 0.3), 0.002, 0.08)) for i, f in enumerate([1046, 1318, 1568])]
    return mezclar(zas(1.4, 0.18), *[n * 0.5 for n in notas])


def lento_entrar():
    s = 0.6
    return mezclar(barrido(400, 60, s) * env(int(SR * s), 0.02, 0.25),
                   paso_bajo(ruido(s), 500) * env(int(SR * s), 0.05, 0.2) * 0.5)


def latidos():
    # Bucle de 1 s: lub-dub
    s = 1.0
    def latido():
        return barrido(70, 40, 0.15) * env(int(SR * 0.15), 0.004, 0.04)
    return mezclar(latido(), unir(silencio(0.22), latido() * 0.7), silencio(s))


def fallo():
    return zas(0.8, 0.14) * 0.6


def sin_energia():
    s = 0.35
    return paso_bajo(barrido(420, 120, s, "cuadrada"), 1500) * env(int(SR * s), 0.005, 0.12)


def no():
    s = 0.12
    b = paso_bajo(tono(130, s, "cuadrada"), 1200) * env(int(SR * s), 0.003, 0.08)
    return unir(b, silencio(0.05), b)


def paso():
    s = 0.09
    return paso_bajo(ruido(s), 900) * env(int(SR * s), 0.002, 0.02)


def tecnica():
    s = 0.7
    subida = barrido(200, 1600, 0.35, "sierra")
    subida = paso_bajo(subida, 2500) * np.linspace(0.2, 1, len(subida)) * 0.4
    return mezclar(subida, unir(silencio(0.33), golpe_fuerte()), unir(silencio(0.33), tintineo(1568, 0.4, 0.3)))


def agarre():
    s = 0.3
    return paso_bajo(ruido(s), 1600) * env(int(SR * s), 0.02, 0.1)


def forcejeo():
    s = 0.45
    return paso_bajo(ruido(s), 1300) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t(s))) * env(int(SR * s), 0.02, 0.2)


def soltarse():
    return mezclar(zas(1.0, 0.2), unir(silencio(0.1), tono(660, 0.1) * env(int(SR * 0.1), 0.002, 0.03) * 0.4))


def mordisco():
    partes = []
    for k in range(3):
        partes.append(unir(silencio(k * 0.05), paso_alto(paso_bajo(ruido(0.05), 3000), 400) * env(int(SR * 0.05), 0.001, 0.015)))
    return mezclar(*partes)


def tragar():
    s = 0.25
    return paso_bajo(barrido(90, 260, s), 600) * np.sin(np.linspace(0, np.pi, int(SR * s)))


def moneda():
    return mezclar(tintineo(1976, 0.25, 0.6), unir(silencio(0.07), tintineo(2637, 0.35, 0.6)))


def recoger():
    s = 0.15
    return barrido(600, 1400, s) * env(int(SR * s), 0.003, 0.06)


def aviso():
    s = 0.09
    return tono(1250, s) * env(int(SR * s), 0.002, 0.03)


def despertar():
    notas = [unir(silencio(i * 0.18), tono(f, 0.8) * env(int(SR * 0.8), 0.01, 0.3)) for i, f in enumerate([1318, 1174, 987, 880])]
    pajaro = unir(silencio(0.9), barrido(3000, 4200, 0.07) * env(int(SR * 0.07), 0.003, 0.03), silencio(0.05), barrido(3200, 4400, 0.07) * env(int(SR * 0.07), 0.003, 0.03))
    return mezclar(*[n * 0.4 for n in notas], pajaro * 0.3)


# ---------------------------------------------------------------- gente

def risa():
    partes = []
    for k in range(4):
        s = 0.13
        f0 = 190 - k * 8
        voz = barrido(f0 * 1.15, f0, s, "sierra")
        voz = paso_bajo(paso_alto(voz, 300), 1100 + 300 * (k % 2))
        partes.append(unir(silencio(k * 0.2), voz * np.sin(np.linspace(0, np.pi, len(voz))) ** 0.7))
    return mezclar(*partes)


def publico_ole():
    s = 1.6
    n = int(SR * s)
    x = np.zeros(n)
    for k in range(14):
        f = rng.uniform(250, 900)
        voz = paso_bajo(paso_alto(ruido(s), f * 0.6), f * 1.8)
        am = 0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(2, 5) * t(s) + rng.uniform(0, 6))
        x += voz * am
    forma = np.minimum(np.linspace(0, 6, n), 1) * np.exp(-np.linspace(0, 2.2, n))
    return x * forma


def presentacion_jefe():
    s = 1.8
    boom = mezclar(barrido(80, 30, s) * env(int(SR * s), 0.003, 0.5), paso_bajo(ruido(s), 300) * env(int(SR * s), 0.003, 0.3))
    acorde = mezclar(*[paso_bajo(tono(f, s, "sierra"), 1600) * env(int(SR * s), 0.03, 0.6) * 0.2 for f in [110, 130.8, 164.8, 220]])
    return mezclar(boom, acorde)


def victoria():
    notas = [(523, 0.0, 0.18), (659, 0.15, 0.18), (784, 0.3, 0.18), (1046, 0.45, 0.6)]
    partes = []
    for f, d, s in notas:
        v = mezclar(paso_bajo(tono(f, s, "cuadrada"), 3000) * 0.3, tono(f * 2, s) * 0.2) * env(int(SR * s), 0.005, s * 0.6)
        partes.append(unir(silencio(d), v))
    return mezclar(*partes)


# ---------------------------------------------------------------- música

BPM = 100
COMPASES = 8


def _beat():
    return 60.0 / BPM


def bombo():
    return barrido(120, 45, 0.25) * env(int(SR * 0.25), 0.002, 0.07)


def caja():
    return mezclar(paso_alto(ruido(0.2), 900) * env(int(SR * 0.2), 0.001, 0.05) * 0.7, tono(190, 0.2) * env(int(SR * 0.2), 0.001, 0.04) * 0.4)


def charles(abierto=False):
    s = 0.25 if abierto else 0.06
    return paso_alto(ruido(s), 6000) * env(int(SR * s), 0.001, 0.08 if abierto else 0.015) * 0.35


def pulso_cuerda(f, seg):
    """Karplus-Strong: cuerda pulsada (guitarra de calle)."""
    n = int(SR * seg)
    p = max(2, int(SR / f))
    buf = rng.uniform(-1, 1, p)
    y = np.zeros(n)
    for i in range(n):
        y[i] = buf[i % p]
        buf[i % p] = 0.5 * (buf[i % p] + buf[(i + 1) % p]) * 0.996
    return y


def colocar(pista, sonido, seg, vol=1.0):
    i = int(seg * SR)
    fin = min(len(pista), i + len(sonido))
    pista[i:fin] += sonido[: fin - i] * vol


# Mi frigio (aire flamenco/callejero): Mi Fa Sol La Si Do Re
ACORDES = [(82.4, [164.8, 207.7, 246.9]), (87.3, [174.6, 220.0, 261.6]), (98.0, [196.0, 246.9, 293.7]), (87.3, [174.6, 220.0, 261.6])]


def musica_base():
    b = _beat()
    largo = b * 4 * COMPASES
    pista = np.zeros(int(SR * largo))
    for c in range(COMPASES):
        raiz, triada = ACORDES[c % 4]
        t0 = c * 4 * b
        # bajo
        for k, (d, m) in enumerate([(0, 1.0), (1.5, 1.0), (2, 1.5), (3, 1.0)]):
            nota = paso_bajo(tono(raiz * m, b * 0.9, "sierra"), 500) * env(int(SR * b * 0.9), 0.005, 0.25)
            colocar(pista, nota, t0 + d * b, 0.55)
        # batería relajada
        for k in range(4):
            colocar(pista, bombo() if k in (0, 2) else caja(), t0 + k * b, 0.6 if k in (0, 2) else 0.35)
            colocar(pista, charles(), t0 + k * b + b * 0.5, 0.6)
        # rasgueo
        for d in (0.0, 1.5, 2.5):
            for j, f in enumerate(triada):
                colocar(pista, pulso_cuerda(f, b * 1.2), t0 + d * b + j * 0.012, 0.22)
    return pista


def musica_base_pelea():
    """Capa extra para las peleas: mismo tempo y largo, encaja encima."""
    b = _beat()
    largo = b * 4 * COMPASES
    pista = np.zeros(int(SR * largo))
    for c in range(COMPASES):
        raiz, triada = ACORDES[c % 4]
        t0 = c * 4 * b
        for k in range(8):
            colocar(pista, charles(k % 4 == 3), t0 + k * b * 0.5, 0.7)
            colocar(pista, bombo(), t0 + k * b * 0.5, 0.45 if k % 2 else 0.0)
        colocar(pista, caja(), t0 + 1 * b, 0.5)
        colocar(pista, caja(), t0 + 3 * b, 0.5)
        colocar(pista, caja(), t0 + 3.75 * b, 0.25)
        # golpes de metal en el acorde
        for d in (0.0, 0.75, 2.5):
            stab = mezclar(*[paso_bajo(tono(f * 2, b * 0.3, "sierra"), 2200) for f in triada]) * env(int(SR * b * 0.3), 0.004, 0.08)
            colocar(pista, stab, t0 + d * b, 0.3)
        # bajo a corcheas
        for k in range(8):
            nota = paso_bajo(tono(raiz, b * 0.45, "cuadrada"), 400) * env(int(SR * b * 0.45), 0.003, 0.1)
            colocar(pista, nota, t0 + k * b * 0.5, 0.35)
    return pista


# ---------------------------------------------------------------- playa

def viento():
    """Ráfaga: ruido filtrado que sube y baja."""
    s = 1.4
    x = paso_bajo(ruido(s), 900)
    tt = t(s)
    forma = np.sin(np.pi * tt / s) ** 2 * (0.7 + 0.3 * np.sin(2 * np.pi * 3.0 * tt))
    return x * forma


def agua():
    """Chapoteo: golpe de ruido grave y gotas."""
    partes = [paso_bajo(ruido(0.35), 1200) * env(int(SR * 0.35), 0.002, 0.09)]
    for k in range(6):
        f = rng.uniform(700, 1600)
        partes.append(unir(silencio(rng.uniform(0.05, 0.4)), barrido(f, f * 1.8, 0.06) * env(int(SR * 0.06), 0.001, 0.02) * 0.4))
    return mezclar(*partes)


def ola():
    """La Ola: barrido de aire y agua que rompe."""
    s = 0.9
    tt = t(s)
    x = paso_bajo(ruido(s), 1500) * (np.sin(np.pi * np.clip(tt / s * 1.3, 0, 1)) ** 1.5)
    return mezclar(x, unir(silencio(0.35), agua() * 0.8), zas(0.7, 0.3) * 0.6)


def loro():
    """Graznido: dos chillidos ásperos."""
    def chillido(f0, f1, seg):
        return paso_alto(barrido(f0, f1, seg, "sierra"), 600) * env(int(SR * seg), 0.004, seg / 2.5)
    return unir(chillido(1400, 2300, 0.14), silencio(0.05), chillido(1900, 1200, 0.2))


def garfio():
    """Metal: clinc del garfio y la cadena."""
    s = 0.5
    golpe_m = mezclar(*[tono(f, s) * env(int(SR * s), 0.001, d) * a for f, a, d in [(880, 0.6, 0.12), (2100, 0.4, 0.07), (3900, 0.25, 0.04)]])
    cadena = mezclar(*[unir(silencio(0.05 + k * 0.035), tintineo(rng.uniform(2500, 4200), 0.08, 0.25)) for k in range(6)])
    return mezclar(golpe_m, cadena)


# ---------------------------------------------------------------- lista

# ---------------------------------------------------------------- sensación

def golpe_cuerpo(tonal=1.0):
    """Golpe al cuerpo: más sordo y grave que el de la cara, sin chasquido."""
    s = 0.24
    cuerpo = barrido(110 * tonal, 42 * tonal, s) * env(int(SR * s), 0.003, 0.08)
    sordo = paso_bajo(ruido(s), 700) * env(int(SR * s), 0.002, 0.05) * 2.2
    return mezclar(cuerpo, sordo)


def quejido(f0=170, f1=105, seg=0.24, aspero=0.0, partes=1):
    """Quejido de matón («¡uf!», «¡agh!»): voz de sierra con formantes y aire."""
    trozos = []
    for k in range(partes):
        s = seg / partes * (1.2 if k == partes - 1 else 0.8)
        n = int(SR * s)
        voz = barrido(f0 * (1 - 0.08 * k), f1, s, "sierra")
        if aspero > 0:
            voz = voz * (1 + aspero * rng.uniform(-1, 1, n))
        voz = paso_alto(paso_bajo(voz, 1300), 220) + paso_bajo(paso_alto(voz, 1800), 2600) * 0.35
        aire = paso_bajo(paso_alto(ruido(s), 900), 3000) * 0.25
        forma = np.minimum(np.linspace(0, 8, n), 1) * np.exp(-np.linspace(0, 3.2, n))
        trozos.append((voz + aire) * forma)
        if k < partes - 1:
            trozos.append(silencio(0.03))
    return unir(*trozos)


def publico_uy():
    """«¡Uuuy!» del público: muchas voces en «u» que suben y bajan."""
    s = 1.1
    n = int(SR * s)
    x = np.zeros(n)
    for k in range(16):
        f = rng.uniform(140, 330)
        curva = f * (1 + 0.35 * np.sin(np.linspace(0, np.pi, n)) ** 1.5)
        fase = 2 * np.pi * np.cumsum(curva) / SR + rng.uniform(0, 6)
        voz = 2 * ((fase / (2 * np.pi)) % 1.0) - 1
        voz = paso_bajo(voz, 650)
        retraso = int(rng.uniform(0, 0.12) * SR)
        x[retraso:] += voz[: n - retraso] * rng.uniform(0.5, 1.0)
    x += paso_bajo(ruido(s), 900) * 0.6
    forma = np.minimum(np.linspace(0, 5, n), 1) * np.exp(-np.linspace(0, 2.6, n))
    return x * forma


# ---------------------------------------------------------------- superhéroes

def silbido_caida():
    """Silbido que baja durante 1,5 s (alguien cae del cielo) y un golpe de aire al final."""
    s = 1.5
    n = int(SR * s)
    pito = barrido(2400, 700, s) * 0.6 + barrido(2410, 705, s) * 0.3
    aire = paso_bajo(paso_alto(ruido(s), 500), 2500) * np.linspace(0.05, 0.6, n)
    forma = np.minimum(np.linspace(0, 6, n), 1) * (0.5 + 0.5 * np.linspace(0, 1, n))
    return (pito + aire) * forma


def martillo_vuelo():
    """El martillo vuela: zumbido que gira y chisporrotea."""
    s = 0.5
    n = int(SR * s)
    giro = barrido(180, 260, s, "sierra") * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * t(s)))
    chispas = paso_alto(ruido(s), 3000) * (rng.uniform(0, 1, n) > 0.985) * 3.0
    return paso_bajo(giro, 1400) * env(n, 0.02, 0.2) + chispas * env(n, 0.01, 0.25)


def piedras():
    """Puño al suelo: retumbo grave y piedras que ruedan y chocan."""
    partes = [paso_bajo(ruido(0.6), 300) * env(int(SR * 0.6), 0.002, 0.2) * 1.6,
              barrido(90, 35, 0.4) * env(int(SR * 0.4), 0.002, 0.15)]
    for k in range(14):
        f = rng.uniform(500, 1500)
        partes.append(unir(silencio(rng.uniform(0.05, 0.55)), paso_bajo(ruido(0.05), f * 2) * env(int(SR * 0.05), 0.001, 0.015) * 0.7))
    return mezclar(*partes)


def armadura_rota():
    """Pieza de armadura que salta: clonc metálico con eco."""
    s = 0.7
    n = int(SR * s)
    metal = mezclar(*[tono(f, s) * env(n, 0.001, 0.18 + k * 0.05) for k, f in enumerate([520, 787, 1210, 1690])])
    golpe = paso_bajo(ruido(0.08), 2500) * env(int(SR * 0.08), 0.001, 0.02)
    return mezclar(metal, golpe)


# ---------------------------------------------------------------- fantasma

def organo(f, seg):
    """Órgano de iglesia de feria: varios armónicos con un leve trémolo."""
    n = int(SR * seg)
    tt = t(seg)
    x = sum(a * np.sin(2 * np.pi * f * k * tt) for k, a in [(1, 1.0), (2, 0.5), (3, 0.3), (4, 0.18), (6, 0.1)])
    return x * (0.85 + 0.15 * np.sin(2 * np.pi * 5.5 * tt)) * np.minimum(np.linspace(0, 30, n), 1) * np.minimum(np.linspace(30, 0, n), 1)


def silbido_melodia(notas, b):
    """Silbido: seno puro con vibrato, nota a nota."""
    partes = []
    for f, d in notas:
        s = b * d
        n = int(SR * s)
        tt = t(s)
        fase = 2 * np.pi * np.cumsum(f * (1 + 0.012 * np.sin(2 * np.pi * 6 * tt))) / SR
        partes.append((np.sin(fase) + paso_alto(ruido(s), 3000) * 0.05) * env(n, 0.03, s * 0.6))
    return unir(*partes)


def musica_fantasma():
    """[DOC] La música base con órgano y silbidos (cómica, no da miedo)."""
    pista = musica_base() * 0.8
    b = _beat()
    for c in range(COMPASES):
        raiz, triada = ACORDES[c % 4]
        t0 = c * 4 * b
        colocar(pista, mezclar(*[organo(f, b * 3.8) for f in triada]), t0, 0.12)
        if c % 2 == 1:
            mel = [(triada[2] * 2, 1), (triada[1] * 2, 0.5), (triada[0] * 2, 0.5), (triada[1] * 2, 2)]
            colocar(pista, silbido_melodia(mel, b), t0, 0.2)
    return pista


def musica_fantasma_pelea():
    pista = musica_base_pelea()
    b = _beat()
    for c in range(COMPASES):
        raiz, triada = ACORDES[c % 4]
        for d in (0.0, 2.0):
            colocar(pista, mezclar(*[organo(f * 2, b * 0.9) for f in triada]), c * 4 * b + d * b, 0.12)
    return pista


def fantasma_solido():
    """Un fantasma se vuelve sólido: «plop» con un «boing» corto."""
    s = 0.3
    n = int(SR * s)
    plop = barrido(500, 140, 0.12) * env(int(SR * 0.12), 0.002, 0.04)
    boing = barrido(220, 330, s) * (1 + 0.3 * np.sin(2 * np.pi * 18 * t(s))) * env(n, 0.005, 0.12) * 0.5
    return mezclar(plop, boing)


def fantasma_atraviesa():
    """El puño atraviesa a un fantasma: soplido hueco que sube («fuuuh»)."""
    s = 0.45
    n = int(SR * s)
    aire = paso_bajo(paso_alto(ruido(s), 400), 1800) * np.sin(np.pi * np.linspace(0, 1, n)) ** 2
    hueco = barrido(300, 520, s) * np.sin(np.pi * np.linspace(0, 1, n)) * 0.25
    return mezclar(aire, hueco)


def ding():
    """Timbre de ascensor: «ding» limpio."""
    s = 1.0
    n = int(SR * s)
    return mezclar(*[tono(f, s) * env(n, 0.002, d) * a for f, a, d in [(1318.5, 1.0, 0.5), (2637, 0.3, 0.25), (3955, 0.12, 0.12)]])


def grito_vecina():
    """La Vecina del Quinto: «¡SILENCIOOO!» agudo y cómico (voz de sierra que tiembla)."""
    s = 0.9
    n = int(SR * s)
    f = 620 + 120 * np.sin(2 * np.pi * 7 * t(s))
    fase = 2 * np.pi * np.cumsum(f) / SR
    voz = 2 * ((fase / (2 * np.pi)) % 1.0) - 1
    voz = paso_alto(paso_bajo(voz, 2600), 400)
    return voz * np.minimum(np.linspace(0, 10, n), 1) * np.exp(-np.linspace(0, 1.8, n))


def cadenas():
    """Cadenas: muchos eslabones que chocan."""
    return mezclar(*[unir(silencio(k * 0.03 + rng.uniform(0, 0.02)), tintineo(rng.uniform(1800, 3800), 0.1, 0.35)) for k in range(10)])


def posesion():
    """Posesión: «uuuuh» cómico de fantasma de feria, que sube y baja."""
    s = 1.0
    n = int(SR * s)
    f = 280 + 90 * np.sin(np.pi * np.linspace(0, 2, n))
    fase = 2 * np.pi * np.cumsum(f) / SR
    voz = paso_bajo(np.sin(fase) + 0.3 * np.sin(2 * fase), 900)
    return voz * np.sin(np.pi * np.linspace(0, 1, n)) ** 1.2


def chirrido():
    """Puerta que chirría (la Casa Encantada avisa)."""
    s = 0.8
    n = int(SR * s)
    f = 900 + 400 * np.sin(np.pi * np.linspace(0, 1.4, n))
    fase = 2 * np.pi * np.cumsum(f) / SR
    roce = 2 * ((fase / (2 * np.pi)) % 1.0) - 1
    return paso_bajo(roce * (1 + 0.5 * rng.uniform(-1, 1, n)), 3000) * env(n, 0.05, 0.5) * 0.6


# ---------------------------------------------------------------- móvil y final

def vibrar():
    """Móvil vibrando encima de algo: dos zumbidos graves."""
    def zumbido(s):
        tt = t(s)
        base = np.sign(np.sin(2 * np.pi * 150 * tt)) * 0.5 + np.sin(2 * np.pi * 300 * tt) * 0.3
        trino = 0.6 + 0.4 * np.sin(2 * np.pi * 24 * tt)
        return paso_bajo(base * trino, 900) * env(int(SR * s), 0.01, 1.0)
    return unir(zumbido(0.28), silencio(0.12), zumbido(0.28))


def notificacion():
    """Aviso de mensaje: dos notas que suben, cortas y limpias."""
    a = tono(1046.5, 0.14) * env(int(SR * 0.14), 0.003, 0.07)
    b = tono(1568, 0.3) * env(int(SR * 0.3), 0.003, 0.12)
    return unir(a, silencio(0.02), b) * 0.8


def tono_llamada():
    """El móvil del campeón: un tono de llamada chulesco que se repite."""
    notas = [784, 988, 1175, 988, 1568, 1175]
    trozo = unir(*[tono(f, 0.12) * env(int(SR * 0.12), 0.004, 0.08) for f in notas], silencio(0.35))
    return unir(trozo, trozo, trozo) * 0.7


def jeringa():
    """La jeringa: clic, siseo y un latido grave que crece."""
    clic = paso_alto(ruido(0.03), 2500) * env(int(SR * 0.03), 0.001, 0.008)
    siseo = paso_alto(ruido(0.6), 3000) * env(int(SR * 0.6), 0.05, 0.4) * 0.4
    latido = mezclar(*[unir(silencio(0.7 + i * 0.32), tono(55 + i * 6, 0.18) * env(int(SR * 0.18), 0.005, 0.08)) for i in range(5)])
    return unir(clic, mezclar(siseo, latido))


def crecer():
    """Se hace gigante: barrido grave que sube, con crujidos de tela y hueso."""
    s = 2.2
    cuerpo = barrido(40, 140, s, "sierra") * env(int(SR * s), 0.4, 3.0) * 0.5
    crujidos = paso_bajo(ruido(s), 1800) * (np.abs(np.sin(np.linspace(0, 30, int(SR * s)))) ** 8) * 0.6
    return mezclar(paso_bajo(cuerpo, 600), crujidos)


def pisoton():
    """Pisotón de gigante: golpe muy grave y temblor."""
    s = 1.2
    golpe_ = barrido(80, 25, s) * env(int(SR * s), 0.002, 0.35)
    temblor = paso_bajo(ruido(s), 200) * env(int(SR * s), 0.01, 0.5) * 1.2
    return mezclar(golpe_, temblor)


def luces():
    """Los guantes 2.0 cambian de luz: «bip» electrónico."""
    return unir(barrido(600, 1800, 0.08) * env(int(SR * 0.08), 0.002, 0.05), silencio(0.02), tono(2400, 0.05) * env(int(SR * 0.05), 0.002, 0.02)) * 0.6


SONIDOS = {
    "vibrar": vibrar, "notificacion": notificacion, "tono_llamada": tono_llamada, "jeringa": jeringa,
    "crecer": crecer, "pisoton": pisoton, "luces": luces,
    "musica_fantasma": musica_fantasma, "musica_fantasma_pelea": musica_fantasma_pelea,
    "fantasma_solido": fantasma_solido, "fantasma_atraviesa": fantasma_atraviesa, "ding": ding,
    "grito_vecina": grito_vecina, "cadenas": cadenas, "posesion": posesion, "chirrido": chirrido,
    "silbido_caida": silbido_caida, "martillo_vuelo": martillo_vuelo, "piedras": piedras,
    "armadura_rota": armadura_rota,
    "golpe_cuerpo_1": lambda: golpe_cuerpo(1.0), "golpe_cuerpo_2": lambda: golpe_cuerpo(0.88),
    "quejido_1": lambda: quejido(175, 110, 0.2), "quejido_2": lambda: quejido(200, 125, 0.3, 0.35),
    "quejido_3": lambda: quejido(150, 95, 0.22), "quejido_4": lambda: quejido(185, 120, 0.34, 0.15, 2),
    "publico_uy": publico_uy,
    "golpe_1": lambda: golpe(1.0), "golpe_2": lambda: golpe(1.12), "golpe_3": lambda: golpe(0.9),
    "golpe_fuerte": golpe_fuerte, "zas": zas, "recibir": recibir, "ko": ko, "caida": caida,
    "bloqueo": bloqueo, "empujon": empujon, "golpe_objeto": golpe_objeto, "romper": romper,
    "puerta": puerta, "cristal_roto": cristal_roto, "cristal_grieta": cristal_grieta,
    "botella_saca": botella_saca, "bandeja": bandeja, "esquiva": esquiva,
    "esquiva_perfecta": esquiva_perfecta, "lento_entrar": lento_entrar, "latidos": latidos,
    "fallo": fallo, "sin_energia": sin_energia, "no": no, "paso": paso, "tecnica": tecnica,
    "agarre": agarre, "forcejeo": forcejeo, "soltarse": soltarse, "mordisco": mordisco,
    "tragar": tragar, "moneda": moneda, "recoger": recoger, "aviso": aviso, "despertar": despertar,
    "risa": risa, "publico_ole": publico_ole, "presentacion_jefe": presentacion_jefe,
    "victoria": victoria, "musica_base": musica_base, "musica_base_pelea": musica_base_pelea,
    "viento": viento, "agua": agua, "ola": ola, "loro": loro, "garfio": garfio,
}


def main():
    os.makedirs(CARPETA, exist_ok=True)
    todo = "--todo" in sys.argv
    for nombre, f in SONIDOS.items():
        ruta = os.path.join(CARPETA, nombre + ".wav")
        if os.path.exists(ruta) and not todo:
            continue
        pico = 0.7 if nombre.startswith("musica") else 0.85
        guardar(nombre, f(), pico)
        print("generado", nombre)


if __name__ == "__main__":
    main()
