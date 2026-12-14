-- FASE 1 · Las escrituras de tasks pasan exclusivamente por el backend C#.
--
-- Motivo: la validación de transiciones, WIP y evidencia vive en TaskService.
-- Si `authenticated` conserva INSERT/UPDATE/DELETE directo sobre tasks, cualquier
-- miembro del equipo puede saltarse esas reglas llamando a PostgREST. El backend
-- usa service_role para escribir (bypass RLS) y aplica la autorización por rol.
--
-- Se conserva el SELECT para el tablero (RLS decide qué filas ve cada rol) y se
-- mantiene la lectura del patrón vía patron_tasks(). task_criteria sigue con
-- escritura directa porque no tiene reglas de flujo.

revoke insert, update, delete on table public.tasks from authenticated;
-- 0004 concedió INSERT/UPDATE a nivel de columna para evidence; un REVOKE de tabla
-- no elimina esos privilegios de columna. Se revocan explícitamente.
revoke insert (evidence), update (evidence) on table public.tasks from authenticated;
revoke usage, select on sequence public.task_code_seq from authenticated;

grant select on table public.tasks to authenticated;
grant usage, select on sequence public.task_code_seq to service_role;
grant select, insert, update, delete on table public.tasks to service_role;
