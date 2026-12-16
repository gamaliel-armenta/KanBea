---
title: "ELENA · Visión general y arquitectura"
type: other
status: active
---

# Visión general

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
- Incidentes operativos: "ELENA · Incidentes y lecciones aprendidas".
