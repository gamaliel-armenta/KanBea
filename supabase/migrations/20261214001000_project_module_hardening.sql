-- ============================================================
-- FlowDesk · Endurecimiento de módulos de proyecto
-- Evita que un usuario autenticado falsifique el autor de una incidencia.
-- ============================================================
begin;

-- `reported_by` nace con default auth.uid() y no debe poder fijarse desde el cliente.
revoke insert (reported_by) on table public.incidents from authenticated;

drop policy if exists incidents_insert_team on public.incidents;
create policy incidents_insert_team
	on public.incidents
	for insert
	to authenticated
	with check (
		public.current_profile_role() in ('lead', 'practicante')
		and reported_by = auth.uid()
	);

commit;
