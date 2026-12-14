# Checklist de cierre · FASE 4 y FASE 5

Marca cada punto solo cuando lo hayas comprobado con la app real. Los puntos `[x]` se verificaron el 12/12/2026 en local + Supabase; los `[ ]` quedan para la prueba con los roles actuales (`lead`, `desarrollador`, `practicante` histórico y `patron`).

## 1. Migraciones y datos

- [x] `20261212000700_agreements_archive.sql` aplicada: `agreements.archived_at` + índice parcial.
- [x] `20261212000800_feedback_team_only.sql` aplicada: feedback solo equipo interno; `20261214001100` añade `desarrollador`.
- [x] `agreements` mantiene `created_by` con `default auth.uid()`.
- [x] `feedback` mantiene `from_id` con `default auth.uid()` y no se puede reasignar.
- [ ] Repetir 0001–0008 en un proyecto Supabase limpio y confirmar que no hay errores de orden.

## 2. Backend de métricas

- [x] `GET /api/metrics` exige JWT y responde 200 con un token real.
- [x] Devuelve throughput semanal (8 semanas), cycle time promedio/mediana, bloqueos y SLA de revisiones.
- [x] Cachea 5 minutos (`IMemoryCache`).
- [x] La vista `patron` omite `blockedTasks`, `wipByOwner` y el detalle de tareas.
- [x] `GET /api/metrics/export.csv` existe y exige rol `lead`.
- [x] `dotnet build -c Release` en 0 errores / 0 warnings.
- [ ] Probar `/api/metrics` con una cuenta `patron` real (no solo por código).
- [ ] Verificar que el CSV no incluye feedback ni datos privados.

## 3. Métricas en la UI

- [x] Ruta `/metrics` con 4 tarjetas y 1 gráfica.
- [x] La gráfica pinta barras visibles (altura en píxeles) y etiquetas de semana.
- [x] Estados de carga con skeletons y error con reintento.
- [x] El botón de exportación solo se muestra a `lead`.
- [x] La página responde con datos reales de Supabase.
- [ ] Revisar contraste y foco de teclado en la gráfica y tarjetas.
- [ ] Confirmar que la vista del patrón no muestra nombres ni tareas individuales.

## 4. Acuerdos

- [x] Ruta `/agreements`: alta con texto, categoría y `pinned`.
- [x] Edición y archivado (`archived_at`) sin borrar historia.
- [x] Solo se listan los vigentes.
- [x] RLS: `lead`/`desarrollador`/`practicante` escriben; `patron` solo lee; `lead` borra.
- [x] Alta y archivado probados con JWT real.
- [ ] Probar edición de un acuerdo existente desde la UI.
- [ ] Confirmar que el patrón ve los acuerdos y no puede editarlos.

## 5. Feedback SBI

- [x] Ruta `/feedback`: formulario situación/conducta/impacto.
- [x] Listas de recibido y enviado.
- [x] RLS: solo emisor y receptor leen; el patrón no lee ni recibe.
- [x] Alta/lectura probadas con JWT real.
- [ ] Probar que un tercer miembro del equipo no ve el feedback.
- [ ] Confirmar que el patrón recibe 403/0 filas en `/feedback`.

## 6. Integración y calidad

- [x] `npm run check` en 0 errores (14 warnings de `state_referenced_locally` preexistentes).
- [x] `npm run build` correcto con `adapter-cloudflare`.
- [x] `dotnet build -c Release` correcto.
- [x] Capturas: `docs/screenshots/metricas.png`, `acuerdos.png`, `feedback.png`.
- [ ] Probar con dos navegadores y dos usuarios a la vez (Realtime no aplica a métricas, pero sí al tablero).
- [ ] Revisar `prefers-reduced-motion` en la nueva UI.
- [ ] Verificar que no hay claves ni contraseñas en el repo (`git grep -i "service_role|secret"`).

## 7. Pendiente fuera de FASE 4/5

- [ ] Emails de SLA de revisiones (Resend + cron externo).
- [ ] Vista del patrón con una cuenta real.
- [ ] Rotar credenciales que se expusieron durante el desarrollo.
- [ ] Despliegue en Render + Cloudflare Workers.
