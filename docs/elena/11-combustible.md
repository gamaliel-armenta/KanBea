---
title: "ELENA · Cálculo de combustible y eventos"
type: other
status: active
---

# Cálculo de combustible y eventos

## Ventanas de cálculo

- Las ventanas son de 5 min, ancladas a `2000-01-01 00:00 UTC`; se procesan con un desfase (lag) de 2 min, solape de 60 min y por bloques de 24 h.
- Sólo se usan muestras de IMEI de autobuses con `fuel_config.activo`.
- `fuel < 0` es inválido; `-4` significa sensor desconectado.

## Calidad del dato

- La distancia se valida con ignición, velocidad (umbral 10 km/h) y los odómetros (`odometro_viaje`, `odometro_total`).
- La calidad de una ventana es:
  - `descartada` por `sensor_desconectado` o `sin_lectura_sensor`;
  - `dudosa` por muestras insuficientes (menos de 10, o menos de 5), sin dato de inclinación, o ángulo fuera de rango;
  - `confiable` en el resto.
- Clasificación de muestras por prioridad: **súper** (quieto + ignición apagada + litros ≥ 60 s; hueco > 150 s; variación > 1.0 L); **confiable** (quieto + encendido); **común** (resto).
- Lectura preferente: el último súper; si no, la mediana de al menos 3 confiables; si no, la mediana de las comunes.
- Calibración: interpolación lineal entre puntos, con estados de borde `zona_baja`, `arriba_de_calibracion` y `sin_lectura`; requiere al menos 2 puntos.

## Reglas de la serie de litros

1. Si hay una lectura súper, se usa.
2. Si el sensor está desconectado, se estima.
3. Si está estacionado, arrastra o toma lectura.
4. Si está en marcha, se estima.
5. En el resto se usa la lectura.

- `salto_carga` exige que suba también `sensor_min`; si no, queda sin confirmar.
- El rendimiento reciente sólo se usa si no hay motivo de descarte, el error es ≤ 25 % y está dentro de ±30 % del valor por defecto; si no, se usa el default.
- Estimado = `litros_grafica_previo − km / rendimiento`.
- Constantes relevantes: `ODOMETRO_PARADO_M = 300`, `VELOCIDAD_QUIETO = 10`, `VENTANAS_TRANSICION = 2`, `VENTANAS_ARRANQUE = 3`, `SALTO_ESTACIONADO_L = 1.0`, `SALTO_CARGA_L = 5.0` (antes 8.0), `ERROR_MAX_RENDIMIENTO_PCT = 25`, margen ±30 %.

## Eventos de carga y extracción

- Se detectan por rachas de cambios en `litros_grafica` con umbral 5.0 L.
- En marcha sólo cuentan las subidas.
- Se descartan las rachas que empiezan en el primer par o en reconexión (+2 ventanas).
- El upsert es idempotente por `(autobús, fecha, evento)`.
- Hay dos fuentes de eventos: el job Python que escribe `fuel_events` (usado por notificaciones) y la API C# `/api/unidades/{id}/eventos`, que calcula al vuelo desde `gps_records` (no se guarda).

## Eventos de flota que alimenta el mismo motor

- **Contexto**: 12 h. Aplica a unidades con `fuel_config` activo y sensor, o sólo cámara.
- **Duplicados**: se queda la última versión.
- **Maniobras** (aceleración/frenado/giro AVL253): upsert; trigger en `sql/20`.
- **Ignición**: se tolera rebote de 40 s.
- **Ralentí**: umbral de velocidad 3.0/2.0 km/h y duración según `tipos_vehiculo` (30/20/10 min para pesada/personal/sedan, vigentes desde la migración `62`); hueco 30 min.
- **En movimiento / estacionado**: umbral 4.5 km/h; quieto 10 km/h; dos muestras seguidas; estacionado a los `max(1, ralenti_min/2)` min.
- **Puerta abierta** (EYE): `gps_records.puerta_cerrada`; evento de cerrada→abierta con duración.
- **Desconexión / reconexión**: a partir de `minutos_desconexion_sensor`.
- **Batería**: ver "ELENA · Batería y sistema de carga".

## Referencias

- `elena-pipeline/docs/calculo-combustible.md`, `docs/combustible-nivel.md`, `docs/api-encendido-estimado.md`, `docs/api-flota-angle.md`, `docs/api-odometros.md`.
- Chats de `elena-pipeline` (nov 2026) sobre el motor.
