---
title: "ELENA · Viajes: una unidad solo cuenta en rutas de su empresa"
type: other
status: active
---

# Viajes: una unidad solo cuenta en rutas de su empresa

## Regla

- Una unidad cuenta (viajes, pasos por puntos de control y rotación) **solo en las rutas de su misma empresa**, aunque esté asignada a una ruta de otra empresa. Si el mismo servicio existe en dos empresas (la Línea 10 en TRANSEI y en TROBSA), cada unidad usa las rutas de la suya. (Commit `0f9dca2`.)

## Cambios de código

- `src/elena/ruta_pasos.py`: `_leer_asignaciones` une `autobuses` con `b.idempresa = r.idempresa` al leer las asignaciones.
- `src/elena/viajes.py`:
  - `actualizar_rotacion` solo toma asignaciones de rutas de la empresa de la unidad.
  - `_grupos_variantes` lee `idempresa` y llama a `grupos_de_variantes(notas, activas, empresas)`.
  - `_ruta_previa` busca el último viaje claro de la unidad, dentro de sus rutas actuales y de los 7 días anteriores, para usarlo como ruta del día mientras el día actual todavía no tenga viajes claros.
- `src/elena/viajes_modelos.py`: `grupos_de_variantes(notas, activas, empresas=None)` ahora:
  - incluye las copias de una ruta (`nota_revision.duplicada_de`) en el grupo de su original;
  - parte cada grupo por empresa. Sin `empresas` devuelve el grupo completo (compatibilidad).
- Migración `202612171100_ruta_unidades_misma_empresa.sql`: borra las asignaciones automáticas (`origen = 'historica'`) de unidades a rutas de otra empresa; las asignaciones manuales no se tocan. Es idempotente.

## Viaje claro y viaje dudoso

- Un viaje **claro** gana por 5 puntos o más (`MARGEN_RUTA_PCT`) y ya recorrió el 50 % o más de la ruta (`avance_min_pct`).
- Un viaje es **dudoso** si su ruta ganó por menos de 5 puntos, o si todavía no recorre el 50 % de la ruta: al inicio de la vuelta solo ha pasado por la parte que comparten las variantes (en la Línea 10, los primeros ~8 km).
- Un viaje dudoso toma la ruta que la unidad hizo ese día (la de la mayoría de sus viajes claros) y queda marcado como "ruta del día". Si ese día aún no tiene viajes claros (la primera vuelta), toma la ruta de su último viaje claro de los 7 días anteriores.
- Ejemplos de rotación actual: TRANSEI rota entre la 325 (California) y la 335 (Miguel Alemán); TROBSA entre la 336 (California) y la 327 (Miguel Alemán).
- Pruebas nuevas en `tests/test_viajes_modelos.py`: variantes con copias partidas por empresa e inicio de vuelta con ruta previa.

## Referencias

- `elena-pipeline/docs/viajes-como-funciona.md` (sección 3.4).
- `elena-pipeline/src/elena/viajes.py`, `src/elena/viajes_modelos.py`, `src/elena/ruta_pasos.py`.
- Migración `sql/202612171100_ruta_unidades_misma_empresa.sql`.
- Documentos relacionados: `ELENA · Viajes, cumplimiento y modelos de recorrido`, `ELENA · Geocercas inteligentes, rutas y puntos de control`.
