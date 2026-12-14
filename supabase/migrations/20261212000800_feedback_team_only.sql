-- ============================================================
-- FlowDesk · FASE 5 · feedback privado, solo equipo interno
-- El patrón no puede leer feedback, ni aunque sea receptor.
-- ============================================================
begin;

drop policy if exists feedback_select_participants on public.feedback;
create policy feedback_select_participants on public.feedback
	for select to authenticated
	using (
		(from_id = auth.uid() or to_id = auth.uid())
		and public.current_profile_role() in ('lead', 'practicante')
	);

drop policy if exists feedback_insert_sender on public.feedback;
create policy feedback_insert_sender on public.feedback
	for insert to authenticated
	with check (
		from_id = auth.uid()
		and public.current_profile_role() in ('lead', 'practicante')
		and exists (
			select 1
			from public.profiles p
			where p.id = to_id
			  and p.role in ('lead', 'practicante')
		)
	);

drop policy if exists feedback_update_sender on public.feedback;
create policy feedback_update_sender on public.feedback
	for update to authenticated
	using (
		from_id = auth.uid()
		and public.current_profile_role() in ('lead', 'practicante')
	)
	with check (
		from_id = auth.uid()
		and public.current_profile_role() in ('lead', 'practicante')
	);

commit;
