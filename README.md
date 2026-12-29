# 🌧 Alerta de lluvia para Córdoba

![n8n](https://img.shields.io/badge/n8n-EA4B71?logo=n8n&logoColor=white)
![PostgreSQL 17](https://img.shields.io/badge/PostgreSQL_17-4169E1?logo=postgresql&logoColor=white)
![Docker Compose](https://img.shields.io/badge/Docker_Compose-2496ED?logo=docker&logoColor=white)
![Google Sheets](https://img.shields.io/badge/Google_Sheets-34A853?logo=googlesheets&logoColor=white)
![Telegram](https://img.shields.io/badge/Telegram_Bot-26A5E4?logo=telegram&logoColor=white)

Proyecto de práctica de automatización. Cada hora consulta el pronóstico de [Open-Meteo](https://open-meteo.com/), valida los datos, los guarda en PostgreSQL, los copia a Google Sheets y avisa por Telegram si se espera lluvia fuerte en las próximas 6 horas. Si el flujo falla, también avisa.

**Ver el proyecto:** [bot de Telegram](https://t.me/lluviacordobabot) · [planilla de datos (solo lectura)](https://docs.google.com/spreadsheets/d/1cfkZeWngsTATDmjQTp-etAVW5y70Uh8PJVWH6tC6FJ0/edit?usp=sharing)

> [!IMPORTANT]
> No es un sistema oficial de alertas. Para decisiones de seguridad, consultar el [Servicio Meteorológico Nacional](https://www.smn.gob.ar/alertas).

![Flujo principal en n8n](docs/img/flujo.png)

## Contenido

- [El problema](#el-problema)
- [Cómo funciona](#cómo-funciona)
- [Paso a paso](#paso-a-paso)
- [Pruebas](#pruebas)
- [Caso real: la tormenta del 29/12/2026](#caso-real-la-tormenta-del-29122026)
- [Cómo levantarlo](#cómo-levantarlo)
- [Seguridad](#seguridad)
- [Limitaciones y próximos pasos](#limitaciones-y-próximos-pasos)

## El problema

Para enterarse a tiempo de una lluvia fuerte hay que acordarse de mirar el pronóstico. Este proyecto invierte esa lógica: el pronóstico se revisa solo cada hora y el aviso llega únicamente cuando supera un umbral. De paso, queda un historial de datos para revisar qué tan bien funcionó.

## Cómo funciona

```mermaid
flowchart LR
  A[Cada hora] --> B[Consultar Open-Meteo] --> C[Validar datos] --> D[(PostgreSQL)]
  D --> E[Evaluar lluvia] --> F{¿Hay que avisar?}
  F -- sí --> G[Telegram] --> H[(Registrar alerta)] --> I[Sheets: Alertas]
  F -- no --> K[Fin]
  C --> J[Sheets: Lluvias]
```

Un segundo flujo avisa por Telegram cuando el principal falla.

## Paso a paso

### 1. Preparar el entorno

[Docker Compose](docker-compose.yml) levanta n8n y PostgreSQL 17. n8n espera a que la base esté lista antes de arrancar, y los datos de ambos se conservan en volúmenes.

### 2. Diseñar la base de datos

El [esquema](sql/001_esquema.sql) tiene dos tablas: `lecturas`, con los datos por hora, y `alertas`, con los avisos enviados. La clave primaria `(ciudad, hora)` impide los duplicados.

### 3. Consultar Open-Meteo

Cada hora, en el minuto 5, el flujo pide precipitación, temperatura, humedad y ráfagas de viento: las últimas 24 horas y las próximas 8. Si la PC estuvo apagada menos de un día, la siguiente corrida completa el hueco. Si la API no responde, hace hasta 3 intentos.

### 4. Validar los datos

Un [nodo de JavaScript](docs/validar_datos.js) comprueba que estén todas las variables y que cada valor sea posible. Un solo valor inválido frena toda la carga: es preferible un aviso de falla antes que datos dudosos en silencio.

### 5. Guardar en PostgreSQL y copiar a Google Sheets

Las 32 lecturas se guardan con *upsert*, así que repetir una corrida las actualiza en lugar de duplicarlas. PostgreSQL es la fuente principal; la planilla es una copia para ver y compartir.

<img src="docs/img/planilla.png" alt="Lecturas por hora en Google Sheets" width="650">

### 6. Decidir si hay que avisar

Una [consulta SQL](docs/evaluar_lluvia.sql) suma la lluvia prevista para las próximas 6 horas. Avisa si llega a 15 mm y no se envió otra alerta en las últimas 6 horas, para no saturar de notificaciones.

### 7. Avisar por Telegram

La alerta se registra después de enviarla: si Telegram falla, se vuelve a intentar en la próxima corrida. El bot escribe al chat configurado en el flujo, que antes debe iniciarlo con `/start`.

![Aviso de prueba en Telegram, con el umbral en 0](docs/img/telegram_alerta.png)

*Mensaje de prueba, con el umbral en 0 mm para forzar el envío.*

### 8. Enterarse de las fallas

El flujo de fallas envía por Telegram el nombre del flujo, el nodo y el error. Sin él, una falla se vería igual que un día sin lluvia: silencio.

![Flujo de aviso de fallas](docs/img/aviso_fallas.png)

## Pruebas

| Prueba | Resultado |
|---|---|
| Alerta con el umbral en 0 | Llegó el aviso por Telegram |
| API con una latitud inválida (999) | Llegó el aviso de falla |

## Caso real: la tormenta del 29/12/2026

Esa noche hubo tormenta en Córdoba y el sistema no avisó. Al revisar los datos, el pipeline había funcionado bien: a las 20:22 sumaba 0,5 mm previstos para las siguientes 6 horas, contra un umbral de 15 mm. Lo que falló fue el pronóstico para ese punto, que daba 0 mm entre las 19 y las 21.

**Conclusión:** bajar el umbral no lo resolvía. Hacen falta otras señales, más puntos de la ciudad y lluvia medida.

## Cómo levantarlo

Requisitos: Docker, un bot de Telegram creado con [@BotFather](https://t.me/BotFather) y, para la copia en planilla, una cuenta de Google.

1. Crear el volumen de n8n:

   ```bash
   docker volume create n8n_data
   ```

2. Copiar `.env.example` como `.env` y cambiar la contraseña.
3. Levantar los servicios:

   ```bash
   docker compose up -d
   ```

4. En <http://localhost:5678>, importar los dos archivos de [`workflows/`](workflows/).
5. Cargar en n8n las credenciales de PostgreSQL (host `postgres`, puerto `5432`) y de Telegram.
6. Reemplazar `REEMPLAZAR_CHAT_ID` en los nodos de Telegram.
7. En la configuración del flujo principal, elegir `Aviso de fallas` como *Error Workflow*.
8. Publicar los dos flujos.

<details>
<summary><b>Opcional: agregar la copia a Google Sheets</b></summary>

Los flujos exportados no incluyen los nodos de Google Sheets, así que se agregan a mano:

1. Crear una planilla con dos hojas y estos encabezados:
   - `Lluvias`: `ciudad`, `hora`, `precipitacion`, `temperatura`, `humedad`, `rafaga`, `actualizado_en`
   - `Alertas`: `id`, `ciudad`, `total_mm`, `umbral_mm`, `enviada_en`
2. Cargar la credencial de Google Sheets (OAuth2) en n8n.
3. Después de `Validar datos`, agregar un nodo *Append or Update Row* hacia `Lluvias`.
4. Después de `Registrar alerta`, agregar un nodo *Append Row* hacia `Alertas`. Para tener todas las columnas, cambiar `RETURNING id` por `RETURNING *` en la consulta de ese nodo.

</details>

## Seguridad

- **Secretos fuera del repositorio:** la contraseña de la base está en `.env`, ignorado por Git. El token del bot y el acceso a Google se guardan cifrados en n8n.
- **Sin exposición a la red:** n8n y PostgreSQL solo aceptan conexiones desde la propia PC (`127.0.0.1`).
- **Flujos sin datos personales:** los archivos exportados llevan marcadores en lugar del chat real.
- **Planilla de solo lectura:** quien tenga el enlace puede verla, pero no editarla.

## Limitaciones y próximos pasos

- Los valores provienen de modelos meteorológicos, no de pluviómetros.
- Se consulta un solo punto para toda la ciudad.
- El umbral de 15 mm en 6 h es un punto de partida, sin calibrar.
- Corre en una PC personal: si está apagada, no hay avisos.

Lo que sigue:

- [ ] Sumar probabilidad de lluvia y código de tiempo.
- [ ] Consultar varios puntos de la ciudad.
- [ ] Comparar el pronóstico con lluvia medida por estaciones.

## Autor

**[oscaralfrm](https://github.com/oscaralfrm)**

Datos meteorológicos de [Open-Meteo.com](https://open-meteo.com/), licencia [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.es).
