---
title: "ELENA ADR-001 · API nativa en C# y retiro progresivo del gateway Express"
type: adr
status: active
---

# ADR-001: API nativa en C# y retiro progresivo del gateway Express

## Contexto

La lógica de negocio vivía en un servidor Express (`api.js`, PM2, puerto 3002). Las peticiones del frontend entraban por IIS y se reenviaban a ese proceso. Con el crecimiento de módulos (eventos, notificaciones, geocercas, viajes) el arreglo se volvió difícil de mantener, con un solo lenguaje/estructura para todo y una zona de responsabilidad difusa entre "API" y worker.

## Decisión

Migrar la API a ASP.NET Core (C#) por fases, en el proyecto `elena-pipeline/api-csharp`, y publicar el binario detrás de IIS:

- El API C# escucha en `127.0.0.1:9080` (el puerto 9080 es solo local).
- Se agrega un `ApiGatewayMiddleware` que reenvía al Express (`3002`) todo endpoint que todavía no se migró; `/api/admin/*` se sirve de forma nativa.
- El entorno de ejecución de producción es el binario publicado, no el código fuente.
- La base sigue siendo la misma (`elena_v2`), sin duplicar datos.

## Alternativas consideradas

- Reescribir todo de una vez y apagar Express: se descartó por el riesgo de romper endpoints en uso.
- Dejar la lógica en Express para siempre: se descartó por mantenibilidad y porque el equipo ya trabajaba con .NET en el resto del stack.

## Consecuencias

- Durante la transición conviven dos procesos: cualquier endpoint que regrese al gateway mantiene el comportamiento viejo (errores, validaciones y alcance anteriores). Al revisar un síntoma, hay que confirmar contra qué proceso está hablando la petición.
- Hay dos logs y dos configuraciones de sesión/autenticación. El gateway añade latencia y dependencia del proceso viejo.
- Cuando el gateway se cae o se reinicia, los endpoints migrados no se ven afectados; los no migrados devuelven error.
- El objetivo final es retirar Express por completo. El estado vigente está en el `README.md` y en la documentación de `elena-pipeline`.

## Referencias

- `elena-pipeline/README.md`, `elena-pipeline/docs/despliegue.md`.
- Chats de `elena-pipeline` (sesión principal, nov 2026) sobre la migración a C#.
