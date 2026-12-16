---
title: "ELENA ADR-006 · Viajes v2: corredor de 80 m, modelos estadísticos y anomalías"
type: adr
status: active
---

# ADR-006: Viajes v2: corredor de 80 m, modelos estadísticos y anomalías

## Contexto

La detección de viajes necesitaba contestar tres preguntas: ¿la unidad cubrió su ruta?, ¿lo hizo en su sentido?, ¿el comportamiento del viaje es normal? El primer motor usaba umbrales fijos (corredor, tiempos sin punto de control, avance mínimo) y producía cortes prematuros en rutas con terminales largos y viajes partidos cuando el GPS tenía huecos. Además, rutas largas (por ejemplo 325 y 327, con unos 24 km sin puntos intermedios) se cerraban antes de tiempo con la regla de "30 minutos sin punto de control".

## Decisión

- Un viaje inicia cuando la unidad toca cualquier tramo de su ruta dentro del horario de operación (05:00 a 23:00, hora de Hermosillo). Si estaba parada, se recorre hasta que se mueva 100 m. Los viajes de menos de 0.3 km se descartan.
- El recorrido válido vive dentro de un **corredor de 80 m** alrededor del trazo. Salir del corredor más de 10 min termina el viaje; la distancia desviada no cuenta como cumplimiento.
- El viaje termina al llegar a la terminal (con al menos 50 % del recorrido cubierto antes), por 30 min sin punto de control, por las 23:00, o por más de 20 min sin GPS. En rutas largas sin puntos intermedios el límite se amplía según la distancia (72–73 min en 325/327).
- El cumplimiento se evalúa por tramo: un tramo se cubre con cobertura ≥ 80 %, y un viaje cumple si se cubren 6 de 6 tramos (la ruta divide su trazo en 6 tramos).
- El sentido (ida/vuelta) se determina con el avance: sobre la misma calle solo cuenta el avance en el sentido de la ruta. Si una unidad toca varias rutas, gana la que cubrió más; si el empate es menor a 5 puntos, se usa la ruta del día.
- El horario y los parámetros viven en `viajes_parametros`, no en el código.
- **Modelos estadísticos** para tolerar el ruido del GPS: filtro de Kalman (velocidad constante), HMM + Viterbi (map matching), mezcla gaussiana EM para el reparto de tramos, y umbrales aprendidos (corredor media + 3σ, ruido σ, tiempo sin control p95×1.25, como máximo 120 min). Se recalculan 1 ruta por ciclo cada 24 h, con al menos 3 días de datos de 3 unidades y 200 lecturas.
- **Anomalías**: una observación se marca cuando su z robusto (mediana/MAD) contra los últimos 30 días de la misma franja es ≥ 3.5.
- Las banderas de modelos (`kalman`, `viterbi`, `umbrales_aprendidos`, `anomalia_z`) se guardan en `viajes_parametros` para poder apagar un modelo sin desplegar.
- La kilometraje se resume por unidad y día (`km_unidad_dia`) separando servicio, fuera de servicio (05–23 fuera de viaje) y fuera de horario.
- Los pasajeros por viaje salen de `ceiba_pasajeros`: se suman las aperturas con hora dentro del intervalo del viaje. No se guarda la pertenencia de cada pasajero al viaje.

## Alternativas consideradas

- Reglas fijas sin modelos: más simple, pero incapaz de separar ruido del GPS de un desvío real.
- Corredor pequeño (40–150 m): probado en los datos; el valor de partida es 80 m y los umbrales aprendidos lo ajustan por ruta.

## Consecuencias

- Cada viaje conserva su id al recalcularse; el recálculo corre cada 5 min y recalcula los últimos 7 días cuando cambia el trazo o los parámetros.
- Un viaje en desvío cuenta la distancia como parte del servicio, pero no como cumplimiento de la ruta.
- Si el GPS trae huecos, el cálculo usa el tiempo del hueco para no cerrar el viaje antes de tiempo.
- La rotación de rutas se calcula con los últimos 60 días; una ruta es "predecible" con media + CV ≤ 0.35, si no queda como informativa.

## Referencias

- `elena-pipeline/docs/viajes-como-funciona.md`.
- `src/elena/viajes.py` y `src/elena/viajes_modelos.py`.
- Chats de `elena-pipeline` (dic 2026) sobre viajes.
