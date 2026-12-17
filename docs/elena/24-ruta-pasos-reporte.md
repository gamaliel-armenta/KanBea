---
title: "ELENA · Pasos por puntos de control sin duplicados entre variantes"
type: other
status: active
---

# Pasos por puntos de control sin duplicados entre variantes

## El problema

- La tabla `ruta_pasos` guarda, por cada ruta y cada unidad asignada a ella, toda visita a una parada de esa ruta, **sin mirar qué ruta iba haciendo la unidad**.
- Una unidad que rota entre dos variantes (Línea 10 California y Línea 10 Miguel Alemán) está asignada a las dos. Las paradas que comparten (Miravalle, Puente Villa Bonita, …) quedaban **dos veces** en el reporte: una por cada variante.

## La solución: vista `ruta_pasos_reporte`

- Migración `202612171200_ruta_pasos_reporte.sql` (commit `aee5463`): crea la vista `public.ruta_pasos_reporte` sobre `ruta_pasos`. Solo crea la vista; es idempotente.
- La vista deja cada paso en la ruta que la unidad iba haciendo, según los viajes (motor v2):
  1. **Dentro de un viaje**: el paso aparece solo en la ruta de ese viaje.
  2. **Fuera de todo viaje** (traslado a la terminal, regreso a la base): aparece en la ruta del día de la unidad, la de más km en servicio ese día (hora de Hermosillo).
  3. **Sin ningún viaje ese día**: no hay con qué decidir y se deja en todas sus rutas.
- Se calcula al consultar: si la ruta de un viaje cambia (por ejemplo, un viaje en curso dudoso que se vuelve claro), el reporte cambia con él. `ruta_pasos` no cambia.
- Referencias de tiempo: un viaje cubre un paso si `inicio ≤ entrada` y `inicio > entrada − 12 h`; un viaje en curso cuenta hasta `now()`.
- Requisitos: migraciones `202612101200` (`ruta_pasos`) y `202612141600` (viajes v2).

## Uso en el API

- Las consultas de `RutaRepository.cs` leen `public.ruta_pasos_reporte` en lugar de `public.ruta_pasos` para el listado de pasos, los tiempos entre pasos, el resumen por parada y las estadísticas de permanencia.
- El comentario de `PasoDto` quedó actualizado: los pasos vienen de la vista y cada uno aparece solo en la ruta del viaje en que ocurrió.

## Referencias

- `elena-pipeline/sql/202612171200_ruta_pasos_reporte.sql`.
- `elena-pipeline/admin/Admin.Infrastructure/RutaRepository.cs`, `admin/Admin.Application/Dtos.cs`.
- Documentos relacionados: `ELENA · Viajes: una unidad solo cuenta en rutas de su empresa`, `ELENA · Geocercas como puntos de control de las rutas`.
