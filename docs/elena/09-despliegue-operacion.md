---
title: "ELENA · Despliegue y operación"
type: runbook
status: active
---

# Despliegue y operación

## Objetivo

Desplegar API, worker y frontend de ELENA sin romper producción, dejando siempre forma de volver atrás y de comprobar que el cambio quedó activo.

## Servidor

- Host `WIN-6U07LVV6SKO`, IP `74.208.29.216`, acceso por SSH (`ssh gps`, usuario `Administrator`).
- Producción: `https://elenas.integran.mx` (IIS, sitio `ElenaSvelte`, build en `C:\Sites\elenas`).
- Staging: `https://elenas-staging.integran.mx` (IIS, sitio `ElenaStaging`, pool propio, build en `C:\Sites\elenas-staging`, API en `127.0.0.1:9081`, tarea `ELENA API Staging`, base `elena_v2_staging`).
- API operativa: `127.0.0.1:9080`, tarea `ELENA API C Sharp`, ejecutable en `C:\ELENA\api\actual\ElEna.Api.exe` (junction `actual` → carpeta de release). Arranque `C:\ELENA\api\start-api.ps1`.
- Clon de código de producción: `C:\ELENA-control-cambios` (rama `control-cambios`). Clon/worktree de staging: `C:\ELENA-staging`.
- Base: PostgreSQL `elena_v2` en `74.208.29.216:5432`.

## Tareas programadas

| Tarea | Qué hace | Frecuencia |
| --- | --- | --- |
| `ELENA API C Sharp` | API C# de producción | siempre |
| `ELENA API Staging` | API de staging | siempre |
| `ELENA combustible` | `run_cycle.bat` | cada 5 min |
| `ELENA Ceiba Watch` | `ceiba-watch` | proceso continuo |
| `ELENA Sugerir Geocercas` | `sugerir_geocercas_semanal.bat --todas` | lunes 04:00 |
| `ELENA Staging Sync` | copia telemetría de producción a staging | deshabilitada desde 2026-12-10 |

- El job de combustible no requiere reinicio tras un despliegue de worker (corre en cada ciclo).
- `ceiba-watch` sí: si cambia `notificaciones.py`, `ceiba*.py` o `cli_fuel.py`, hay que matar los procesos Python con `ceiba-watch` en su línea de comandos (no confiar en `Stop-ScheduledTask`: no mata hijos) y el lanzador lo levanta en ~10 s.
- `Stop-ScheduledTask` no mata procesos hijos; para parar de verdad se usa `taskkill /T /F` o se mata por línea de comandos.

## Despliegue de API (producción)

1. Confirmar que el commit está en `origin/control-cambios` y que el clon está limpio y al día (`git fetch` y `merge --ff-only`).
2. Revisar migraciones pendientes: `tools/migraciones.py pendientes`; las que falten se aplican con respaldo previo y quedan en el ledger `_deploy_migrations`.
3. Ejecutar en el servidor:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\ELENA-control-cambios\tools\deploy-api.ps1 -Commit <sha>
```

4. El script: valida que el commit sea avance directo de la rama, clon limpio y migraciones; compila y publica en `C:\ELENA\api\releases\<fecha>-<commit>`; cambia la junction `actual`; reinicia la tarea; si `/api/health` no responde en ~60 s, hace rollback automático. Tarda 2–4 min.
5. Verificar:
   - El exe ejecutándose es el de la release esperada y la tarea apunta a `C:\ELENA\api\start-api.ps1`.
   - `GET /api/health` responde.
   - `LastTaskResult = 0` en la tarea de combustible y su log `C:\ELENA-control-cambios\logs\elena_fuel.log`.
   - `ceiba-watch` sigue Running y su log se mueve (cada 15 s aprox.).
   - Log del API: `C:\ELENA\api\logs\elena-api.log`.

## Despliegue de worker

- Pull + `git revert`/`push` del lado del desarrollador; en el servidor: `gps` → `cd C:\ELENA-control-cambios` → `git fetch` → `merge --ff-only`.
- Si el cambio toca `notificaciones.py`, `ceiba*.py` o `cli_fuel.py`: matar ceiba-watch (ver arriba) para que el lanzador lo levante con el código nuevo.
- Si toca el job de combustible, no se reinicia: el siguiente ciclo (5 min) ya usa el código nuevo.

## Despliegue de frontend

- Build local con `pnpm ci` y `pnpm run build` (`.env.production` con la URL de producción).
- Publicar con `robocopy build C:\Sites\elenas /MIR /XF web.config` (nunca sobrescribir `web.config`: tiene el rewrite de `/api`).
- Para staging: compilar con `VITE_API_TARGET=https://elenas-staging.integran.mx` y copiar a `C:\Sites\elenas-staging`; el `web.config` de staging apunta a 9081. **Nunca copiar el build de producción a staging** (trae URLs y la API de producción, además CORS lo bloquea).

## Staging

- Desplegar un commit: `powershell -NoProfile -ExecutionPolicy Bypass -File C:\ELENA-staging\tools\deploy-staging.ps1 -Commit <sha>` (aplica migraciones en `elena_v2_staging` y corre smoke).
- La sincronización de telemetría (`tools/staging_sync.py`, tarea `ELENA Staging Sync`) está deshabilitada desde 2026-12-10 por falta de recursos. Se puede habilitar con `Enable-ScheduledTask` + `Start-ScheduledTask`; se apaga con `Disable-ScheduledTask` + `Stop-ScheduledTask`.
- Refrescar la base de staging: detener `ELENA API Staging`, correr `tools/staging_base.py refrescar` y volver a iniciar.
- JWT de staging es propio: un token de staging no sirve en producción ni al revés.

## Rollback

- API: se conservan las últimas 3 releases. Cambiar la junction `actual` a la release anterior (`rmdir` + `New-Item -ItemType Junction`) y ejecutar `deploy-api.ps1 -SoloReiniciar`.
- Código de worker: `git revert` + push + despliegue normal.
- Frontend: respaldo del build anterior (el script de despliegue lo guarda) y recopiar.
- **Las migraciones no tienen vuelta automática**: el rollback del API no revierte la base. El `pg_dump` previo es la única red de seguridad.

## Problemas comunes

- **`git pull` falla**: el clon tiene cambios locales o no está en la rama; resolver antes de desplegar.
- **El cambio no se ve**: confirmar la release activa, el puerto, y que la tarea apunte al start-api correcto.
- **`/api/health` no responde**: revisar log del API; el script ya debió revertir, pero confirmar la junction.
- **SSH `connection closed`**: reintentar; no dejar el clon a medias.
- **`psql` pide contraseña**: usar la conexión de Python (`get_connection()`), que toma los secretos de la configuración.
- **Avisos con comportamiento viejo**: puede haber un proceso viejo (gateway/ceiba-watch) vivo; revisar cuántos procesos hay y sus líneas de comando.
- **`dotnet test` de admin falla con `Win32Exception (5): Acceso denegado`**: restricción del entorno en ese equipo, no es fallo de las pruebas.

## Referencias

- `elena-pipeline/docs/despliegue.md`, `docs/runbook-despliegue-paralelo.md`, `docs/comandos-powershell.md`.
- Chats de `elena-pipeline` (nov–dic 2026) sobre despliegue y RDP.
