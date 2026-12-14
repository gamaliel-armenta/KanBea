-- ============================================================
-- FlowDesk · FASE 5 · archivar acuerdos sin borrarlos
-- ============================================================
begin;

alter table public.agreements
	add column if not exists archived_at timestamptz;

create index if not exists agreements_active_idx
	on public.agreements (archived_at)
	where archived_at is null;

grant update (text, category, pinned, archived_at)
	on public.agreements to authenticated;

commit;
