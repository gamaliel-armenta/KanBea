---
title: "ELENA · Sesiones, usuarios, roles y catálogo de flota"
type: other
status: active
---

# Sesiones, usuarios, roles y catálogo de flota

## Roles y alcance

- `superadmin`: ve todas las empresas.
- `admin`: su empresa.
- `usuario`: sólo las unidades que tiene asignadas en `usuario_autobus`.
- `administracion_interna`: existe uno solo por empresa; administra licencias y unidades, ve las SIMs de todas las empresas y lo crea únicamente el superadmin.
- La asignación usuario ↔ unidad se gestiona en administración; el backend debe aplicar el alcance (no confiar sólo en el filtro del frontend).

## Sesión única

- Tabla `sesion_usuario`: una fila por intento, con dispositivo, agente, IP, estado (`pendiente`, `activa`, `denegada`, `cerrada`), fechas y motivo.
- Un índice único parcial impide más de una sesión `activa` por usuario.
- Endpoints: `POST /api/admin/sesiones/iniciar`, `GET /api/admin/sesiones/estado/{...}`, `GET /api/admin/sesiones/pendientes`, `POST /api/admin/sesiones/decidir`, `POST /api/admin/sesiones/cerrar`.
- La decisión exige `X-Sesion-Id` de una sesión activa (corregido en `00c7427`).
- El flujo completo de dos dispositivos quedó pendiente de prueba autenticada; probarlo en staging.

## Catálogo de flota y umbrales

- `tipos_vehiculo` contiene los tipos de servicio con su velocidad y tiempo de ralentí; `autobuses.clase_flota` apunta al catálogo.
- Los umbrales de ralentí, velocidad y batería se configuran por tipo y/o por unidad según los módulos vigentes; el configurador se expone desde administración.
- La velocidad máxima del catálogo aún no alimenta alertas; no asumir que cambia eventos.
- Cambiar un umbral obliga a recalcular los eventos históricos que corresponda.

## Licencias y SIMs

- Licencias por empresa con límites de unidades y usuarios (catálogo `tipos_licencia`: básica 10 unidades, profesional 50, empresa 200; cuotas de administradores/usuarios por licencia).
- SIMs relacionadas con dispositivos; campos de proveedor, plan, estado, empresa y datos bancarios; no duplicar campos redundantes.
- La antigua idea de "sesiones" como licencia se descartó: sesiones y licencias son cosas distintas.

## Administración

- Módulos administrativos en el frontend: empresas, usuarios, autobuses, dispositivos, licencias/SIMs, configuración, notificaciones y auditoría.
- El backend de administración es un proyecto C# separado (`admin/`) además del API operativo.
- El frontend ya consume `/api/admin/...` y `/api/bff/...`.

## Referencias

- Chats de `elena` y `elena-pipeline` (nov–dic 2026), sobre todo los de roles, licencias, sesiones y catálogo.
