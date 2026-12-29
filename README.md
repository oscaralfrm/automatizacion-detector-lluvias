# Alerta de lluvia para Córdoba

Pipeline que cada hora consulta el pronóstico de Open-Meteo, valida los datos, los guarda en PostgreSQL y avisa por Telegram si se espera lluvia fuerte en las próximas 6 horas. Si el flujo falla, también avisa.

> No es un sistema oficial de alertas. Para decisiones de seguridad, consultar el Servicio Meteorológico Nacional.

## El problema

<!-- Contalo con tus palabras: qué te pasa cuando llueve fuerte y qué querías saber con anticipación. -->

## Cómo funciona

```mermaid
flowchart LR
  A[Cada hora] --> B[Open-Meteo] --> C[Validar] --> D[(PostgreSQL)] --> E{Lluvia ≥ umbral?}
  E -- sí --> F[Telegram] --> G[(Registrar alerta)]
  B & C & D & F -. si falla .-> H[Aviso de falla]
```

**Stack:** n8n, PostgreSQL 17, Docker Compose, JavaScript, SQL, Telegram Bot API.

## Decisiones

| Decisión | Por qué |
|---|---|
| Pedir siempre las últimas 24 h | Si la PC estuvo apagada, la siguiente corrida completa el hueco |
| Clave primaria (ciudad, hora) + upsert | Repetir una corrida no genera duplicados |
| Un valor inválido frena toda la carga | Prefiero un aviso de falla antes que datos dudosos en silencio |
| Registrar la alerta después de enviarla | Si Telegram falla, se reintenta en la próxima hora |
| Como máximo un aviso cada 6 h | Evita el exceso de notificaciones |

## Cómo levantarlo

1. `docker volume create n8n_data`
2. Copiar `.env.example` como `.env` y cambiar la clave.
3. `docker compose up -d`
4. En http://localhost:5678, importar los dos archivos de `workflows/`, cargar las credenciales de PostgreSQL y Telegram, y completar el chat ID.

## Limitaciones

- Los valores provienen de modelos meteorológicos, no de pluviómetros.
- El umbral de 15 mm en 6 h es un punto de partida propio, sin calibrar con eventos reales.
- Corre en una PC personal: si está apagada, no hay avisos.

## Resultados

<!-- Capturas del flujo, del mensaje de Telegram y cuántos días lleva corriendo. -->

## Datos

Datos meteorológicos de [Open-Meteo.com](https://open-meteo.com/), licencia CC BY 4.0.
# automatizacion-detector-lluvias
