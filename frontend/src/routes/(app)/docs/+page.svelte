<script lang="ts">
	import { invalidateAll } from '$app/navigation';
	import type { PageData } from './$types';
	import {
		ArrowUpRightIcon,
		ArrowsClockwiseIcon,
		BooksIcon,
		FileTextIcon,
		FunnelIcon,
		MagnifyingGlassIcon,
		PlusIcon
	} from 'phosphor-svelte';
	import SkeletonList from '#lib/components/SkeletonList.svelte';
	import FriendlyNotice from '#lib/components/FriendlyNotice.svelte';
	import { session } from '#lib/stores/session.svelte';
	import { canWrite } from '#lib/auth/roles';
	import { DOC_STATUS_META, DOC_TYPES, DOC_TYPE_META } from '#lib/docs/meta';
	import type { DocumentStatus, DocumentType } from '#lib/types';

	let { data }: { data: PageData } = $props();

	let query = $state('');
	let typeFilter = $state<'all' | DocumentType>('all');
	let statusFilter = $state<'all' | DocumentStatus>('all');
	let refreshing = $state(false);

	async function refresh() {
		if (refreshing) return;
		refreshing = true;
		try {
			await invalidateAll();
		} finally {
			refreshing = false;
		}
	}

	const canEdit = $derived(canWrite(session.profile?.role));

	const filtered = $derived(
		data.documents.filter((doc) => {
			const haystack = `${doc.code} ${doc.title} ${doc.body_md}`.toLowerCase();
			const matchesQuery = !query.trim() || haystack.includes(query.trim().toLowerCase());
			const matchesType = typeFilter === 'all' || doc.type === typeFilter;
			const matchesStatus = statusFilter === 'all' || doc.status === statusFilter;
			return matchesQuery && matchesType && matchesStatus;
		})
	);

	const counts = $derived({
		active: data.documents.filter((doc) => doc.status === 'active').length,
		draft: data.documents.filter((doc) => doc.status === 'draft').length,
		archived: data.documents.filter((doc) => doc.status === 'archived').length
	});
</script>

<svelte:head>
	<title>Documentación · FlowDesk</title>
</svelte:head>

<div class="mx-auto w-full max-w-[88rem] animate-rise">
	<header
		class="relative mb-4 overflow-hidden rounded-2xl border border-white/10 bg-neutral px-5 py-5 text-neutral-content shadow-xl shadow-primary/10 sm:px-6"
	>
		<div
			class="pointer-events-none absolute -right-16 -top-20 h-56 w-56 rounded-full bg-secondary/35 blur-3xl"
			aria-hidden="true"
		></div>
		<div class="relative flex flex-col gap-4 lg:flex-row lg:items-end lg:justify-between">
			<div class="max-w-2xl">
				<span
					class="badge badge-sm border-white/15 bg-white/5 text-[10px] uppercase tracking-[0.16em] text-neutral-content/70"
				>
					DOC · memoria del equipo
				</span>
				<h1 class="mt-2 font-display text-3xl leading-none tracking-tight sm:text-4xl" title="Memoria del equipo: ADR, runbooks, charter, decisiones y riesgos">
					Documentación
				</h1>
				<p class="mt-2 max-w-xl text-[13px] leading-relaxed text-neutral-content/65">
					ADR, runbooks, charter, decisiones y riesgos. Markdown simple, sin WYSIWYG.
				</p>
			</div>
			<div class="flex flex-wrap items-center gap-2">
				<button
					type="button"
					class="btn btn-ghost border-white/15 text-neutral-content/80 hover:bg-white/10 hover:text-neutral-content"
					onclick={() => void refresh()}
					disabled={refreshing}
					aria-label="Actualizar documentación"
				>
					<ArrowsClockwiseIcon size={16} />
					Actualizar
				</button>
				{#if canEdit}
					<a href="/docs/new" class="btn btn-accent gap-1.5">
						<PlusIcon size={16} weight="bold" />
						Nuevo documento
					</a>
				{/if}
			</div>
		</div>
	</header>

	{#if data.loadError}
		<div class="mb-3">
			<FriendlyNotice
				title="No pudimos abrir la documentación"
				message="El equipo puede seguir trabajando; intenta de nuevo en un momento."
				detail={data.loadError}
				compact
			/>
		</div>
	{/if}

	<div class="mb-4 grid gap-3 sm:grid-cols-3">
		<div class="card border border-base-300 bg-base-100 shadow-sm">
			<div class="card-body gap-1 p-4">
				<p class="text-[10px] uppercase tracking-[0.16em] text-base-content/55">Activos</p>
				<p class="mt-1 font-display text-2xl">{counts.active}</p>
			</div>
		</div>
		<div class="card border border-base-300 bg-base-100 shadow-sm">
			<div class="card-body gap-1 p-4">
				<p class="text-[10px] uppercase tracking-[0.16em] text-base-content/55">Borradores</p>
				<p class="mt-1 font-display text-2xl">{counts.draft}</p>
			</div>
		</div>
		<div class="card border border-base-300 bg-base-100 shadow-sm">
			<div class="card-body gap-1 p-4">
				<p class="text-[10px] uppercase tracking-[0.16em] text-base-content/55">Archivados</p>
				<p class="mt-1 font-display text-2xl">{counts.archived}</p>
			</div>
		</div>
	</div>

	<div class="card mb-4 border border-base-300 bg-base-100 shadow-sm">
		<div class="card-body grid gap-2 p-3 lg:grid-cols-[1fr_12rem_12rem]">
		<label class="relative block">
			<span class="sr-only">Buscar documento</span>
			<MagnifyingGlassIcon size={16} class="pointer-events-none absolute left-3 top-3 text-base-content/40" />
			<input
				bind:value={query}
				class="input input-bordered h-10 w-full bg-base-100 pl-9 text-sm"
				placeholder="Buscar por código, título o contenido…"
			/>
		</label>
		<label class="block">
			<span class="sr-only">Tipo</span>
			<select bind:value={typeFilter} class="select select-bordered h-10 w-full bg-base-100 text-sm">
				<option value="all">Todos los tipos</option>
				{#each DOC_TYPES as type (type)}
					<option value={type}>{DOC_TYPE_META[type].short} · {DOC_TYPE_META[type].label}</option>
				{/each}
			</select>
		</label>
		<label class="block">
			<span class="sr-only">Estado</span>
			<select bind:value={statusFilter} class="select select-bordered h-10 w-full bg-base-100 text-sm">
				<option value="all">Todos los estados</option>
				<option value="draft">Borrador</option>
				<option value="active">Activo</option>
				<option value="archived">Archivado</option>
			</select>
		</label>
		</div>
	</div>

	{#if refreshing}
		<SkeletonList rows={3} />
	{:else if filtered.length === 0}
		<div class="alert alert-info items-start text-sm">
			<BooksIcon size={20} weight="duotone" />
			<span>
				<strong>Sin documentos con estos filtros.</strong>
				{canEdit ? 'Crea el primero con el botón superior.' : 'El equipo aún no ha publicado documentos.'}
			</span>
		</div>
	{:else}
		<div class="stagger grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
			{#each filtered as doc (doc.id)}
				<a
					href={`/docs/${doc.id}`}
					class="card group rounded-2xl border-4 border-transparent bg-base-100 shadow-sm transition-all duration-300 ease-in-out hover:border-base-300 hover:shadow-md"
				>
					<div class="card-body gap-2 p-4">
						<div class="flex items-start justify-between gap-2">
							<div class="flex items-center gap-2">
								<span class="badge badge-sm h-6 border-base-300 bg-base-200/60 px-1.5 font-mono text-[10px]">
									{doc.code}
								</span>
								<span class="badge badge-sm h-6 text-[10px]">{DOC_TYPE_META[doc.type].short}</span>
							</div>
							<span class="badge badge-sm {DOC_STATUS_META[doc.status].className}">
								{DOC_STATUS_META[doc.status].label}
							</span>
						</div>
						<h2 class="line-clamp-2 font-display text-lg leading-tight text-base-content group-hover:text-primary">
							{doc.title}
						</h2>
						<p class="line-clamp-2 text-[11px] leading-relaxed text-base-content/55">
							{doc.body_md.replace(/[#>*_`-]/g, ' ').replace(/\s+/g, ' ').trim() || 'Sin contenido todavía.'}
						</p>
						<div class="mt-1 flex items-center justify-between text-[10px] text-base-content/50">
							<span class="flex items-center gap-1">
								<FileTextIcon size={12} />
								{doc.owner_name}
							</span>
							<span class="flex items-center gap-1">
								{new Date(doc.updated_at).toLocaleDateString('es-MX', { day: '2-digit', month: 'short' })}
								<ArrowUpRightIcon size={11} />
							</span>
						</div>
					</div>
				</a>
			{/each}
		</div>
	{/if}

	<p class="mt-4 flex items-center gap-1.5 text-[11px] text-base-content/45">
		<FunnelIcon size={12} />
		{filtered.length} de {data.documents.length} documentos
	</p>
</div>
