---
title: "ELENA · Geocercas inteligentes, rutas y puntos de control"
type: other
status: active
---

# Geocercas inteligentes, rutas y puntos de control

## Geocercas

- Tabla `geocercas` con: `idempresa`, `nombre`, `descripcion`, `tipo` (`manual` | `calculada`), `estado` (`activa` | `inactiva` | `sugerida` | `rechazada`), `geometria` JSONB (Polygon, o Circle con `center: [lng, lat]` y `radius_m`), `permanencia_min` (0–1440), `horario`, `unidades` (`text[]`, vacío = todas), `confianza`, `visitas`, `creado_por`, `revisado_por`, `nota_revision`.
- El backend valida que un polígono tenga ≥ 4 puntos y un círculo un radio válido; no se usa PostGIS.
- La edición de una geocerca editada o aprobada es administrativa; las sugerencias no se activan solas.
- Permisos: superadmin/admin pueden administrar; usuario puede consultar.
- Geocercas preautorizadas por empresa en los chats: "Patio Empresa" y "Casa Operador" (desactivables por administración).

## Endpoints

`GET /api/admin/geocercas`, `GET /api/admin/geocercas/sugerencias`, `GET /api/admin/geocercas/{id}`, `POST /api/admin/geocercas`, `PUT /api/admin/geocercas/{id}`, `POST /api/admin/geocercas/{id}/revision`, `POST /api/admin/geocercas/sugerencias/{id}/decidir`, `DELETE /api/admin/geocercas/{id}` (una geocerca sugerida responde `409`).

## Generador de sugerencias

```powershell
uv run elena-fuel sugerir-geocercas --empresa 1 --dias 30 --dry-run
uv run elena-fuel sugerir-geocercas --empresa 1 --dias 30
```

- Pipeline: GPS → paradas → suavizado Kalman+RTS → DBSCAN → polígono o círculo → confianza → deduplicación.
- Sin `--dry-run` inserta con `estado='sugerida'`; nunca activa automáticamente.
- La tarea `ELENA Sugerir Geocercas` corre los lunes 04:00: `sugerir_geocercas_semanal.bat --todas`; su log es `C:\ELENA-control-cambios\logs\sugerir_geocercas.out`.

## Geocercas por empresa (versiones)

Desde la migración `84`, `idgeocerca_origen` liga una versión con su origen. Reglas de empresa:

- Una unidad "pasa" por una geocerca si fue vista en 2 días distintos de los últimos 30.
- Una versión nace como `sugerida`.
- Si el origen es `casa_operador`, la versión se llama "Zona compartida N".
- La versión original se desactiva si ya no es de su empresa y otra empresa aprobó su versión.
- No se mueve una geocerca a una empresa que ya tiene su versión.
- Para asignar versiones a las empresas: `uv run elena-fuel vincular-geocercas --dry-run -v`, y luego sin `--dry-run`.

## Rutas y puntos de control

- La ruta se guarda con su trazo (LineString) y se divide en 6 tramos para evaluar cumplimiento.
- El terminal es el punto de orden 1 y los puntos intermedios están en `ruta_pasos`.
- Los horarios de operación y los parámetros viven en `viajes_parametros` (ver ADR-006 y "ELENA · Viajes").
- Las rutas se pueden duplicar (`POST /api/admin/rutas/{id}/duplicar`); los cambios de trazo recalculan viajes de los últimos 7 días.
- Unidad ↔ ruta: la asignación de una o varias unidades a una ruta se hace en administración; el reproductor de la ruta muestra el sentido correcto.

## Referencias

- `elena-pipeline/docs/geocercas.md`, `docs/plan-viajes.md`, `docs/viajes-como-funciona.md`.
- Chats de `elena-pipeline` y `elena` (nov–dic 2026).
