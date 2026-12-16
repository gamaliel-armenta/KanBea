---
title: "ELENA · Incidentes y lecciones aprendidas"
type: other
status: active
---

# Incidentes y lecciones aprendidas

Registro de los incidentes que dejaron huella en los chats de `elena` y `elena-pipeline`, con la causa y la lección operativa.

## 1. Alertas enviadas a unidades ajenas (2026-11-28)

**Síntoma.** Un usuario con acceso sólo a YARIS y bus 3 recibía avisos de buses 5, 6, 8, 9, 10, 12, 13 y 25. En la evidencia de un día se vieron 85 avisos enviados a unidades fuera de alcance (bus 3: 20, topado por el límite diario de 20; bus 1: 7; bus 10: 6; bus 12: 7; bus 13: 9; bus 25: 7; bus 26: 5; bus 5: 2; bus 6: 5; bus 8: 4; bus 9: 13).

**Causas.**
- Había cuatro procesos `ceiba-watch` vivos: algunos eran PIDs anteriores al filtro de alcance.
- El filtro de alcance no estaba aplicado en esas versiones viejas.
- Un bug del frontend (`if (this.asignando) return;`) descartaba clics al asignar unidades.
- El SQL de alcance trataba `NULL` como "todas las unidades".

**Corrección.**
- Filtro en las consultas (`CANDIDATOS_SQL` / `FOTOS_PENDIENTES_SQL`) con `u.rol <> 'usuario' OR EXISTS (usuario_autobus ...)`.
- `enviar_pendientes` revalida el alcance antes de enviar y marca `fuera_de_alcance` lo que ya no aplica.
- Admin y superadmin ven toda su empresa; usuario sólo sus unidades.
- Mutex `Global\ELENA-ceiba-watch` para que no convivan procesos (commit `99eefa9`).
- El frontend guarda la asignación de una en una y no descarta clics.

**Lecciones.**
- Poner el filtro en el repositorio no sirve si sigue corriendo código viejo: hay que verificar procesos y fechas de arranque.
- `Stop-ScheduledTask` no mata procesos hijos; matar el árbol completo (`taskkill /T /F`).
- El tope diario puede ocultar el problema: la cifra real pudo ser mayor.
- Una asignación de UI debe registrarse por separado; descartar clics por "ya estoy asignando" pierde unidades.

## 2. Despliegue por RDP (2026-11-30)

**Síntoma.** Un despliegue manual por escritorio remoto no terminaba de forma reproducible: `SendKeys` convertía `\` en `--` y `/` en `&`; el portapapeles pegaba un solo carácter; Alt+Tab no enfocaba la ventana correcta.

**Corrección.** Se cambió a `keybd_event` (Alt+45 para `-`, Alt+92 para `\`), se escribió el resultado en `\\tsclient\C` como prueba y se documentó el despliegue. Se desplegó el commit `00c7427` (sesiones) con la base respaldada (`C:\ELENA\backups\elena_v2_20261130_163444.dump`, 63.711.391 bytes) y el ZIP (51.798.543 bytes).

**Lecciones.**
- El escritorio remoto no es un canal confiable para automatizar; usar SSH/scripts.
- No ejecutar el binario antes de correr las migraciones.
- El ZIP del API no incluye el frontend.
- El log escrito en `\\tsclient\C` es la mejor prueba de que un comando se ejecutó en la sesión RDP.

## 3. Batería falsa por voltaje mal leído (CORBER)

**Síntoma.** Una unidad CORBER con perfil 24 V marcaba eventos de batería constantes (39 eventos) mientras medía 12 V: el perfil nominal estaba mal guardado.

**Corrección.** Se agregó la detección del perfil por bandas cuando el nominal es nulo y se documentó revisar `sistema_voltaje`/`bateria_tipo`. También se unificaron umbrales (ver ADR-005).

**Lección.** El voltaje nominal es un dato de la unidad, no una suposición por tipo de vehículo; si está vacío, hay que detectarlo antes de emitir alertas.

## 4. Error 500 al consultar un viaje

**Síntoma.** `GET /api/admin/rutas/viajes/4938` devolvía 500 tras el cambio del motor de viajes.

**Causa probable.** El detector de desvío y los modelos nuevos no toleraban un valor nulo en las columnas recién agregadas (anomalías/umbrales) para viajes antiguos.

**Lección.** Al agregar columnas a tablas de viajes, considerar los viajes existentes y no asumir que el modelo siempre devuelve todos los campos. Recalcular tras migrar parámetros.

## 5. Migraciones con número duplicado

**Síntoma.** `55` y `56` existen dos veces (combustible y licencias). Un glob `5*.sql` aplicaba el archivo equivocado.

**Lección.** Aplicar por nombre exacto y revisar la sección de migraciones; el ledger evita reaplicar, pero no adivina la intención.

## 6. Staging sin recursos

**Síntoma.** El servidor estuvo al 90–100 % de recursos con staging activo y la sincronización corriendo.

**Medida.** El 2026-12-10 se deshabilitó `ELENA Staging Sync`; el runbook explica cómo reactivarla. El frontend de staging debe compilarse con la URL de staging.

**Lección.** Staging consume CPU/RAM del mismo servidor; hay que tratarlo como un recurso compartido y documentar cómo encenderlo.

## Referencias

- Chats de `elena-pipeline` (nov–dic 2026), bóveda `Cerebro ELENA` (Incidentes) y `elena-pipeline/docs/despliegue.md`.
