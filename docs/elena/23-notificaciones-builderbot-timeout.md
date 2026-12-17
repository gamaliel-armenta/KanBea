---
title: "ELENA · Notificaciones: BuilderBot sin respuesta no se reintenta"
type: other
status: active
---

# Notificaciones: BuilderBot sin respuesta no se reintenta

## Qué cambió

- En `src/elena/notificaciones.py`, `enviar_whatsapp` distingue ahora dos fallos (commit `b818747`):
  - Error de conexión antes de mandar (`URLError`): se lanza `NotificacionError` y el envío se reintenta en otro ciclo.
  - Timeout esperando la respuesta (`TimeoutError` sin envolver): se lanza `EnvioIncierto` (subclase de `NotificacionError`). El POST ya salió y BuilderBot no respondió a tiempo: el mensaje casi seguro se entregó, y reintentarlo lo duplica.
- En `enviar_pendientes`, al recibir `EnvioIncierto`:
  - La fila de `notif_envios` queda con `estado = 'enviado'`, `enviado_en = now()`, `intentos = intentos + 1` y `ultimo_error = 'sin confirmar: <error>'` (máximo 500 caracteres).
  - Cuenta como enviado y se registra un aviso en el log; no se reintenta.
- Motivo: el 2026-12-16 el aviso de la unidad 08 en Pascola llegó 3 veces por los reintentos ante un BuilderBot lento.
- Prueba nueva: `test_timeout_esperando_respuesta_no_se_reintenta` (un servidor que acepta el POST y nunca contesta → `EnvioIncierto`; nadie escuchando → `NotificacionError` reintentable; la cola queda con estado `enviado`).

## Diagnóstico

- Un envío marcado como `enviado` con `ultimo_error` que empieza con "sin confirmar:" significa que no hubo confirmación de BuilderBot; no se reintentó a propósito para evitar duplicados.
- Si en ese caso el mensaje no llegó, la revisión es manual: no hay reintento automático.

## Referencias

- `elena-pipeline/src/elena/notificaciones.py`, `tests/test_notificaciones.py`.
- `elena-pipeline/docs/notificaciones-arquitectura.md`.
- Documento relacionado: `ELENA · Notificaciones y WhatsApp`.
