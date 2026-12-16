---
title: "ELENA · Notificaciones y WhatsApp"
type: other
status: active
---

# Notificaciones y WhatsApp

## Arquitectura

- El API C# guarda `/api/notificaciones` y `/api/admin/usuarios`.
- El worker Python `src/elena/notificaciones.py` encola y envía; corre en el ciclo de combustible y en `ceiba-watch`.
- La cola es `notif_envios` (se conservan 48 h). Un envío vence a los 30 min.
- La lista de suscripciones es `notif_suscripciones`; las plantillas, `notif_plantillas` (`texto`, `activo`, `silencio_min`).
- Destino: `usuarios.whatsapp` o `usuarios.telefono` (ver ADR-002).
- La bandeja agregada está en `GET /api/notificaciones/resumen`.

## Alcance de las suscripciones

- `usuario_autobus` define las unidades de cada usuario; el alcance se evalúa **tres veces**: al encolar, al registrar una foto posterior y al enviar.
- Un evento sin plantilla activa no se guarda como suscripción.
- El usuario con rol `usuario` sólo recibe sus unidades y las de su empresa; admin y superadmin, toda su empresa.
- La bienvenida sin unidad no se filtra por alcance.
- El destino duplicado en un mismo alcance responde `409`.

## Reglas de envío vigentes

- Se respeta `silencio_min` de la plantilla.
- No hay ventana horaria global, ni tope diario, ni límite por minuto (se retiraron las reglas anteriores).
- Pausa y horario por usuario viven en `notif_preferencias` (migración `202612111700`): el worker aplica `_EN_HORARIO`; un horario que cruza medianoche se maneja correctamente.
- Las preferencias globales se aplican a todos los usuarios.
- Se retiraron: las reglas por evento, el resumen diario y la verificación de número; ya no se leen `whatsapp_verificado_en` ni `opt_out_en`.
- El aviso global (`sql/79`) permite avisar a todos los usuarios de una empresa.
- El mutex `Global\ELENA-ceiba-watch` evita dos workers de envío a la vez.

## API

- `GET /api/notificaciones/eventos`.
- `GET /api/notificaciones/me` y `PUT /api/notificaciones/me` (parcial desde el 2026-12-11):
  - `{ whatsapp? }`: `""` quita el número.
  - `{ eventos? }`: activa/desactiva eventos.
  - `{ unidades? }`: `[]` significa todas.
  - `{ pausado? }`: pausa.
  - `{ horario? }`: `{ siempre: true }` quita el horario; `{ siempre: false, dias: [1..5], desde: "07:00", hasta: "19:00" }`.
- `GET /api/notificaciones/usuarios/{id}` y `PUT /api/notificaciones/usuarios/{id}` para administración.
- Se retiró `GET|PUT /api/admin/usuarios/yo/whatsapp`.

## Fallos típicos y diagnóstico

- Envíos que no salen: revisar `notif_envios` (estado, fecha), alcance (`usuario_autobus`), plantilla activa y `notif_preferencias`.
- Vencidos a los 30 min: normalmente el worker no estaba corriendo o el gateway no dejó llegar la petición.
- Mensajes duplicados: dos procesos de envío vivos; revisar procesos por línea de comandos.

## Referencias

- `elena-pipeline/docs/notificaciones-arquitectura.md`, `docs/ceiba-alarmas.md`, `docs/ceiba-watch.md`.
- Chats de `elena-pipeline` (nov–dic 2026).
