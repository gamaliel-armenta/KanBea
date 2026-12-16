---
title: "ELENA ADR-004 · Sesión única por usuario"
type: adr
status: active
---

# ADR-004: Sesión única por usuario

## Contexto

Un mismo usuario podía iniciar sesión desde varios dispositivos al mismo tiempo. Las sesiones se emitían desde Express y no había forma de ver desde dónde entraba cada quien ni de cerrar un dispositivo ajeno. Se necesitaba controlar el acceso a las sesiones activas y dejar constancia de quién aprueba a quién.

## Decisión

- Tabla `sesion_usuario` con columnas de usuario, dispositivo, agente, IP, estado, creada, última y cerrada, y motivo de cierre (`pendiente`, `activa`, `denegada`, `cerrada`; motivos `salida`, `reemplazada`, `denegada`, `expirada`, `cancelada`).
- Índice único parcial: sólo puede haber una sesión `activa` por usuario.
- El inicio en un dispositivo nuevo queda `pendiente`; un dispositivo con sesión activa lo aprueba o rechaza (`POST /api/admin/sesiones/decidir`). Al aprobar, la sesión anterior se cierra y la nueva toma el relevo.
- El API exige el encabezado `X-Sesion-Id` en las rutas protegidas. El middleware `SesionObligatoriaMiddleware` exime `sesiones/iniciar`, `sesiones/estado/{...}`, `sesiones/pendientes` y `sesiones/cerrar`.
- `decidir` debe validar que la sesión ejecutora esté activa (`ISesionesServicio.DecidirAsync(..., Guid? sesionEjecutora)` con `ActivaDeAsync`); el arreglo de seguridad está en el commit `00c7427`.
- `ICurrentActor` resuelve el usuario autenticado para el resto del API.

## Alternativas consideradas

- Permitir varias sesiones y mostrar la lista para cerrarlas a mano: menos fricción, pero no resuelve el acceso desde un dispositivo desconocido.
- Sesiones indefinidas sin aprobación: no cumple el requisito de control.

## Consecuencias

- Para usar ELENA desde un dispositivo nuevo hace falta que el dispositivo con sesión activa apruebe la entrada; si ese dispositivo se pierde, hoy no hay vía administrativa documentada (deuda conocida).
- El endpoint `decidir` sin sesión activa del ejecutor devuelve acceso denegado.
- El flujo completo con dos dispositivos quedó pendiente de prueba autenticada en la nota del 30 de noviembre; verificar en staging antes de darlo por cerrado.
- El JWT sigue siendo el de Express mientras exista el gateway; el encabezado de sesión se suma a la autenticación.

## Referencias

- `elena-pipeline/sql/53_sesiones.sql`.
- Chats de `elena-pipeline` (nov 2026) y documentación de sesiones del proyecto.
