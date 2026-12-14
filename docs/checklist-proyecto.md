# Checklist de cierre · Módulos de proyecto, navbar y rediseño

Fecha de referencia: 2026-12-14. Los puntos marcados se verificaron en local/Supabase real; los pendientes requieren una sesión con los roles actuales, un ancho móvil o despliegue.

## 1. Migraciones y datos

- [x] `20261214000900_project_modules.sql` aplicada en Supabase.
- [x] `20261214001000_project_module_hardening.sql` aplicada en Supabase.
- [x] `20261214001100_developer_role_and_cleanup.sql` aplicada: retira `progress_reports` e `incidents`, agrega `desarrollador` y actualiza RLS.
- [x] `profiles_role_chk` acepta `lead`, `practicante`, `desarrollador` y `patron`.
- [x] RLS revisada con psql: 28 políticas actualizadas con `desarrollador`; ya no existen políticas de reportes/incidencias.
- [x] Secuencias `HU-`, `RSK-`, `DEC-` asignan códigos en altas nuevas.
- [ ] Verificar con una cuenta `patron` real que solo lee.

## 2. Navegación y rediseño

- [x] La sidebar se reemplazó por `Navbar.svelte` con fondo primario (`#31081F`).
- [x] En escritorio se ven Tablero, Revisiones, Documentación, Proyecto y Equipo.
- [x] El menú Proyecto lleva a Requisitos, Riesgos, Decisiones y Guía.
- [x] Los tabs de proyecto son enlaces reales y marcan el activo (`aria-selected`).
- [x] El menú Equipo conserva Métricas, Acuerdos y Feedback SBI.
- [x] La cuenta y el cierre de sesión siguen disponibles.
- [x] El tablero permite “Todas en fila” (scroll horizontal) y “En bloques” (wrap) con las 6 columnas en orden.
- [x] Tooltips en navbar, secciones, encabezados y módulos.
- [x] Mascota Flo visible en login, cabeceras, guía y estados vacíos.
- [ ] Revisar el menú móvil en un ancho de 390–430 px.

## 3. Módulos

- [x] Requisitos: alta, listado, edición, eliminación y búsqueda.
- [x] Riesgos: magnitud y prioridad calculadas visibles; mitigación obligatoria.
- [x] Decisiones: contexto, alternativas, decisión, consecuencias y fecha.
- [x] Guía de módulos: explica Requisitos, Riesgos y Decisiones y su conexión con tablero, revisiones y documentación.
- [x] Reportes de avance e incidencias retirados de UI, rutas, servidor, tipos y migración.
- [ ] Validación de campos obligatorios y errores amables en todos los módulos.

## 4. Roles y usuario

- [x] `types.ts` y `roles.ts` reconocen `lead`, `desarrollador`, `practicante` (compatibilidad) y `patron`.
- [x] Backend `TaskService` y `MetricsRepository` aceptan `desarrollador` con WIP 1 (lead 2).
- [x] `leadfrontend@flowdesk.local` mantiene rol `lead`.
- [x] `leadbackend@flowdesk.local` se renombró a “Desarrollador” y tiene rol `desarrollador`.
- [x] `armentaperezgamaliel@gmail.com` se cambió a rol `lead` para que el usuario conserve el lead.
- [ ] Definir si se crea una cuenta auth nueva para el desarrollador (correo y nombre) o se mantiene la cuenta renombrada.
- [ ] Probar login y acciones de escritura con la cuenta `desarrollador`.

## 5. Integración y calidad

- [x] `npm run check`: 0 errores (14 warnings preexistentes de estado local).
- [x] `npm run build`: correcto con `@sveltejs/adapter-cloudflare`.
- [x] `dotnet build -c Release`: 0 errores, 0 advertencias.
- [x] Altas/bajas PostgREST en las tablas de proyecto probadas con JWT real (201/204).
- [x] Alta de requisito desde la UI probada y registro de prueba eliminado.
- [x] Capturas locales: `rework-login.png`, `rework-requirements.png`, `rework-guide.png`, `rework-board.png`.
- [ ] Realtime de estos módulos: no publicados en `supabase_realtime`; recarga manual o `invalidar` tras guardar.

## 6. Pendientes conocidos

- [ ] Rotar la contraseña de Postgres y la secret key expuestas durante el desarrollo.
- [ ] Historial de versiones por fila y adjuntos (fuera de alcance de esta iteración).
- [ ] Sincronización automática con tareas desde requisitos/riesgos (hoy el enlace es manual).
