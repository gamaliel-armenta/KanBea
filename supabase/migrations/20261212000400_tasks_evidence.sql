-- FlowDesk · FASE 1
-- Evidencia de cierre además del enlace al PR.
-- Regla: una tarea en 'done' debe tener pr_url o evidence.

alter table public.tasks
	add column if not exists evidence text;

alter table public.tasks drop constraint if exists tasks_done_evidence_chk;

alter table public.tasks
	add constraint tasks_done_evidence_chk check (
		status <> 'done'
		or coalesce(btrim(pr_url), '') <> ''
		or coalesce(btrim(evidence), '') <> ''
	);

alter table public.tasks drop constraint if exists tasks_evidence_length_chk;
alter table public.tasks
	add constraint tasks_evidence_length_chk check (
		evidence is null or char_length(evidence) <= 2000
	);

alter table public.tasks drop constraint if exists tasks_pr_url_length_chk;
alter table public.tasks
	add constraint tasks_pr_url_length_chk check (
		pr_url is null or char_length(pr_url) <= 500
	);

-- Los grants de 0003 son por columna; la columna nueva necesita los suyos.
grant insert (evidence) on table public.tasks to authenticated;
grant update (evidence) on table public.tasks to authenticated;
