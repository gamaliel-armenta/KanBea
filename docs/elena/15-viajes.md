---
title: "ELENA · Viajes, cumplimiento y modelos de recorrido"
type: other
status: active
---

# Viajes, cumplimiento y modelos de recorrido

## Qué es un viaje

- Una unidad con ruta asignada recorre su ruta dentro del horario. El motor detecta inicio, recorrido, cumplimiento y fin a partir del GPS.
- Tramo: cada ruta se parte en 6 tramos. Un tramo se cubre con cobertura ≥ 80 % del trazo; un viaje cumple si se cubren 6 de 6.
- Terminal: el punto de orden 1 de la ruta. Llegar a la terminal con ≥ 50 % del recorrido previo cierra el viaje.
- Fin de viaje también por: 10 min fuera del corredor de 80 m, 30 min sin punto de control (ampliable según la distancia), 23:00 o más de 20 min sin GPS.
- Si una unidad toca varias rutas, gana la que más cubrió; si el empate es de menos de 5 puntos, se usa la ruta del día.
- El sentido (ida/vuelta) se decide por avance: sobre la misma calle sólo cuenta el avance en el sentido de la ruta.

## Modelos

- Filtro de Kalman (velocidad constante) sobre la posición.
- HMM + Viterbi para asignar cada punto al tramo.
- Mezcla gaussiana EM para el reparto de tramos.
- Umbrales aprendidos: corredor media + 3σ (40–150 m), ruido σ (8–50 m), tiempo sin control p95×1.25 (máximo 120 min). Se recalcula 1 ruta por ciclo cada 24 h con al menos 3 días de 3 unidades y 200 lecturas.
- Anomalías: z robusto (mediana/MAD) ≥ 3.5 contra los últimos 30 días en la misma franja.
- Banderas en `viajes_parametros`: `kalman`, `viterbi`, `umbrales_aprendidos`, `anomalia_z`.

## Kilometraje y pasajeros

- `km_unidad_dia` separa servicio, fuera de servicio (05–23 fuera de viaje) y fuera de horario.
- Pasajeros: se suman las aperturas de `ceiba_pasajeros` cuya hora cae dentro del intervalo del viaje; no se guarda la pertenencia por pasajero. Null no es 0.
- Un viaje en desvío (< 10 min) no termina; los km desviados cuentan como servicio, no como cumplimiento.

## Rotación de rutas

- Se calcula con los últimos 60 días.
- Una ruta es "predecible" si media + CV ≤ 0.35; si no, queda como informativa.
- La rotación se ve en `/viajes` y en la API `GET /api/admin/rutas/rotacion`.

## Reproceso

- El ciclo corre cada 5 min y recalcula viajes; conserva el id del viaje.
- Al cambiar trazo o parámetros se recalculan los últimos 7 días.
- Reproceso manual:

```powershell
uv run elena-fuel viajes --dias 30 --reiniciar
uv run elena-fuel viajes --dias 30 --reiniciar --dry-run
```

## Pantallas y API

- Frontend: `/viajes` (filtros por ruta, unidad y fechas; máximo 31 días o atajos Hoy/Ayer/7/30 días; filtros de cumplimiento y anomalías; indicadores; cumplimiento por tramo; km por unidad; export CSV; rotación) y `/viajes/{id}` (viajes del día, resultado, mapa, reproductor 10×–300×, línea de tiempo).
- Mapa: tramos en verde/ámbar/rojo, recorrido en azul, desvío en rojo punteado, puntos de control.
- API: `GET /api/admin/rutas/viajes`, `GET /api/admin/rutas/viajes/{id}`, `GET /api/admin/rutas/rotacion`, `POST /api/admin/rutas/{id}/duplicar`.
- Piezas: `src/elena/viajes.py`, `src/elena/viajes_modelos.py`, `src/elena/rutas_variantes.py`; tests en `tests/test_viajes*.py`.
- Migraciones: `sql/202612141600_viajes_v2.sql` y `sql/202612151000_viajes_modelos.sql`.

## Referencias

- `elena-pipeline/docs/viajes-como-funciona.md`, `docs/plan-viajes.md`.
- Chats de `elena-pipeline` y `elena` (dic 2026).
