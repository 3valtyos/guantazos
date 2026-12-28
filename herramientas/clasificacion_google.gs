// Clasificación mundial de Guantazos en una hoja de cálculo de Google.
// Va en la hoja: Extensiones > Apps Script > pegar este archivo entero.
// Publicar: Implementar > Nueva implementación > Aplicación web,
//   «Ejecutar como: yo» y «Quién tiene acceso: cualquier usuario».
// La dirección que termina en /exec va en datos/clasificacion.cfg (url).
//
// La hoja sigue siendo privada: el juego solo habla con este programa, que
//   * devuelve los mejores tiempos (?dificultad=&version=&tiempo=&n=);
//   * añade una marca (?accion=anadir&apodo=&tiempo=&dificultad=&version=)
//     si es válida: nada de tiempos imposibles, apodos raros ni dificultades
//     que no existen, y como mucho 30 marcas por minuto en total.
// Nadie puede cambiar ni borrar marcas salvo el dueño, desde la hoja.
// Ajusta los números si cambias el juego.
//
// @OnlyCurrentDoc: el programa solo puede tocar ESTA hoja, ninguna otra tuya.
/** @OnlyCurrentDoc */

const HOJA = 'marcas';
const MARCAS_POR_MINUTO = 30;
const FILAS_MAXIMAS = 50;
const TIEMPO_MINIMO = 1200;      // segundos jugados
const TIEMPO_MAXIMO = 1000000;
const DIFICULTADES = ['facil', 'normal', 'dificil', 'leyenda'];
const APODO = /^[A-Za-z0-9 _ÁÉÍÓÚÜÑáéíóúüñ-]{1,12}$/;

function hoja_() {
  const libro = SpreadsheetApp.getActiveSpreadsheet();
  let h = libro.getSheetByName(HOJA);
  if (!h) {
    h = libro.insertSheet(HOJA);
    h.getRange('B:B').setNumberFormat('@');
    h.getRange('D:E').setNumberFormat('@');
    h.appendRow(['creada', 'apodo', 'tiempo', 'dificultad', 'version']);
    h.setFrozenRows(1);
  }
  return h;
}

function salida_(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
}

function doGet(e) {
  const p = (e && e.parameter) || {};
  try {
    return salida_(p.accion === 'anadir' ? anadir_(p) : leer_(p));
  } catch (err) {
    return salida_({ ok: false, error: String(err) });
  }
}

function leer_(p) {
  const dif = String(p.dificultad || '');
  const ver = String(p.version || '');
  const n = Math.min(FILAS_MAXIMAS, Math.max(1, parseInt(p.n, 10) || 10));
  const t = parseInt(p.tiempo, 10);
  const filas = hoja_().getDataRange().getValues().slice(1)
    .filter(function (r) { return String(r[3]) === dif && String(r[4]) === ver; })
    .sort(function (a, b) { return Number(a[2]) - Number(b[2]); });
  let puesto = -1;
  if (!isNaN(t) && t >= 0) {
    puesto = filas.filter(function (r) { return Number(r[2]) < t; }).length + 1;
  }
  return {
    ok: true,
    puesto: puesto,
    filas: filas.slice(0, n).map(function (r) { return { apodo: String(r[1]), tiempo: Number(r[2]) }; })
  };
}

function anadir_(p) {
  const apodo = String(p.apodo || '').trim();
  const t = parseInt(p.tiempo, 10);
  const dif = String(p.dificultad || '');
  const ver = String(p.version || '');
  if (!APODO.test(apodo) || isNaN(t) || t < TIEMPO_MINIMO || t > TIEMPO_MAXIMO ||
      DIFICULTADES.indexOf(dif) < 0 || ver.length < 1 || ver.length > 16) {
    return { ok: false, rechazada: true };
  }
  const cerrojo = LockService.getScriptLock();
  cerrojo.waitLock(10000);
  try {
    const cache = CacheService.getScriptCache();
    const clave = 'minuto' + Math.floor(Date.now() / 60000);
    const usadas = parseInt(cache.get(clave) || '0', 10);
    if (usadas >= MARCAS_POR_MINUTO) {
      return { ok: false, freno: true };
    }
    cache.put(clave, String(usadas + 1), 120);
    hoja_().appendRow([new Date(), apodo, t, dif, ver]);
    return { ok: true };
  } finally {
    cerrojo.releaseLock();
  }
}
