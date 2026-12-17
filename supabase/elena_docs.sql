-- ============================================================
-- KanBea · Documentación de ELENA generada desde los chats
-- Proyectos revisados: elena y elena-pipeline
-- Generado con: node scripts/generate-elena-docs.mjs
--
-- Uso:
--   1. Ejecuta este archivo en el SQL Editor de Supabase.
--   2. Los documentos quedan en /docs con el estado indicado.
--
-- Idempotente por título: volver a ejecutarlo no duplica documentos.
-- Si editas el texto de un documento, borra el existente (o actualiza
-- body_md a mano) antes de re-ejecutar; este script no sobrescribe.
-- ============================================================

begin;

insert into public.documents (type, title, body_md, status)
select v.type, v.title, v.body_md, v.status
from (values
	('other', 'ELENA · Visión general y arquitectura', $md$# Visión general

ELENA es la plataforma de monitoreo de flota de las unidades de transporte: integra telemetría GPS, combustible, batería, eventos de flota, notificaciones por WhatsApp, geocercas, rutas y viajes. El sistema atiende varias empresas, separa la información por empresa y por unidad, y alimenta un frontend web con dashboard, eventos, viajes, notificaciones y administración.

Estos documentos se escribieron a partir de la revisión de los chats de los proyectos `elena` (frontend) y `elena-pipeline` (API, worker y SQL), contrastados con la documentación viva de ese repositorio. Los chats son la fuente de las decisiones y de las lecciones; la documentación del repositorio es la fuente de verdad del estado actual cuando ambas difieren.

## Repositorios y piezas

| Pieza | Repositorio / carpeta | Tecnología |
| --- | --- | --- |
| Frontend | `elena` (rama `frontend-bff-test`) | SvelteKit, Svelte 5, TypeScript, Tailwind CSS 4, daisyUI 5 |
| API operativa | `elena-pipeline/api-csharp` | .NET 10, ASP.NET Core, Npgsql |
| API administrativa | `elena-pipeline/admin` | .NET 10 |
| Worker de datos | `elena-pipeline/src/elena` | Python, paquete editable, CLI `elena-fuel` |
| Base de datos | PostgreSQL `elena_v2` en `74.208.29.216:5432` | migraciones en `elena-pipeline/sql` |
| Integración | rama `control-cambios` de `elena-pipeline` | se despliega al servidor |

- El repositorio del frontend se llama `fuel-dashboard-svelte/elena`. El backend no lo compila ni lo publica.
- El antiguo gateway Express (`api.js`, PM2, puerto `3002`) está en retiro: el API nativo cubre cada vez más endpoints y el gateway solo reenvía lo que falta. Mientras exista, conviven dos logs y dos fuentes de error.
- La base de datos de producción es `elena_v2`; la de staging es `elena_v2_staging` (copia saneada, sin teléfonos ni WhatsApp).

## Flujo de una petición

1. El navegador llama a `/api/...` en el mismo origen (IIS, 80/443).
2. IIS pasa la petición al API C# en `127.0.0.1:9080` (producción) o al puerto activo del stack.
3. Si el endpoint todavía no existe en C#, el middleware de gateway reenvía al Express (`127.0.0.1:3002`).
4. El API consulta PostgreSQL, aplica permisos y responde JSON.

```text
Navegador -> IIS -> API C# (9080) -> PostgreSQL elena_v2
                       |
                       +--> gateway -> Express (3002) -> PostgreSQL
```

## Flujo de la telemetría

1. Ceiba entrega posiciones, alarmas y fotos (API y FTP).
2. `ceiba-watch` consulta alarmas de forma continua (polling de 60 s con solape de 5 min) y guarda `ceiba_alarmas`; los procesos hermanos traen fotos y pasajeros.
3. El job de combustible corre cada 5 min (`run_cycle.bat`): ventanas GPS, nivel, rendimiento, eventos, batería, ralentí y movimiento. Los avisos se encolan en `notif_envios`.
4. El motor de viajes calcula viajes, cumplimiento por tramos, kilometraje y anomalías sobre el GPS guardado.
5. El worker de notificaciones envía la cola por WhatsApp.
6. El frontend consume `/api/...` para dashboard, eventos, viajes, notificaciones, configuración y administración.

```text
Ceiba -> ceiba-watch -> ceiba_alarmas / fotos / ceiba_pasajeros
GPS -> gps_records -> worker combustible -> fuel_events / notif_envios
                                      -> worker viajes -> viajes / viaje_tramos / km_unidad_dia
notif_envios -> WhatsApp -> notif_envios (enviado / error / vencido)
Frontend (SvelteKit) -> API C# -> datos calculados y configuración
```

## Módulos funcionales

- **Dashboard**: estados de flota (En movimiento, Estacionadas, Ralentí, Inactivas), resumen del día, "Requiere atención" y última telemetría de cada unidad.
- **Eventos de flota**: movimiento, estacionamiento, ralentí, ignición, puertas, maniobras, alertas inteligentes, desconexión de sensor y batería.
- **Combustible**: nivel estimado, rendimiento km/L, cargas, extracciones y consumo por franja.
- **Batería y carga**: perfil 12 V / 24 V, voltaje en reposo, caídas y eventos.
- **Geocercas y rutas**: geocercas manuales y calculadas, rutas con trazo, corredor y puntos de control.
- **Viajes**: cumplimiento por tramo, anomalías, kilometraje por unidad y pasajeros.
- **Notificaciones**: suscripciones por usuario y unidad, plantillas, horario, pausa y cola de envío por WhatsApp.
- **Administración**: empresas, usuarios, autobuses, catálogo de flota, sesiones, licencias SIM y módulos internos.

## Referencias

- Documentación técnica actual: `elena-pipeline/README.md` y `elena-pipeline/docs/`.
- Bitácora de la fuente de estos documentos: "ELENA · Chats revisados".
- Incidentes operativos: "ELENA · Incidentes y lecciones aprendidas".$md$, 'active'),
	('other', 'ELENA · Modelo de datos y migraciones', $md$# Base de datos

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
- Los `tables` de datos copiados a staging se mantienen listados en `tools/staging_sync.py`; si una tabla nueva del worker debe verse allí, hay que agregarla a `TABLAS`.$md$, 'active'),
	('adr', 'ELENA ADR-001 · API nativa en C# y retiro progresivo del gateway Express', $md$# ADR-001: API nativa en C# y retiro progresivo del gateway Express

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
- Chats de `elena-pipeline` (sesión principal, nov 2026) sobre la migración a C#.$md$, 'active'),
	('adr', 'ELENA ADR-002 · WhatsApp canónico y normalización de números', $md$# ADR-002: WhatsApp canónico y normalización de números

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
- Chats de `elena-pipeline` (nov 2026) sobre el número de WhatsApp como columna canónica.$md$, 'active'),
	('adr', 'ELENA ADR-003 · Catálogo fijo de tipos de vehículo', $md$# ADR-003: Catálogo fijo de tipos de vehículo

## Contexto

Cada unidad necesita parámetros distintos según el servicio: un camión pesado y un auto sedan no tienen el mismo umbral de ralentí ni la misma velocidad de referencia. Antes esos valores vivían como constantes esparcidas en el código, lo que obligaba a un despliegue para ajustar un umbral.

## Decisión

Crear un catálogo fijo en la base (`tipos_vehiculo`) y ligarlo a cada autobús:

- `autobuses.clase_flota` referencia `tipos_vehiculo`.
- El catálogo vigente (migración `62`) tiene tres tipos: `pesada` → "Servicio pesado" (ralentí 30 min, umbral 3 km/h, máximo 90 km/h), `personal` → "Transporte de personal" (20 min, 3 km/h, 100 km/h) y `sedan` → "Servicio ligero" (10 min, 2 km/h, 100 km/h). Las claves no cambian porque `autobuses.clase_flota` ya las usa.
- El catálogo no se administra desde un CRUD del frontend: se cambia por migración.
- El valor por omisión de `clase_flota` es `personal`.
- `fuel_config.tipo_bateria` (`ligero` / `pesado`) define el perfil de carga de batería (la migración `82` reemplazó el JSON viejo de `tipo_carga`).

## Alternativas consideradas

- Un CRUD completo de tipos de vehículo: más flexibilidad, pero hoy no se necesita y aumenta la superficie de error.
- Constantes en el código: descartado por el costo de cada ajuste.

## Consecuencias

- Cambiar umbrales de ralentí o velocidad por tipo ya no requiere tocar código: se ajusta el catálogo/migración y el worker lo lee.
- Las notas y chats anteriores a la migración `62` citan otros valores (por ejemplo 5/20/30 min); las cifras vigentes son las de la tabla actual.
- La velocidad máxima todavía no se usa para alertas.

## Referencias

- `elena-pipeline/sql/54_tipos_vehiculo.sql`, `62_ajuste_tipos_servicio.sql`.
- Chats de `elena-pipeline` (nov 2026).$md$, 'active'),
	('adr', 'ELENA ADR-004 · Sesión única por usuario', $md$# ADR-004: Sesión única por usuario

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
- Chats de `elena-pipeline` (nov 2026) y documentación de sesiones del proyecto.$md$, 'active'),
	('adr', 'ELENA ADR-005 · Un solo umbral de batería en reposo', $md$# ADR-005: Un solo umbral de batería en reposo

## Contexto

El monitoreo de batería nació con perfiles de carga por voltaje (ligero/pesado), bandas de advertencia y prioritaria, y umbrales en JSON dentro de `fuel_config`. El resultado fue demasiados eventos: advertencias que no distinguían un problema real, eventos duplicados y reglas que el usuario final no entendía. En particular, una batería de 12 V en reposo en 12.2 V y una de 24 V en 24.4 V generaban alertas distintas según el perfil.

## Decisión

- Hay un único umbral de **reposo mínimo** por voltaje nominal: `12.0 V` para 12 V y `24.0 V` para 24 V (bajó desde 12.2/24.4 el 8 de diciembre de 2026).
- Hay un solo tipo de evento de batería: la advertencia. Se retiraron los eventos de prioritaria y la banda intermedia (24.0–24.5).
- Los perfiles de carga (alternador) siguen existiendo por voltaje nominal, en `public.baterias` (catálogo, 74 filas) y en `fuel_config.bateria_*_v` (overrides por unidad). `_perfiles_default` queda sólo como respaldo.
- El voltaje nominal de la unidad se copia de `autobuses.bateria_tipo` (12v / 24v) a `sistema_voltaje` por trigger; si está nulo, el job lo detecta con bandas antes de calcular.

## Consecuencias

- Los eventos viejos no se borran solos: para depurar hay que revisar `fuel_config`, `fuel_bateria_reciente` y `fuel_events` con las reglas nuevas.
- Si se cambia un umbral, hay que recalcular con `uv run elena-fuel bateria --recalcular --desde "AAAA-MM-DD"`.
- El calibrado del voltaje durante carga sigue documentado en "ELENA · Batería y sistema de carga".

## Referencias

- `elena-pipeline/docs/bateria-umbrales.md`.
- Chats de `elena-pipeline` y `elena` (dic 2026) sobre la unificación de umbrales.$md$, 'active'),
	('adr', 'ELENA ADR-006 · Viajes v2: corredor de 80 m, modelos estadísticos y anomalías', $md$# ADR-006: Viajes v2: corredor de 80 m, modelos estadísticos y anomalías

## Contexto

La detección de viajes necesitaba contestar tres preguntas: ¿la unidad cubrió su ruta?, ¿lo hizo en su sentido?, ¿el comportamiento del viaje es normal? El primer motor usaba umbrales fijos (corredor, tiempos sin punto de control, avance mínimo) y producía cortes prematuros en rutas con terminales largos y viajes partidos cuando el GPS tenía huecos. Además, rutas largas (por ejemplo 325 y 327, con unos 24 km sin puntos intermedios) se cerraban antes de tiempo con la regla de "30 minutos sin punto de control".

## Decisión

- Un viaje inicia cuando la unidad toca cualquier tramo de su ruta dentro del horario de operación (05:00 a 23:00, hora de Hermosillo). Si estaba parada, se recorre hasta que se mueva 100 m. Los viajes de menos de 0.3 km se descartan.
- El recorrido válido vive dentro de un **corredor de 80 m** alrededor del trazo. Salir del corredor más de 10 min termina el viaje; la distancia desviada no cuenta como cumplimiento.
- El viaje termina al llegar a la terminal (con al menos 50 % del recorrido cubierto antes), por 30 min sin punto de control, por las 23:00, o por más de 20 min sin GPS. En rutas largas sin puntos intermedios el límite se amplía según la distancia (72–73 min en 325/327).
- El cumplimiento se evalúa por tramo: un tramo se cubre con cobertura ≥ 80 %, y un viaje cumple si se cubren 6 de 6 tramos (la ruta divide su trazo en 6 tramos).
- El sentido (ida/vuelta) se determina con el avance: sobre la misma calle solo cuenta el avance en el sentido de la ruta. Si una unidad toca varias rutas, gana la que cubrió más; si el empate es menor a 5 puntos, se usa la ruta del día.
- El horario y los parámetros viven en `viajes_parametros`, no en el código.
- **Modelos estadísticos** para tolerar el ruido del GPS: filtro de Kalman (velocidad constante), HMM + Viterbi (map matching), mezcla gaussiana EM para el reparto de tramos, y umbrales aprendidos (corredor media + 3σ, ruido σ, tiempo sin control p95×1.25, como máximo 120 min). Se recalculan 1 ruta por ciclo cada 24 h, con al menos 3 días de datos de 3 unidades y 200 lecturas.
- **Anomalías**: una observación se marca cuando su z robusto (mediana/MAD) contra los últimos 30 días de la misma franja es ≥ 3.5.
- Las banderas de modelos (`kalman`, `viterbi`, `umbrales_aprendidos`, `anomalia_z`) se guardan en `viajes_parametros` para poder apagar un modelo sin desplegar.
- La kilometraje se resume por unidad y día (`km_unidad_dia`) separando servicio, fuera de servicio (05–23 fuera de viaje) y fuera de horario.
- Los pasajeros por viaje salen de `ceiba_pasajeros`: se suman las aperturas con hora dentro del intervalo del viaje. No se guarda la pertenencia de cada pasajero al viaje.

## Alternativas consideradas

- Reglas fijas sin modelos: más simple, pero incapaz de separar ruido del GPS de un desvío real.
- Corredor pequeño (40–150 m): probado en los datos; el valor de partida es 80 m y los umbrales aprendidos lo ajustan por ruta.

## Consecuencias

- Cada viaje conserva su id al recalcularse; el recálculo corre cada 5 min y recalcula los últimos 7 días cuando cambia el trazo o los parámetros.
- Un viaje en desvío cuenta la distancia como parte del servicio, pero no como cumplimiento de la ruta.
- Si el GPS trae huecos, el cálculo usa el tiempo del hueco para no cerrar el viaje antes de tiempo.
- La rotación de rutas se calcula con los últimos 60 días; una ruta es "predecible" con media + CV ≤ 0.35, si no queda como informativa.

## Referencias

- `elena-pipeline/docs/viajes-como-funciona.md`.
- `src/elena/viajes.py` y `src/elena/viajes_modelos.py`.
- Chats de `elena-pipeline` (dic 2026) sobre viajes.$md$, 'active'),
	('runbook', 'ELENA · Despliegue y operación', $md$# Despliegue y operación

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
- Chats de `elena-pipeline` (nov–dic 2026) sobre despliegue y RDP.$md$, 'active'),
	('other', 'ELENA · Incidentes y lecciones aprendidas', $md$# Incidentes y lecciones aprendidas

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

- Chats de `elena-pipeline` (nov–dic 2026), bóveda `Cerebro ELENA` (Incidentes) y `elena-pipeline/docs/despliegue.md`.$md$, 'active'),
	('other', 'ELENA · Cálculo de combustible y eventos', $md$# Cálculo de combustible y eventos

## Ventanas de cálculo

- Las ventanas son de 5 min, ancladas a `2000-01-01 00:00 UTC`; se procesan con un desfase (lag) de 2 min, solape de 60 min y por bloques de 24 h.
- Sólo se usan muestras de IMEI de autobuses con `fuel_config.activo`.
- `fuel < 0` es inválido; `-4` significa sensor desconectado.

## Calidad del dato

- La distancia se valida con ignición, velocidad (umbral 10 km/h) y los odómetros (`odometro_viaje`, `odometro_total`).
- La calidad de una ventana es:
  - `descartada` por `sensor_desconectado` o `sin_lectura_sensor`;
  - `dudosa` por muestras insuficientes (menos de 10, o menos de 5), sin dato de inclinación, o ángulo fuera de rango;
  - `confiable` en el resto.
- Clasificación de muestras por prioridad: **súper** (quieto + ignición apagada + litros ≥ 60 s; hueco > 150 s; variación > 1.0 L); **confiable** (quieto + encendido); **común** (resto).
- Lectura preferente: el último súper; si no, la mediana de al menos 3 confiables; si no, la mediana de las comunes.
- Calibración: interpolación lineal entre puntos, con estados de borde `zona_baja`, `arriba_de_calibracion` y `sin_lectura`; requiere al menos 2 puntos.

## Reglas de la serie de litros

1. Si hay una lectura súper, se usa.
2. Si el sensor está desconectado, se estima.
3. Si está estacionado, arrastra o toma lectura.
4. Si está en marcha, se estima.
5. En el resto se usa la lectura.

- `salto_carga` exige que suba también `sensor_min`; si no, queda sin confirmar.
- El rendimiento reciente sólo se usa si no hay motivo de descarte, el error es ≤ 25 % y está dentro de ±30 % del valor por defecto; si no, se usa el default.
- Estimado = `litros_grafica_previo − km / rendimiento`.
- Constantes relevantes: `ODOMETRO_PARADO_M = 300`, `VELOCIDAD_QUIETO = 10`, `VENTANAS_TRANSICION = 2`, `VENTANAS_ARRANQUE = 3`, `SALTO_ESTACIONADO_L = 1.0`, `SALTO_CARGA_L = 5.0` (antes 8.0), `ERROR_MAX_RENDIMIENTO_PCT = 25`, margen ±30 %.

## Eventos de carga y extracción

- Se detectan por rachas de cambios en `litros_grafica` con umbral 5.0 L.
- En marcha sólo cuentan las subidas.
- Se descartan las rachas que empiezan en el primer par o en reconexión (+2 ventanas).
- El upsert es idempotente por `(autobús, fecha, evento)`.
- Hay dos fuentes de eventos: el job Python que escribe `fuel_events` (usado por notificaciones) y la API C# `/api/unidades/{id}/eventos`, que calcula al vuelo desde `gps_records` (no se guarda).

## Eventos de flota que alimenta el mismo motor

- **Contexto**: 12 h. Aplica a unidades con `fuel_config` activo y sensor, o sólo cámara.
- **Duplicados**: se queda la última versión.
- **Maniobras** (aceleración/frenado/giro AVL253): upsert; trigger en `sql/20`.
- **Ignición**: se tolera rebote de 40 s.
- **Ralentí**: umbral de velocidad 3.0/2.0 km/h y duración según `tipos_vehiculo` (30/20/10 min para pesada/personal/sedan, vigentes desde la migración `62`); hueco 30 min.
- **En movimiento / estacionado**: umbral 4.5 km/h; quieto 10 km/h; dos muestras seguidas; estacionado a los `max(1, ralenti_min/2)` min.
- **Puerta abierta** (EYE): `gps_records.puerta_cerrada`; evento de cerrada→abierta con duración.
- **Desconexión / reconexión**: a partir de `minutos_desconexion_sensor`.
- **Batería**: ver "ELENA · Batería y sistema de carga".

## Referencias

- `elena-pipeline/docs/calculo-combustible.md`, `docs/combustible-nivel.md`, `docs/api-encendido-estimado.md`, `docs/api-flota-angle.md`, `docs/api-odometros.md`.
- Chats de `elena-pipeline` (nov 2026) sobre el motor.$md$, 'active'),
	('other', 'ELENA · Batería y sistema de carga', $md$# Batería y sistema de carga

## Perfiles y configuraciones

- Catálogo de perfiles: `public.baterias` (74 filas).
- Overrides por unidad: `fuel_config.bateria_*_v`.
- `fuel_config._perfiles_default` se conserva sólo como respaldo.
- El perfil nominal de la unidad se guarda en `autobuses.bateria_tipo` (`12v`, `24v`, `otro`), con `bateria_voltaje_nominal`, y se copia a `sistema_voltaje` por trigger (migración `76` y `77`). Si está nulo, el job lo detecta por bandas antes de calcular.
- `fuel_config.tipo_bateria` (`ligero` / `pesado`) selecciona el perfil de carga (migración `82`).

## Umbrales vigentes

| Concepto | 12 V | 24 V |
| --- | --- | --- |
| Reposo mínimo (evento) | 12.0 V | 24.0 V |
| Carga — perfil ligero | 13.2–14.4 V | 27.0–28.8 V |
| Carga — perfil pesado | 13.6–14.8 V | 27.4–29.2 V |
| Banda de advertencia antigua | 11.0–13.2 V | 23.0–26.4 V |

- El umbral de reposo bajó de 12.2/24.4 V a 12.0/24.0 V el **2026-12-08**.
- Desde el **2026-12-12** hay un solo umbral de reposo y un solo evento de advertencia: se quitaron el evento prioritario y la banda de 24.0–24.5 V.
- Los eventos viejos no se borran solos; ver `fuel_events` con las reglas nuevas.

## Cómo se detecta

- Estacionamiento mínimo: 120 min; hueco permitido 15 min; se descartan 60 min del inicio.
- Mediana de 30 min con al menos 4 lecturas.
- Carga baja: 3 lecturas seguidas.
- Reposo: 5 min sostenidos (con hueco > 2 min).
- Se comparan 10 episodios comparables para clasificar caída y carga.

## Recalcular

```powershell
uv run elena-fuel bateria --recalcular --desde "2026-11-17"
```

- Usar `--recalcular` tras cambiar umbrales.
- Diagnóstico: revisar `fuel_config`, `fuel_bateria_reciente` y `fuel_events`.

## Caso conocido

Una unidad CORBER con perfil 24 V guardado que medía 12 V generó 39 eventos falsos. La causa fue el perfil nominal incorrecto; se corrigió con la detección por bandas. Revisar `sistema_voltaje`/`bateria_tipo` cuando un patrón de eventos no cuadre con el voltaje medido.

## Referencias

- `elena-pipeline/docs/bateria-umbrales.md`, `docs/bateria-front.md`, `docs/front-bateria-resumen.md`, `docs/api-bateria-express.md`.
- Chats de `elena-pipeline` y `elena` (nov–dic 2026).$md$, 'active'),
	('other', 'ELENA · Notificaciones y WhatsApp', $md$# Notificaciones y WhatsApp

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
- Chats de `elena-pipeline` (nov–dic 2026).$md$, 'active'),
	('other', 'ELENA · Geocercas inteligentes, rutas y puntos de control', $md$# Geocercas inteligentes, rutas y puntos de control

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
- Chats de `elena-pipeline` y `elena` (nov–dic 2026).$md$, 'active'),
	('other', 'ELENA · Viajes, cumplimiento y modelos de recorrido', $md$# Viajes, cumplimiento y modelos de recorrido

## Qué es un viaje

- Una unidad con ruta asignada recorre su ruta dentro del horario. El motor detecta inicio, recorrido, cumplimiento y fin a partir del GPS.
- Tramo: cada ruta se parte en 6 tramos. Un tramo se cubre con cobertura ≥ 80 % del trazo; un viaje cumple si se cubren 6 de 6.
- Terminal: el punto de orden 1 de la ruta. Llegar a la terminal con ≥ 50 % del recorrido previo cierra el viaje.
- Fin de viaje también por: 10 min fuera del corredor de 80 m, 30 min sin punto de control (ampliable según la distancia), 23:00 o más de 20 min sin GPS.
- Si una unidad toca varias rutas, gana la que más cubrió; si el empate es de menos de 5 puntos, se usa la ruta del día.
- El sentido (ida/vuelta) se decide por avance: sobre la misma calle sólo cuenta el avance en el sentido de la ruta.

## Modelos

- Filtro de Kalman (velocidad constante) sobre la posición.
- HMM + Viterbi para asignar cada punto al tramo.
- Mezcla gaussiana EM para el reparto de tramos.
- Umbrales aprendidos: corredor media + 3σ (40–150 m), ruido σ (8–50 m), tiempo sin control p95×1.25 (máximo 120 min). Se recalcula 1 ruta por ciclo cada 24 h con al menos 3 días de 3 unidades y 200 lecturas.
- Anomalías: z robusto (mediana/MAD) ≥ 3.5 contra los últimos 30 días en la misma franja.
- Banderas en `viajes_parametros`: `kalman`, `viterbi`, `umbrales_aprendidos`, `anomalia_z`.

## Kilometraje y pasajeros

- `km_unidad_dia` separa servicio, fuera de servicio (05–23 fuera de viaje) y fuera de horario.
- Pasajeros: se suman las aperturas de `ceiba_pasajeros` cuya hora cae dentro del intervalo del viaje; no se guarda la pertenencia por pasajero. Null no es 0.
- Un viaje en desvío (< 10 min) no termina; los km desviados cuentan como servicio, no como cumplimiento.

## Rotación de rutas

- Se calcula con los últimos 60 días.
- Una ruta es "predecible" si media + CV ≤ 0.35; si no, queda como informativa.
- La rotación se ve en `/viajes` y en la API `GET /api/admin/rutas/rotacion`.

## Reproceso

- El ciclo corre cada 5 min y recalcula viajes; conserva el id del viaje.
- Al cambiar trazo o parámetros se recalculan los últimos 7 días.
- Reproceso manual:

```powershell
uv run elena-fuel viajes --dias 30 --reiniciar
uv run elena-fuel viajes --dias 30 --reiniciar --dry-run
```

## Pantallas y API

- Frontend: `/viajes` (filtros por ruta, unidad y fechas; máximo 31 días o atajos Hoy/Ayer/7/30 días; filtros de cumplimiento y anomalías; indicadores; cumplimiento por tramo; km por unidad; export CSV; rotación) y `/viajes/{id}` (viajes del día, resultado, mapa, reproductor 10×–300×, línea de tiempo).
- Mapa: tramos en verde/ámbar/rojo, recorrido en azul, desvío en rojo punteado, puntos de control.
- API: `GET /api/admin/rutas/viajes`, `GET /api/admin/rutas/viajes/{id}`, `GET /api/admin/rutas/rotacion`, `POST /api/admin/rutas/{id}/duplicar`.
- Piezas: `src/elena/viajes.py`, `src/elena/viajes_modelos.py`, `src/elena/rutas_variantes.py`; tests en `tests/test_viajes*.py`.
- Migraciones: `sql/202612141600_viajes_v2.sql` y `sql/202612151000_viajes_modelos.sql`.

## Referencias

- `elena-pipeline/docs/viajes-como-funciona.md`, `docs/plan-viajes.md`.
- Chats de `elena-pipeline` y `elena` (dic 2026).$md$, 'active'),
	('other', 'ELENA · Sesiones, usuarios, roles y catálogo de flota', $md$# Sesiones, usuarios, roles y catálogo de flota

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

- Chats de `elena` y `elena-pipeline` (nov–dic 2026), sobre todo los de roles, licencias, sesiones y catálogo.$md$, 'active'),
	('other', 'ELENA · Frontend y estándares de interfaz', $md$# Frontend y estándares de interfaz

## Stack y arquitectura

- SvelteKit con Svelte 5 (runas), TypeScript, Tailwind CSS 4 y daisyUI 5; salida estática.
- Separación **modelo · controlador · vista**: el modelo no conoce Svelte ni la red; el controlador resuelve consultas/acciones; la vista sólo pinta y hace `bind:`. Los métodos que se pasan como prop deben ser campos flecha.
- Cliente API central con axios (`api` y `admin`) y encabezados `Authorization` + `X-Sesion-Id`. Las rutas de sesión están en `src/lib/api/sesiones.ts`.
- `auth` y alcance por rol/empresa/unidad resueltos en el controlador y en el API; el frontend no es la única barrera.
- Toda consulta lleva en su `queryKey` la firma del alcance para que un cambio de rol/empresa refresque los datos.

## Pantallas y módulos

- `/` dashboard: estado de flota, "Requiere atención", mapa, resumen del día y lista de unidades.
- `/autobuses` flota y catálogo; `/eventos` tabla de eventos; `/rutas` (renombrado "Rutas y recorridos") rutas, puntos de control, historial y recorridos con reproducción.
- `/viajes` y `/viajes/{id}` módulo de viajes.
- `/metricas` reportes de combustible, voltaje y rendimiento; `/geocercas`; `/usuarios`, `/empresas`, `/dispositivos`; `/notificaciones` (Mis notificaciones); `/configuracion`.
- `/mapas` y `/mapa-prueba` sólo en desarrollo.

## Estándares de UI

- **daisyUI primero**: componentes `btn`, `badge`, `card`, `modal`, `table`, `select`, `filter`, `menu`, `alert`, `skeleton`, `stat` y tema `fuel-light` / `fuel-dark`; colores por token, nunca hex suelto.
- **Modales** con `<dialog>` nativo; el foco se aplica una vez y no se pierde al escribir. Los campos de fecha/hora usan los componentes de DaisyUI; los selects múltiples, un multi-select con buscador.
- **Tablas**: encabezados fijos, paginación (10 filas en escritorio, 5 tarjetas en móvil), selección múltiple opcional, Estados vacíos con `skeleton`, texto de estados accesible y acciones con título.
- **Móvil**: tab bar con acción principal central, bottom sheets, FAB, modales con jerarquía invertida de botones (aplicar antes que cancelar), scroll horizontal de tablas y tarjetas colapsables.
- **Mapas**: satélite con calles (Esri) + OSM; marcador con flecha de rumbo; puntos de alerta con el icono y color de su tipo; el punto de la unidad va por encima de la ruta. En todas las reproducciones la vista satelital con calles es la vista por defecto.
- **Accesibilidad**: la paleta se ajustó a contraste WCAG 2.2 AA (rojo `A4031F`, azul `2A4494`/`4BC0D9`, verde/amarillo ajustados); textos con contraste, iconos no redundantes y estados que no dependen sólo del color.
- **Errores**: toasts globales y páginas de error amigables; no mostrar detalles internos de base de datos al usuario final.
- **Filtros**: barra única consistente, filtros de DaisyUI, etiquetas/chips removibles para filtros activos, "Limpiar filtros" y periodo global con rango de fechas unificado.

## Convenciones y deuda

- Claves de `{#each}` por `id`/`clave` único y no nulo; nunca por `imei` (puede ser nulo y romper la lista).
- No importar `#lib/api/*` directo en una vista; hacerlo en el controlador.
- Formato de números/fechas con los helpers de `src/lib/format.ts`.
- `npm run check` puede dar falsos errores por la configuración de TypeScript; usar `svelte-check` con `tsconfig.sveltecheck.json`.
- El build se publica aparte del ZIP de API. `web.config` conserva el rewrite de `/api` y `assets`; las rutas `/api/admin/*` y `/api/*` pueden apuntar a hosts distintos según el entorno.

## Referencias

- Chats de `elena` (nov–dic 2026), sobre todo la rama `frontend-bff-test`.
- `elena/docs/Arquitectura.md`, `Backend y API.md`, `Base de datos.md`, `Decisiones.md`, `Frontend.md`, `Pendientes.md`.$md$, 'active'),
	('other', 'ELENA · Chats revisados (índice de fuente)', $md$# Chats revisados

Estos documentos salieron de revisar los chats de los proyectos `elena` y `elena-pipeline`. Se extrajeron las sesiones de conversación locales (DeepSeek Harness y Claude Code), se filtraron a mensajes de usuario, respuestas finales y resúmenes de compactación, y se contrastaron con la documentación viva de `elena-pipeline/docs` y `elena/docs`.

## Sesiones revisadas

| Proyecto | Sesión | Fechas aproximadas | Tema principal |
| --- | --- | --- | --- |
| `elena` | `elena-dsh-ui` | 2026-11-10 → 2026-12-10 | Componentes Svelte, rediseño de dashboard, tablas, mapas, responsive, módulos administrativos |
| `elena` | `elena-dsh-code` | 2026-11-10 → 2026-12-14 | Análisis del código, refactor MVC, rendimiento y componentes |
| `elena` | `elena-claude-ui` | 2026-12-08 → 2026-12-11 | Auditoría de fuentes y UI Kit, documentación de componentes |
| `elena-pipeline` | `pipeline-dsh-main` | 2026-11-04 → 2026-12-14 | Backend completo: combustible, batería, notificaciones, geocercas, rutas, viajes y despliegue |
| `elena-pipeline` | `pipeline-dsh-short` | 2026-12-04 | Generador de rutas candidatas |
| `elena-pipeline` | `pipeline-claude-dec08` | 2026-12-12 → 2026-12-15 | Viajes v2, modelos, anomalías y avisos de "Requiere atención" |
| `elena-pipeline` | `pipeline-claude-dec12` | 2026-12-08 → 2026-12-15 | Configuración de umbrales, staging, geocercas por empresa, licencias, notificaciones |

## Temas que aparecen en los chats

- **Arquitectura y migración**: contar con API C# junto a Express, unificar repositorios y bases, despliegue por servidor (RDP/SSH).
- **Combustible y eventos**: sensor desconectado, ralentí, movimiento, estacionado, ignición, calidad de la señal.
- **Batería**: perfiles 12/24 V, umbrales, alternador, casos falsos.
- **Notificaciones**: WhatsApp (BuilderBot), destinos, suscripciones, horarios, pausa, grupos, plantillas.
- **Geocercas y rutas**: dibujar y editar geocercas en el mapa, sugerencias (DBSCAN + Kalman), empresas, "Casa Operador", "Patio Empresa", puntos de control.
- **Viajes**: corredor, tramos, sentido, modelos (Kalman, HMM/Viterbi, GMM, anomalías), pasajeros.
- **Sesiones y roles**: sesión única, dispositivo aprobador, roles, licencias y SIMs.
- **Frontend**: sistema de diseño daisyUI, accesibilidad, mapas, filtros, móvil.
- **Operación**: tareas programadas, despliegue, staging, respaldos, lecciones de incidentes.

## Método

1. Se leyeron las bitácoras completas de cada sesión (sólo texto humano/máquina; se descartaron llamadas de herramientas).
2. Se generaron resúmenes por sesión y se indexaron los mensajes del usuario para ubicar decisiones.
3. Se confirmaron los hechos actuales contra `elena-pipeline/README.md` y `elena-pipeline/docs/` (el estado de los chats puede quedar atrás de la última versión del código).
4. Las decisiones que en los chats aparecen como concluidas se documentaron en los ADR; las reglas vigentes, en los módulos; y los errores recurrientes, en incidentes.

> Nota: los archivos de extracción de chats viven en una carpeta temporal local que está en `.gitignore`; no se suben al repositorio. Lo que queda versionado en KanBea es la síntesis de arriba.$md$, 'active'),
	('other', 'ELENA · Paradas automáticas: cómo se generan', $md$# Paradas automáticas: cómo se generan

Las paradas automáticas se crean **solo cuando el sistema sugiere una ruta nueva**, con el comando `sugerir-rutas` (`src/elena/rutas_candidatas.py`). Después de eso no cambian solas.

## Las seis etapas

### 1. Partir el GPS en viajes

Toma el GPS de cada unidad de los últimos 60 días y lo parte en viajes. Un viaje termina cuando pasa una de estas tres cosas:

- La unidad se queda quieta 8 minutos o más en una base (casa del operador, patio o base).
- La unidad se queda quieta 45 minutos o más en cualquier lugar.
- El GPS deja de mandar datos más de 20 minutos.

### 2. Juntar viajes parecidos

Compara la forma de cada viaje con los demás. Si al menos 3 viajes hacen el mismo recorrido (con 150 m de tolerancia), forman una ruta. El viaje que más se parece a todos los demás da el trazo de la ruta.

### 3. Buscar detenciones en cada viaje

Dentro de cada viaje, una **detención** es un momento en que la unidad cumple las tres condiciones:

- va a 3 km/h o menos,
- se queda dentro de un círculo de 60 m,
- durante 30 segundos o más.

### 4. Ubicar cada detención sobre el trazo

Cada detención se coloca sobre el trazo de la ruta. Se descarta en dos casos:

- Si quedó a más de 60 m del trazo, a un lado de la calle.
- Si está a menos de 150 m del inicio o del fin, porque esa es la terminal.

### 5. Votación

Junta las detenciones que caen en el mismo tramo de calle (a menos de 80 m una de otra). Ese grupo se vuelve **parada** solo si aparece en **la mitad o más de los viajes** de la ruta.

- Ejemplo: la ruta tiene 20 viajes y en 12 la unidad se detuvo en el mismo lugar. Eso es 60 %, así que se vuelve parada.
- Si se detuvo ahí solo en 8 viajes (40 %), no se vuelve parada.

### 6. Ponerle nombre

- Si la parada cae dentro de una geocerca activa, toma el nombre de la geocerca y queda ligada a ella. Así se ligaron Pascola y Waldos.
- Si no, busca la calle o la colonia en el mapa y la nombra "Parada - Avenida Miguel Alemán". Si el nombre ya se usa en la ruta, le agrega un número ("… 2").
- Las terminales se llaman "Inicio - …", "Fin - …" o "Terminal - …".

## Radios de cada punto de control

- Paradas intermedias: radio de 80 m.
- Terminales: radio de 150 m.

## Por qué muchas paradas automáticas no son paradas reales

El algoritmo **no sabe por qué** se detuvo la unidad. Solo sabe que se detuvo 30 segundos o más en el mismo lugar en la mitad de los viajes. Por eso una parada automática puede ser:

- una parada real de pasaje,
- un semáforo donde siempre toca rojo,
- un tope o un cruce donde siempre hay tráfico.

Las paradas automáticas son lugares donde la unidad se detiene seguido, no lugares que alguien definió. Por eso tiene sentido ocultarlas del reporte si nadie las aprobó.

## Criterio de visibilidad

Una parada automática que nadie aprobó se oculta del reporte. La excepción son las paradas automáticas que caen dentro de una **geocerca hecha por una persona**: quedan ligadas a ella y sí se muestran.

Por ejemplo, Pascola en la ruta 325: el sistema creó la parada, pero dentro de la geocerca Pascola que hizo una persona. Con la regla acordada esa parada sí se muestra, porque el lugar lo definió una persona y el sistema solo lo reconoció en la ruta.

## Valores en el código

- Periodo analizado: 60 días (`dias=60`).
- Viajes mínimos para formar una ruta: 3 (`min_viajes=3`).
- Tolerancia de forma entre viajes: 150 m (`TOLERANCIA_FORMA_M`).
- Fin de viaje: 8 min en base (`PARADA_TERMINAL_MIN`), 45 min en cualquier lugar (`CORTE_LARGO_MIN`), 20 min sin GPS (`GAP_MAX_MIN`).
- Detención: velocidad ≤ 3 km/h (`VELOCIDAD_PARADA_KMH`), radio 60 m (`RADIO_DETECCION_PARADA_M`), duración ≥ 30 s (`MIN_DURACION_PARADA_MIN`).
- Descarte: más de 60 m del trazo (`MAX_LATERAL_PARADA_M`) o a menos de 150 m de un extremo (`RADIO_TERMINAL_M`).
- Agrupación de detenciones: 80 m (`RADIO_PARADA_M`).
- Soporte mínimo: 50 % de los viajes (`SOPORTE_PARADA`).
- Radio del punto de control: 80 m en paradas intermedias y 150 m en terminales (`RADIO_PARADA_M`, `RADIO_TERMINAL_M`).

## Referencias

- `elena-pipeline/src/elena/rutas_candidatas.py` y el comando `elena-fuel sugerir-rutas` (`src/elena/cli_fuel.py`).
- `ELENA · Geocercas inteligentes, rutas y puntos de control`.
- `ELENA · Viajes`.
- Chats de `elena` y `elena-pipeline` (diciembre 2026).$md$, 'active'),
	('other', 'ELENA · Rutas en el inicio: chips y trazo en el mapa', $md$# Rutas en el inicio: chips y trazo en el mapa

## Endpoint de chips por ruta

- `GET /api/admin/rutas/chips` (commit `7670a92`): lista las rutas activas de la empresa de la sesión con sus unidades. Lo puede leer cualquier rol de la empresa (no exige administrador).
- Alcance: la empresa sale del token. Solo quien gestiona todas las empresas puede pedir otra con `?idempresa=N`.
- Cada ruta de la respuesta (`RutaChipDto`) trae `id`, `nombre`, `unidades` (idautobus asignados, sin repetir) y `geometria`: el trazo en GeoJSON (LineString), o `null` si no tiene. El trazo se añadió en `37b3e19`.
- Solo devuelve rutas con `activo = true` y `estado = 'activa'`. No expone paradas ni datos de administración.

## Chips en el Inicio

- En el Inicio (`/`), los roles `usuario` y `admin` de empresa ven chips por ruta de su empresa; superadmin y administración interna siguen viendo chips por ciudad. (Commits frontend `6511d76` y `084e6dd`.)
- Hay un chip por ruta activa y, si hay unidades visibles sin ruta asignada, también un chip `Sin ruta`. Cada chip cuenta solo las unidades visibles para la persona.
- El listado llega de `src/lib/api/rutas.ts` → `listarRutasChips()`, que llama a `/rutas/chips`. Antes se usaba el listado de administración, que al rol `usuario` le respondía 403 y por eso los chips caían a ciudades.
- El encabezado dice "Rutas de tu empresa" cuando hay chips de ruta; si no, usa el encabezado de zonas por ciudad ("Zonas de tu flota").

## Trazo en el mapa de la flota

- Al elegir un chip de ruta, el mapa de la flota pinta el trazo de esa ruta **debajo de las unidades**: una cinta blanca (9 px) con la línea violeta `#7C3AED` (5 px) encima, con el nombre de la ruta como tooltip.
- El trazo va en su propia capa (`ruta-elegida`, z-index 350) para no tapar los marcadores; al elegirla, el mapa se encuadra al trazo.
- El chip `Sin ruta` no pinta trazo, y una ruta sin geometría tampoco. (Commit frontend `020421f`: `GpsMap.svelte`, `dashboard.svelte.ts` y `+page.svelte`.)

## Referencias

- Backend: `admin/Admin.Api/Controllers/RutasController.cs`, `admin/Admin.Application/Rutas.cs` (`ChipsAsync`), `admin/Admin.Application/Dtos.cs` (`RutaChipDto`), `admin/Admin.Infrastructure/RutaRepository.cs` (`UnidadesDeRutasAsync`).
- Frontend: `src/lib/api/rutas.ts`, `src/lib/control/dashboard.svelte.ts`, `src/routes/(app)/+page.svelte`, `src/lib/components/maps/GpsMap.svelte`.
- Documentos relacionados: `ELENA · Geocercas inteligentes, rutas y puntos de control`, `ELENA · Frontend y estándares de interfaz`.$md$, 'active'),
	('other', 'ELENA · Geocercas como puntos de control de las rutas', $md$# Geocercas como puntos de control de las rutas

## Comando `ligar-geocercas-rutas`

```powershell
uv run elena-fuel ligar-geocercas-rutas
uv run elena-fuel ligar-geocercas-rutas --empresa 1
uv run elena-fuel ligar-geocercas-rutas --ruta 325 --aplicar
```

- Código: `src/elena/rutas_geocercas.py`; commit `6e2c828`.
- Sin `--aplicar` solo muestra el plan: no escribe nada en la base.
- Recorre las rutas activas que tienen trazo y les liga como puntos de control las geocercas **de su misma empresa** que están activas y que definió o aprobó una persona (`tipo = 'manual'` o con `revisado_por`).
- Por cada ruta y geocerca en la que entra su trazo:
  - Si la ruta ya tiene una parada ligada a esa geocerca, no la toca.
  - Si hay una parada sin geocerca, o ligada a una geocerca de otra empresa, con su centro dentro de la geocerca, liga esa parada (toma el nombre de la geocerca) y no duplica el punto.
  - Si no, agrega una parada nueva en el lugar que le toca a lo largo del trazo (la primera vez que entra) y recorre un lugar las paradas que siguen.
- Para ubicar la entrada, el trazo se muestrea cada 10 m. El orden de las paradas se respeta con el avance sobre el trazo.
- Una geocerca convertida en parada: el círculo usa su centro y su radio; el polígono usa el promedio de sus vértices y el radio máximo. El radio se limita a 20–5000 m.
- Se corre a mano cuando se crean geocercas o rutas nuevas. Al cambiar las paradas cambia la firma de la ruta y el ciclo de 5 minutos recalcula `ruta_pasos`.
- La documentación de ELENA (`docs/geocercas.md`) describe el mismo procedimiento.

## Ley California en la Línea 10

- Migración `202612161600_ruta_paradas_ley_california.sql`: deja la geocerca "Ley California" como punto de control de las cuatro rutas de la Línea 10. Cada empresa usa su geocerca:
  - TRANSEI (5): geocerca 73 → rutas 325 "Línea 10 California" y 335 "Línea 10 Miguel Alemán".
  - TROBSA (6): geocerca 110 → rutas 336 "Línea 10 California" y 327 "Línea 10 Miguel Alemán".
- La parada se inserta en el orden que le toca a lo largo del trazo (km ~19–20 de un circuito de ~39 km). Es idempotente: si la ruta ya tiene una parada ligada a esa geocerca, no hace nada. Valida que la geocerca sea "Ley California" de la misma empresa y falla sin aplicar nada si la parada de referencia ya no existe.
- Migración `202612171000_ruta_paradas_ley_california_orden.sql`: corrige el orden en las rutas 325 y 336. "Ley California" (km ~19.4) va **antes** de "Parada - Avenida Miguel Alemán 2" (km ~32); la migración intercambia las posiciones solo si siguen en ese orden; si no, no hace nada.

## Referencias

- `elena-pipeline/docs/geocercas.md`, `docs/viajes-como-funciona.md`.
- `elena-pipeline/src/elena/cli_fuel.py` (comando `ligar-geocercas-rutas`), `src/elena/rutas_geocercas.py`, pruebas en `tests/test_rutas_geocercas.py`.
- Migraciones: `sql/202612161600_ruta_paradas_ley_california.sql`, `sql/202612171000_ruta_paradas_ley_california_orden.sql`.
- Documentos relacionados: `ELENA · Geocercas inteligentes, rutas y puntos de control`, `ELENA · Viajes`.$md$, 'active'),
	('other', 'ELENA · Viajes: una unidad solo cuenta en rutas de su empresa', $md$# Viajes: una unidad solo cuenta en rutas de su empresa

## Regla

- Una unidad cuenta (viajes, pasos por puntos de control y rotación) **solo en las rutas de su misma empresa**, aunque esté asignada a una ruta de otra empresa. Si el mismo servicio existe en dos empresas (la Línea 10 en TRANSEI y en TROBSA), cada unidad usa las rutas de la suya. (Commit `0f9dca2`.)

## Cambios de código

- `src/elena/ruta_pasos.py`: `_leer_asignaciones` une `autobuses` con `b.idempresa = r.idempresa` al leer las asignaciones.
- `src/elena/viajes.py`:
  - `actualizar_rotacion` solo toma asignaciones de rutas de la empresa de la unidad.
  - `_grupos_variantes` lee `idempresa` y llama a `grupos_de_variantes(notas, activas, empresas)`.
  - `_ruta_previa` busca el último viaje claro de la unidad, dentro de sus rutas actuales y de los 7 días anteriores, para usarlo como ruta del día mientras el día actual todavía no tenga viajes claros.
- `src/elena/viajes_modelos.py`: `grupos_de_variantes(notas, activas, empresas=None)` ahora:
  - incluye las copias de una ruta (`nota_revision.duplicada_de`) en el grupo de su original;
  - parte cada grupo por empresa. Sin `empresas` devuelve el grupo completo (compatibilidad).
- Migración `202612171100_ruta_unidades_misma_empresa.sql`: borra las asignaciones automáticas (`origen = 'historica'`) de unidades a rutas de otra empresa; las asignaciones manuales no se tocan. Es idempotente.

## Viaje claro y viaje dudoso

- Un viaje **claro** gana por 5 puntos o más (`MARGEN_RUTA_PCT`) y ya recorrió el 50 % o más de la ruta (`avance_min_pct`).
- Un viaje es **dudoso** si su ruta ganó por menos de 5 puntos, o si todavía no recorre el 50 % de la ruta: al inicio de la vuelta solo ha pasado por la parte que comparten las variantes (en la Línea 10, los primeros ~8 km).
- Un viaje dudoso toma la ruta que la unidad hizo ese día (la de la mayoría de sus viajes claros) y queda marcado como "ruta del día". Si ese día aún no tiene viajes claros (la primera vuelta), toma la ruta de su último viaje claro de los 7 días anteriores.
- Ejemplos de rotación actual: TRANSEI rota entre la 325 (California) y la 335 (Miguel Alemán); TROBSA entre la 336 (California) y la 327 (Miguel Alemán).
- Pruebas nuevas en `tests/test_viajes_modelos.py`: variantes con copias partidas por empresa e inicio de vuelta con ruta previa.

## Referencias

- `elena-pipeline/docs/viajes-como-funciona.md` (sección 3.4).
- `elena-pipeline/src/elena/viajes.py`, `src/elena/viajes_modelos.py`, `src/elena/ruta_pasos.py`.
- Migración `sql/202612171100_ruta_unidades_misma_empresa.sql`.
- Documentos relacionados: `ELENA · Viajes, cumplimiento y modelos de recorrido`, `ELENA · Geocercas inteligentes, rutas y puntos de control`.$md$, 'active'),
	('other', 'ELENA · Notificaciones: BuilderBot sin respuesta no se reintenta', $md$# Notificaciones: BuilderBot sin respuesta no se reintenta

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
- Documento relacionado: `ELENA · Notificaciones y WhatsApp`.$md$, 'active'),
	('other', 'ELENA · Pasos por puntos de control sin duplicados entre variantes', $md$# Pasos por puntos de control sin duplicados entre variantes

## El problema

- La tabla `ruta_pasos` guarda, por cada ruta y cada unidad asignada a ella, toda visita a una parada de esa ruta, **sin mirar qué ruta iba haciendo la unidad**.
- Una unidad que rota entre dos variantes (Línea 10 California y Línea 10 Miguel Alemán) está asignada a las dos. Las paradas que comparten (Miravalle, Puente Villa Bonita, …) quedaban **dos veces** en el reporte: una por cada variante.

## La solución: vista `ruta_pasos_reporte`

- Migración `202612171200_ruta_pasos_reporte.sql` (commit `aee5463`): crea la vista `public.ruta_pasos_reporte` sobre `ruta_pasos`. Solo crea la vista; es idempotente.
- La vista deja cada paso en la ruta que la unidad iba haciendo, según los viajes (motor v2):
  1. **Dentro de un viaje**: el paso aparece solo en la ruta de ese viaje.
  2. **Fuera de todo viaje** (traslado a la terminal, regreso a la base): aparece en la ruta del día de la unidad, la de más km en servicio ese día (hora de Hermosillo).
  3. **Sin ningún viaje ese día**: no hay con qué decidir y se deja en todas sus rutas.
- Se calcula al consultar: si la ruta de un viaje cambia (por ejemplo, un viaje en curso dudoso que se vuelve claro), el reporte cambia con él. `ruta_pasos` no cambia.
- Referencias de tiempo: un viaje cubre un paso si `inicio ≤ entrada` y `inicio > entrada − 12 h`; un viaje en curso cuenta hasta `now()`.
- Requisitos: migraciones `202612101200` (`ruta_pasos`) y `202612141600` (viajes v2).

## Uso en el API

- Las consultas de `RutaRepository.cs` leen `public.ruta_pasos_reporte` en lugar de `public.ruta_pasos` para el listado de pasos, los tiempos entre pasos, el resumen por parada y las estadísticas de permanencia.
- El comentario de `PasoDto` quedó actualizado: los pasos vienen de la vista y cada uno aparece solo en la ruta del viaje en que ocurrió.

## Referencias

- `elena-pipeline/sql/202612171200_ruta_pasos_reporte.sql`.
- `elena-pipeline/admin/Admin.Infrastructure/RutaRepository.cs`, `admin/Admin.Application/Dtos.cs`.
- Documentos relacionados: `ELENA · Viajes: una unidad solo cuenta en rutas de su empresa`, `ELENA · Geocercas como puntos de control de las rutas`.$md$, 'active')
) as v(type, title, body_md, status)
where not exists (
	select 1 from public.documents d where d.title = v.title
);

commit;

-- Verificación rápida:
-- select count(*) as documentos_elena from public.documents where title like 'ELENA%';
-- select code, type, title, status, updated_at
-- from public.documents where title like 'ELENA%' order by code;
