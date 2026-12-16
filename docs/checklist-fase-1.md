# Checklist de cierre · FASE 1 (Kanban funcional)

Los checks marcados `[x]` se verificaron en local; la integración con Supabase se probó parcialmente (migraciones 0001–0006, login, tablero y módulos). No sustituyen la prueba completa de RLS, Realtime y despliegue.

## 1. Base de datos

- [ ] `20261212000400_tasks_evidence.sql` aplicada: existe `tasks.evidence`.
- [ ] `20261212000500_tasks_backend_only.sql` aplicada.
- [ ] `20261212000600_kinds_reviews_docs.sql` aplicada (IDs, revisiones y documentos).
- [ ] `authenticated` puede `select` de `tasks` pero recibe `permission denied` en `insert/update/delete` (probar con PostgREST o `set role authenticated`).
- [ ] `service_role` conserva `select/insert/update/delete` y uso de `task_code_seq`.
- [ ] `tasks_before_update` sigue rellenando `moved_at`, `started_at`, `blocked_since` y `done_at`.
- [ ] `done` acepta `pr_url` **o** `evidence`; rechaza ambos vacíos.
- [ ] `blocked` rechaza motivo vacío.

## 2. Backend

- [ ] `dotnet build -c Release` en 0 errores.
- [ ] `GET /health` responde 200 con `db: up`.
- [ ] `GET /api/me` devuelve el perfil con el access token del lead validado por JWKS (`Supabase__JwtMode=jwks`, sin `JwtSecret`).
- [ ] `GET /api/tasks` devuelve las tareas con `evidence`.
- [ ] `POST /api/tasks` crea en `backlog` y devuelve el prefijo del `kind` (`FT-/BK-/BUG-/DOC-...`).
- [ ] `PUT /api/tasks/{id}` edita título, dueño, tamaño, fecha y evidencia.
- [ ] `POST /api/tasks/{id}/transition` a `in_progress` sin dueño → 422.
- [ ] La tercera tarea `in_progress` del lead → 409.
- [ ] La segunda tarea `in_progress` del desarrollador → 409.
- [ ] `blocked` sin `blockedReason` → 422.
- [ ] `done` sin `pr_url` ni `evidence` → 422.
- [ ] `POST /api/tasks/{id}/archive` archiva y oculta del tablero.
- [ ] Archivar funciona para lead y desarrollador; si el equipo decide restringirlo al lead, se anota como cambio de `TaskService`.

## 3. Frontend

- [ ] `npm run check` en 0 errores/0 warnings.
- [ ] `npm run build` correcto con `adapter-netlify`.
- [ ] `.env` usa `PUBLIC_SUPABASE_PUBLISHABLE_KEY` (`sb_publishable_...`) y el login magic link funciona; el bundle no incluye `sb_secret_...`.
- [ ] La aplicación carga con DaisyUI y el tema `flowdesk` (primario `#31081F`, secundario `#6B0F1A`).
- [ ] El tablero muestra 7 columnas: Pendiente, Bandeja, Listo, En curso, Bloqueado, En revisión, Hecho.
- [ ] Los filtros por dueño, tamaño y estado funcionan.
- [ ] "Nueva tarea" abre un diálogo, valida título/descripción y crea.
- [ ] Hacer clic en una tarjeta abre el detalle con criterios, dueño, tamaño, fecha, PR, evidencia y motivo.
- [ ] Editar y guardar una tarea refresca el tablero.
- [ ] Añadir/marcar/quitar criterios (lead) persiste.
- [ ] Archivar pide confirmación y quita la tarjeta del tablero.
- [ ] Drag & drop entre columnas actualiza el estado.
- [ ] Al soltar en `Bloqueado` se pide el motivo (o el backend lo rechaza y se muestra el aviso).
- [ ] Al soltar en `Hecho` sin evidencia se muestra el aviso de 422.
- [ ] Los indicadores WIP muestran `x/2` para lead, `x/1` para desarrollador y `x/3` total.
- [ ] El aviso de WIP excedido aparece cuando corresponde.
- [ ] Realtime: con dos sesiones, mover una tarjeta en una se refleja en la otra.

## 4. Accesibilidad y sensorial

- [ ] Se puede recorrer el tablero con Tab; foco visible en tarjetas, botones y campos.
- [ ] Enter/Espacio abre el detalle de una tarjeta.
- [ ] Escape cierra el diálogo.
- [ ] Los diálogos atrapan el foco y lo devuelven al abrir/cerrar (comportamiento nativo de `<dialog>`).
- [ ] No hay animaciones bruscas; `prefers-reduced-motion` desactiva transiciones.
- [ ] Contraste AA en texto y botones.
- [ ] Los mensajes de error son texto, no solo color.

## 5. Seguridad

- [ ] El bundle del frontend no contiene `sb_secret_...`, `service_role`, `JWT_SECRET` ni la contraseña del seed.
- [ ] CORS solo acepta el origen del frontend.
- [ ] Un usuario `desarrollador` no puede cambiar su rol.
- [ ] Un usuario `patron` no puede leer `tasks` directo ni `feedback`.
- [ ] Un usuario no participante no puede leer feedback ajeno.
- [ ] `POST /api/tasks` sin `Authorization` → 401.
- [ ] `POST /api/tasks` con JWT de `patron` → 403.

## 6. Documentación

- [ ] README actualizado a FASE 1 (estado, migraciones, comandos).
- [ ] `docs/rls-policies.md` describe la migración 0005 y `evidence`.
- [ ] `docs/decisiones-arquitectura.md` refleja WIP 2+1, DaisyUI, DnD propio y validación por JWKS.
- [ ] README explica publishable key y signing keys asimétricas para proyectos nuevos.
- [ ] Este checklist se ejecutó y se anotaron las desviaciones.

## 7. Rediseño visual DaisyUI

- [x] `daisyui@5.8.3` instalado y fijado; `fluentui-svelte` retirado.
- [x] Tema `flowdesk` con primario `#31081F`, secundario `#6B0F1A` y semánticos apagados.
- [x] Login, shell, tablero, tarjetas y diálogos migrados a DaisyUI.
- [x] Stagger, `fade-in`, `scale-in` y hover con `ease-in-out`; `prefers-reduced-motion` respetado.
- [x] Capturas en `docs/screenshots/` y referenciadas en el README.
- [x] `npm run check` en 0/0 y `npm run build` correcto.
- [ ] Revisar contraste AA con el navegador y en 1366/1440 px antes de desplegar.

## 8. Criterio de cierre

La fase se considera cerrada cuando los puntos 1–5 están verificados en un Supabase real y el tablero se puede usar durante una semana sin intervención manual. Si algo falla, se registra como deuda en `docs/decisiones-arquitectura.md` §16 y no se pasa a FASE 2.

## 8. Login por contraseña (solo desarrollo)

- [ ] `frontend/.env` tiene `PASSWORD_LOGIN=true` (o no la define) y Vite se reinició.
- [ ] En Supabase Auth existe un usuario con correo confirmado y contraseña asignada.
- [ ] `/login` muestra **Usar contraseña (solo desarrollo)**.
- [ ] Login correcto redirige a `/board` y crea la cookie de sesión.
- [ ] Login incorrecto muestra un error genérico, sin revelar si el correo existe.
- [ ] Un build de producción (`npm run build`) no muestra el formulario ni acepta `?/password`.
- [ ] `.env.example` no contiene secretos reales y las credenciales expuestas fueron rotadas.
## 10. Revisiones por par

- [ ] `/reviews` muestra pendientes, cambios pedidos y aprobadas.
- [ ] Crear una revisión pide tarea, tipo, artefacto, complejidad y checklist; el código `RXP-00N` se genera.
- [ ] El detalle permite marcar cada punto `SI`/`NO`/`NA`, dejar observación y guardar.
- [ ] `Aceptar` deja `approved` + `accepted`; `Rechazar` deja `changes_requested` + `rejected`.
- [ ] Los filtros por estado, tipo y resultado funcionan.
- [ ] Las plantillas cubren 8 tipos (CRN, HU, ECU, MCU, casos de prueba, prototipo, EIU y checklist técnico) y el CRN incluye 8 puntos de reglas de negocio.

## 11. Documentación

- [ ] `/docs` lista documentos, busca por título/cuerpo y filtra por tipo/estado.
- [ ] Crear un ADR, un runbook y un riesgo con sus plantillas; el código `DOC-00N` se genera.
- [ ] La vista previa Markdown no interpreta HTML crudo.
- [ ] Editar/archivar un documento se refleja al volver al listado.
- [ ] Los tipos `charter`, `decision` y `risk` son visibles para el patrón; el resto no.

## 12. Códigos por tipo

- [ ] Una tarjeta `frontend` recibe `FT-00N`; `backend` `BK-00N`; `bug` `BUG-00N`.
- [ ] `docs` recibe `DOC-00N`; `ops` `OPS-00N`; `qa` `QA-00N`; `ux` `UX-00N`; `security` `SEC-00N`; `data` `DATA-00N`.
- [ ] Las revisiones usan `RXP-00N` y los documentos `DOC-00N`.
- [ ] La migración 0006 recodificó las tarjetas viejas sin romper enlaces.
