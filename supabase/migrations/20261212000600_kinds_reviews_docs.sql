-- ============================================================
-- FlowDesk · FASE 1.5 · tipos de tarjeta, revisiones y documentos
-- IDs legibles: FT, BK, BUG, DOC, OPS, QA, UX, SEC, DATA
-- Revisiones: RXP-XXX. Documentos: DOC-XXX.
-- ============================================================

begin;

-- ------------------------------------------------------------
-- 1. Tipo de tarjeta y generación de código por prefijo
-- ------------------------------------------------------------
alter table public.tasks add column if not exists kind text not null default 'frontend';

alter table public.tasks drop constraint if exists tasks_kind_chk;
alter table public.tasks
	add constraint tasks_kind_chk
	check (kind in ('frontend', 'backend', 'bug', 'docs', 'ops', 'qa', 'ux', 'security', 'data'));

-- El código ya no se genera con la secuencia T-; lo hace el trigger según kind.
alter table public.tasks alter column code drop default;

create sequence if not exists public.task_code_ft_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_bk_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_bug_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_doc_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_ops_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_qa_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_ux_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_sec_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_data_seq as bigint start 1 increment by 1;

create or replace function public.next_task_code(p_kind text)
returns text
language plpgsql
as $$
declare
	prefix text;
	seq_name text;
	n bigint;
begin
	prefix := case p_kind
		when 'backend' then 'BK'
		when 'bug' then 'BUG'
		when 'docs' then 'DOC'
		when 'ops' then 'OPS'
		when 'qa' then 'QA'
		when 'ux' then 'UX'
		when 'security' then 'SEC'
		when 'data' then 'DATA'
		else 'FT'
	end;

	seq_name := 'public.task_code_' || lower(prefix) || '_seq';
	execute format('select nextval(%L)', seq_name) into n;
	return prefix || '-' || lpad(n::text, 3, '0');
end;
$$;

create or replace function public.tasks_set_code()
returns trigger
language plpgsql
as $$
begin
	if new.code is null or length(btrim(new.code)) = 0 then
		new.code := public.next_task_code(new.kind);
	end if;
	return new;
end;
$$;

drop trigger if exists tasks_set_code on public.tasks;
create trigger tasks_set_code
	before insert on public.tasks
	for each row execute function public.tasks_set_code();

-- Re-codificar las tarjetas anteriores (T-001...) con el prefijo de su tipo.
do $$
declare
	r record;
begin
	for r in select id, kind from public.tasks where code ~ '^T-[0-9]+$' loop
		update public.tasks set code = public.next_task_code(r.kind) where id = r.id;
	end loop;
end $$;

-- ------------------------------------------------------------
-- 2. Revisiones por par: RXP y checklist de análisis
-- ------------------------------------------------------------
alter table public.reviews alter column task_id drop not null;
alter table public.reviews alter column pr_url drop not null;
alter table public.reviews drop constraint if exists reviews_pr_url_chk;

alter table public.reviews add column if not exists artifact_name text;
alter table public.reviews add column if not exists review_type text;
alter table public.reviews add column if not exists complexity smallint;
alter table public.reviews add column if not exists result text not null default 'pending';

create sequence if not exists public.review_code_seq as bigint start 1 increment by 1;

alter table public.reviews add column if not exists code text;
update public.reviews
set code = 'RXP-' || lpad(nextval('public.review_code_seq')::text, 3, '0')
where code is null;
alter table public.reviews alter column code set not null;
create unique index if not exists reviews_code_key on public.reviews (code);

alter table public.reviews drop constraint if exists reviews_review_type_chk;
alter table public.reviews
	add constraint reviews_review_type_chk
	check (
		review_type is null
		or review_type in ('crn', 'hu', 'ecu', 'mcu', 'casos_prueba', 'prototipo', 'eiu', 'codigo')
	);

alter table public.reviews drop constraint if exists reviews_result_chk;
alter table public.reviews
	add constraint reviews_result_chk
	check (result in ('pending', 'accepted', 'rejected'));

alter table public.reviews drop constraint if exists reviews_complexity_chk;
alter table public.reviews
	add constraint reviews_complexity_chk
	check (complexity is null or complexity between 0 and 100);

create or replace function public.reviews_set_code()
returns trigger
language plpgsql
as $$
begin
	if new.code is null or length(btrim(new.code)) = 0 then
		new.code := 'RXP-' || lpad(nextval('public.review_code_seq')::text, 3, '0');
	end if;
	return new;
end;
$$;

drop trigger if exists reviews_set_code on public.reviews;
create trigger reviews_set_code
	before insert on public.reviews
	for each row execute function public.reviews_set_code();

-- ------------------------------------------------------------
-- 3. Documentos: DOC-XXX
-- ------------------------------------------------------------
create sequence if not exists public.document_code_seq as bigint start 1 increment by 1;

alter table public.documents add column if not exists code text;
update public.documents
set code = 'DOC-' || lpad(nextval('public.document_code_seq')::text, 3, '0')
where code is null;
alter table public.documents alter column code set not null;
create unique index if not exists documents_code_key on public.documents (code);

create or replace function public.documents_set_code()
returns trigger
language plpgsql
as $$
begin
	if new.code is null or length(btrim(new.code)) = 0 then
		new.code := 'DOC-' || lpad(nextval('public.document_code_seq')::text, 3, '0');
	end if;
	return new;
end;
$$;

drop trigger if exists documents_set_code on public.documents;
create trigger documents_set_code
	before insert on public.documents
	for each row execute function public.documents_set_code();

-- ------------------------------------------------------------
-- 4. Privilegios para escritura directa de revisiones/documentos
-- ------------------------------------------------------------
grant usage, select on sequence public.review_code_seq to authenticated;
grant usage, select on sequence public.document_code_seq to authenticated;

revoke insert, update on public.reviews from authenticated;
grant insert (task_id, pr_url, reviewer_id, status, checklist, notes, review_type, artifact_name, complexity, result)
	on public.reviews to authenticated;
grant update (pr_url, status, checklist, notes, review_type, artifact_name, complexity, result)
	on public.reviews to authenticated;

revoke insert, update on public.documents from authenticated;
grant insert (type, title, body_md, status, owner_id) on public.documents to authenticated;
grant update (type, title, body_md, status, owner_id) on public.documents to authenticated;

commit;
