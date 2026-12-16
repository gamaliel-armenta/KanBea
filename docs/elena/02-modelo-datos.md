---
title: "ELENA · Modelo de datos y migraciones"
type: other
status: active
---

# Base de datos

- Motor: PostgreSQL 18. Base de producción `elena_v2`; base de staging `elena_v2_staging`.
- El servidor es `74.208.29.216`, puerto `5432`.
- El API C# usa Npgsql; la parte administrativa usa EF Core.
- Las migraciones viven en `elena-pipeline/sql` y son archivos numerados e idempotentes en su mayoría.

## Tablas principales

| Dominio | Tablas |
| --- | --- |
| Flota | `autobuses`, `tipos_vehiculo`, `fuel_config`, `usuario_autobus` |
| Usuarios | `usuarios`, `usuario_autobus`, roles y permisos |
| Telemetría | `gps_records`, `fuel_events`, `fuel_bateria_reciente`, `fuel_bateria_estacionamiento` |
| Combustible | `fuel_config` (umbrales y perfiles), `fuel_events`, `km_unidad_dia` |
| Ceiba | `ceiba_alarmas`, `ceiba_alarm_types`, `ceiba_pasajeros` |
| Notificaciones | `notif_plantillas`, `notif_suscripciones`, `notif_envios`, `notif_preferencias` |
| Geocercas | `geocercas` |
| Rutas y viajes | `rutas`, `ruta_pasos`, `ruta_tramos`, `viajes`, `viaje_tramos`, `viajes_estado`, `viajes_parametros`, `ruta_umbrales`, `rotacion_unidades` |
| Sesiones | `sesion_usuario` |

Notas de diseño relevantes:

- `usuarios.whatsapp` es el número canónico; `usuarios.telefono` se mantiene como espejo.
- `autobuses.clase_flota` referencia el catálogo fijo `tipos_vehiculo`.
- `usuario_autobus` define el alcance de unidades por usuario (rol usuario sólo ve las suyas; admin y superadmin ven las de su empresa).
- `geocercas.geometria` es JSONB (Polygon o Circle con centro `[lng, lat]` y radio en metros). No se usa PostGIS.
- `fuel_events` contiene los eventos calculados por el worker; la API C# también calcula eventos al vuelo desde `gps_records` para `/api/unidades/{id}/eventos`. Los generados al vuelo no se guardan.
- `ceiba_pasajeros` guarda una fila por uuid de pasajeros; el conteo por viaje se hace en consulta.

## Migraciones

- Formato: archivos `.sql` numerados, con respaldo previo y un ledger de migraciones aplicadas (`_deploy_migrations`). El control lo lleva `tools/migraciones.py` (`pendientes`, `aplicar`, `registrar`).
- El despliegue se detiene si falta una migración declarada.
- **No ejecutar todos los `.sql` en bloque**: revisar cada archivo y correrlo en orden sobre la base correcta. Antes de migrar producción, respaldo con `pg_dump`.
- Existen **números duplicados**: `55` y `56` tienen dos archivos distintos (combustible y licencias). Nunca usar un glob tipo `5*.sql`; aplicar por nombre de archivo.
- Hitos recientes: `53` sesión única; `54` catálogo `tipos_vehiculo`; `58` backfill de `fuel_config`; `60` geocercas; `62` ajuste de tipos de servicio; `76` `sistema_voltaje`; `77` trigger de copia de `bateria_tipo`; `80` overrides de batería en `fuel_config`; `82` `fuel_config.tipo_bateria`; `84` `idgeocerca_origen` para versiones de geocerca por empresa.
- Aplicar las migraciones **antes** de desplegar el binario nuevo; si no, el API falla con errores del tipo `42703 column ... does not exist`.

## Lecciones aprendidas

- No re-ejecutar `sql/51` (notificaciones) después de que fue retirada por `52`.
- Las migraciones no tienen vuelta automática: el rollback del API no revierte la base. Un `pg_dump` previo es la red de seguridad real.
- Staging puede ir detrás del código: si se refresca `elena_v2_staging` desde producción, hay que volver a correr `deploy-staging.ps1` con el mismo commit para aplicar las migraciones que falten.
- Los `tables` de datos copiados a staging se mantienen listados en `tools/staging_sync.py`; si una tabla nueva del worker debe verse allí, hay que agregarla a `TABLAS`.
