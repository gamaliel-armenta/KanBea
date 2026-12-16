---
title: "ELENA ADR-003 · Catálogo fijo de tipos de vehículo"
type: adr
status: active
---

# ADR-003: Catálogo fijo de tipos de vehículo

## Contexto

Cada unidad necesita parámetros distintos según el servicio: un camión pesado y un auto sedan no tienen el mismo umbral de ralentí ni la misma velocidad de referencia. Antes esos valores vivían como constantes esparcidas en el código, lo que obligaba a un despliegue para ajustar un umbral.

## Decisión

Crear un catálogo fijo en la base (`tipos_vehiculo`) y ligarlo a cada autobús:

- `autobuses.clase_flota` referencia `tipos_vehiculo`.
- El catálogo vigente (migración `62`) tiene tres tipos: `pesada` → "Servicio pesado" (ralentí 30 min, umbral 3 km/h, máximo 90 km/h), `personal` → "Transporte de personal" (20 min, 3 km/h, 100 km/h) y `sedan` → "Servicio ligero" (10 min, 2 km/h, 100 km/h). Las claves no cambian porque `autobuses.clase_flota` ya las usa.
- El catálogo no se administra desde un CRUD del frontend: se cambia por migración.
- El valor por omisión de `clase_flota` es `personal`.
- `fuel_config.tipo_bateria` (`ligero` / `pesado`) define el perfil de carga de batería (la migración `82` reemplazó el JSON viejo de `tipo_carga`).

## Alternativas consideradas

- Un CRUD completo de tipos de vehículo: más flexibilidad, pero hoy no se necesita y aumenta la superficie de error.
- Constantes en el código: descartado por el costo de cada ajuste.

## Consecuencias

- Cambiar umbrales de ralentí o velocidad por tipo ya no requiere tocar código: se ajusta el catálogo/migración y el worker lo lee.
- Las notas y chats anteriores a la migración `62` citan otros valores (por ejemplo 5/20/30 min); las cifras vigentes son las de la tabla actual.
- La velocidad máxima todavía no se usa para alertas.

## Referencias

- `elena-pipeline/sql/54_tipos_vehiculo.sql`, `62_ajuste_tipos_servicio.sql`.
- Chats de `elena-pipeline` (nov 2026).
