---
title: "ELENA ADR-002 · WhatsApp canónico y normalización de números"
type: adr
status: active
---

# ADR-002: WhatsApp canónico y normalización de números

## Contexto

Los avisos salen por WhatsApp y el número del usuario se guardaba de varias formas: `usuarios.telefono` con formatos distintos según cómo lo capturó el administrador, y en algunos casos con el prefijo viejo de México (`+52 1 ...`). Las plantillas y el worker necesitaban un solo valor confiable. Además hay destinos que no son números personales: grupos de WhatsApp (`...@g.us`) y links de grupo (`HGK...`).

## Decisión

- `usuarios.whatsapp` es la fuente canónica; `usuarios.telefono` queda como espejo.
- México se normaliza a `521` + 10 dígitos, sin `+` (por ejemplo `5216621234567`).
- Otros países se guardan en formato E.164.
- La normalización se aplica al escribir (API C#) y al leer (worker de notificaciones).
- Los destinos que ya son grupo (`...@g.us`) o link de grupo (`HGK...`) se envían tal cual, sin normalización. Esta regla vive tanto en el Python (`destino()`) como en C# (`GrupoWhatsapp`).
- El destino duplicado dentro de un mismo alcance responde `409`.

## Consecuencias

- El número se escribe una sola vez y ambos lados (C# y Python) llegan al mismo destino.
- Ya no existe un formulario separado de "mi WhatsApp" en administración: el número se gestiona en `usuarios`.
- Los campos `whatsapp_verificado_en` y `opt_out_en` dejaron de usarse.
- Cualquier cambio de formato debe reflejarse en los dos lenguajes; hay que revisar ambos `destino()` al tocar la regla.

## Referencias

- `elena-pipeline/docs/notificaciones-arquitectura.md`.
- Chats de `elena-pipeline` (nov 2026) sobre el número de WhatsApp como columna canónica.
