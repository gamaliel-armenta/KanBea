---
title: "ELENA · Chats revisados (índice de fuente)"
type: other
status: active
---

# Chats revisados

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

> Nota: los archivos de extracción de chats viven en una carpeta temporal local que está en `.gitignore`; no se suben al repositorio. Lo que queda versionado en KanBea es la síntesis de arriba.
