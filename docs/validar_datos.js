const h = $input.first().json.hourly;
const campos = {
  precipitation:        ['precipitacion', 0, 300],
  temperature_2m:       ['temperatura', -30, 55],
  relative_humidity_2m: ['humedad', 0, 100],
  wind_gusts_10m:       ['rafaga', 0, 300],
};

// 1. Estructura: están todas las variables y tienen el mismo largo
if (!Array.isArray(h?.time) || h.time.length === 0) {
  throw new Error('Open-Meteo no devolvió horas');
}
for (const c of Object.keys(campos)) {
  if (!Array.isArray(h[c]) || h[c].length !== h.time.length) {
    throw new Error(`Falta o está incompleta la variable ${c}`);
  }
}

// 2. Valores: numéricos y dentro de un rango posible
const errores = [];
const ahora = new Date().toISOString();
const filas = h.time.map((t, i) => {
  const hora = new Date(t * 1000).toISOString();
  const fila = { ciudad: 'Córdoba', hora, actualizado_en: ahora };
  for (const [c, [nombre, min, max]] of Object.entries(campos)) {
    const v = h[c][i];
    if (typeof v !== 'number' || v < min || v > max) {
      errores.push(`${nombre}=${v} (${hora})`);
    }
    fila[nombre] = v;
  }
  return fila;
});

// 3. Si algo está mal no se guarda nada y salta el aviso de falla
if (errores.length > 0) {
  throw new Error(`${errores.length} valores inválidos: ${errores.slice(0, 3).join('; ')}`);
}
return filas.map((json) => ({ json }));
