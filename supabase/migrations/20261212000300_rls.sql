-- ============================================================
-- FlowDesk · FASE 0 · 0003 RLS y privilegios
-- Regla base: el acceso directo a tablas queda para lead y
-- practicante. El patrón solo lee lo permitido y, en tasks y
-- reviews, pasa por funciones security definer con columnas seguras.
-- ============================================================

alter table public.profiles enable row level security;
alter table public.tasks enable row level security;
alter table public.task_criteria enable row level security;
alter table public.reviews enable row level security;
alter table public.documents enable row level security;
alter table public.agreements enable row level security;
alter table public.feedback enable row level security;

-- ------------------------------------------------------------
-- profiles
-- ------------------------------------------------------------
drop policy if exists profiles_select_team on public.profiles;
create policy profiles_select_team on public.profiles
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante', 'patron'));

drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles
	for update to authenticated
	using (id = auth.uid())
	with check (id = auth.uid() and role = public.current_profile_role());

drop policy if exists profiles_update_lead on public.profiles;
create policy profiles_update_lead on public.profiles
	for update to authenticated
	using (public.current_profile_role() = 'lead')
	with check (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- tasks
-- ------------------------------------------------------------
drop policy if exists tasks_select_team on public.tasks;
create policy tasks_select_team on public.tasks
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists tasks_insert_team on public.tasks;
create policy tasks_insert_team on public.tasks
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists tasks_update_team on public.tasks;
create policy tasks_update_team on public.tasks
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists tasks_delete_lead on public.tasks;
create policy tasks_delete_lead on public.tasks
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- task_criteria
-- ------------------------------------------------------------
drop policy if exists task_criteria_select_team on public.task_criteria;
create policy task_criteria_select_team on public.task_criteria
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists task_criteria_insert_team on public.task_criteria;
create policy task_criteria_insert_team on public.task_criteria
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists task_criteria_update_team on public.task_criteria;
create policy task_criteria_update_team on public.task_criteria
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists task_criteria_delete_lead on public.task_criteria;
create policy task_criteria_delete_lead on public.task_criteria
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- reviews
-- ------------------------------------------------------------
drop policy if exists reviews_select_team on public.reviews;
create policy reviews_select_team on public.reviews
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists reviews_insert_team on public.reviews;
create policy reviews_insert_team on public.reviews
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists reviews_update_team on public.reviews;
create policy reviews_update_team on public.reviews
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists reviews_delete_lead on public.reviews;
create policy reviews_delete_lead on public.reviews
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- documents
-- ------------------------------------------------------------
drop policy if exists documents_select_team_or_patron on public.documents;
create policy documents_select_team_or_patron on public.documents
	for select to authenticated
	using (
		public.current_profile_role() in ('lead', 'practicante')
		or (
			public.current_profile_role() = 'patron'
			and type in ('charter', 'decision', 'risk')
		)
	);

drop policy if exists documents_insert_team on public.documents;
create policy documents_insert_team on public.documents
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists documents_update_team on public.documents;
create policy documents_update_team on public.documents
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists documents_delete_lead on public.documents;
create policy documents_delete_lead on public.documents
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- agreements
-- ------------------------------------------------------------
drop policy if exists agreements_select_team on public.agreements;
create policy agreements_select_team on public.agreements
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante', 'patron'));

drop policy if exists agreements_insert_team on public.agreements;
create policy agreements_insert_team on public.agreements
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists agreements_update_team on public.agreements;
create policy agreements_update_team on public.agreements
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists agreements_delete_lead on public.agreements;
create policy agreements_delete_lead on public.agreements
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- feedback: solo emisor y receptor. Sin lectura para el patrón.
-- Sin delete en v1: el historial no se borra.
-- ------------------------------------------------------------
drop policy if exists feedback_select_participants on public.feedback;
create policy feedback_select_participants on public.feedback
	for select to authenticated
	using (from_id = auth.uid() or to_id = auth.uid());

drop policy if exists feedback_insert_sender on public.feedback;
create policy feedback_insert_sender on public.feedback
	for insert to authenticated
	with check (from_id = auth.uid());

drop policy if exists feedback_update_sender on public.feedback;
create policy feedback_update_sender on public.feedback
	for update to authenticated
	using (from_id = auth.uid())
	with check (from_id = auth.uid());

-- ------------------------------------------------------------
-- Privilegios de tabla y columna
-- ------------------------------------------------------------
revoke all on table public.profiles from anon, authenticated;
grant select on table public.profiles to authenticated;
-- "role" incluido a nivel de columna; RLS impide que un no-lead lo cambie.
grant update (display_name, role) on table public.profiles to authenticated;

revoke all on table public.tasks from anon, authenticated;
grant select on table public.tasks to authenticated;
grant insert (title, description, status, owner_id, size, due_date, pr_url, blocked_reason)
	on table public.tasks to authenticated;
grant update (title, description, status, owner_id, size, due_date, pr_url, blocked_reason, archived_at)
	on table public.tasks to authenticated;
grant delete on table public.tasks to authenticated;

revoke all on table public.task_criteria from anon, authenticated;
grant select on table public.task_criteria to authenticated;
grant insert (task_id, text, checked, sort_order) on table public.task_criteria to authenticated;
grant update (text, checked, sort_order) on table public.task_criteria to authenticated;
grant delete on table public.task_criteria to authenticated;

revoke all on table public.reviews from anon, authenticated;
grant select on table public.reviews to authenticated;
grant insert (task_id, pr_url, reviewer_id, status, checklist, notes) on table public.reviews to authenticated;
grant update (pr_url, status, checklist, notes) on table public.reviews to authenticated;
grant delete on table public.reviews to authenticated;

revoke all on table public.documents from anon, authenticated;
grant select on table public.documents to authenticated;
grant insert (type, title, body_md, status) on table public.documents to authenticated;
grant update (type, title, body_md, status, owner_id) on table public.documents to authenticated;
grant delete on table public.documents to authenticated;

revoke all on table public.agreements from anon, authenticated;
grant select on table public.agreements to authenticated;
grant insert (text, category, pinned) on table public.agreements to authenticated;
grant update (text, category, pinned) on table public.agreements to authenticated;
grant delete on table public.agreements to authenticated;

revoke all on table public.feedback from anon, authenticated;
grant select on table public.feedback to authenticated;
grant insert (to_id, situation, behavior, impact, private) on table public.feedback to authenticated;
grant update (situation, behavior, impact, private) on table public.feedback to authenticated;

revoke all on sequence public.task_code_seq from anon, authenticated;
grant usage, select on sequence public.task_code_seq to authenticated;

grant usage on schema public to authenticated;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on function public.current_profile_role() to service_role;
grant execute on function public.patron_tasks() to service_role;
grant execute on function public.patron_reviews() to service_role;

-- ------------------------------------------------------------
-- Realtime para tasks y reviews (si la publicación existe)
-- ------------------------------------------------------------
do $$
begin
	if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
		and not exists (
			select 1
			from pg_publication_tables
			where pubname = 'supabase_realtime'
				and schemaname = 'public'
				and tablename = 'tasks'
		)
	then
		execute 'alter publication supabase_realtime add table public.tasks';
	end if;
end;
$$;

do $$
begin
	if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
		and not exists (
			select 1
			from pg_publication_tables
			where pubname = 'supabase_realtime'
				and schemaname = 'public'
				and tablename = 'reviews'
		)
	then
		execute 'alter publication supabase_realtime add table public.reviews';
	end if;
end;
$$;
