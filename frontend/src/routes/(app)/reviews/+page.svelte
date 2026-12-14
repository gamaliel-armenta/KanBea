<script lang="ts">
	import { invalidateAll } from '$app/navigation';
	import type { PageData } from './$types';
	import {
		ArrowsClockwiseIcon,
		ArrowUpRightIcon,
		CheckCircleIcon,
		ClockIcon,
		FunnelIcon,
		GitPullRequestIcon,
		MagnifyingGlassIcon,
		PlusIcon,
		WarningIcon
	} from 'phosphor-svelte';
	import SkeletonList from '#lib/components/SkeletonList.svelte';
	import FriendlyNotice from '#lib/components/FriendlyNotice.svelte';
	import { session } from '#lib/stores/session.svelte';
	import { canWrite } from '#lib/auth/roles';
	import {
		checklistProgress,
		parseChecklist,
		REVIEW_RESULT_META,
		REVIEW_STATUS_META,
		reviewTemplate
	} from '#lib/reviews/templates';
	import type { ReviewResult, ReviewStatus, ReviewType } from '#lib/types';

	let { data }: { data: PageData } = $props();

	type ReviewRow = (typeof data.reviews)[number];

	let query = $state('');
	let statusFilter = $state<'all' | ReviewStatus>('all');
	let typeFilter = $state<'all' | ReviewType>('all');
	let resultFilter = $state<'all' | ReviewResult>('all');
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
		data.reviews.filter((review) => {
			const haystack = `${review.code} ${review.artifact_name ?? ''} ${review.task_code ?? ''} ${review.task_title ?? ''} ${review.reviewer_name}`.toLowerCase();
			const matchesQuery = !query.trim() || haystack.includes(query.trim().toLowerCase());
			const matchesStatus = statusFilter === 'all' || review.status === statusFilter;
			const matchesType = typeFilter === 'all' || review.review_type === typeFilter;
			const matchesResult = resultFilter === 'all' || review.result === resultFilter;
			return matchesQuery && matchesStatus && matchesType && matchesResult;
		})
	);

	const pending = $derived(data.reviews.filter((review) => review.status === 'pending').length);
	const changes = $derived(
		data.reviews.filter((review) => review.status === 'changes_requested').length
	);
	const approved = $derived(
		data.reviews.filter((review) => review.status === 'approved').length
	);

	function progress(review: ReviewRow) {
		return checklistProgress(parseChecklist(review.checklist));
	}
</script>

<svelte:head>
	<title>Revisiones por par · FlowDesk</title>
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
					RXP · revisión por par
				</span>
				<h1 class="mt-2 font-display text-3xl leading-none tracking-tight sm:text-4xl" title="Revisiones por par con checklist y SLA de 24 horas hábiles">
					Revisiones
				</h1>
				<p class="mt-2 max-w-xl text-[13px] leading-relaxed text-neutral-content/65">
					Checklists de análisis, observaciones y resultado. El PR sigue viviendo en GitHub.
				</p>
			</div>
			<div class="flex flex-wrap items-center gap-2">
				<button
					type="button"
					class="btn btn-ghost border-white/15 text-neutral-content/80 hover:bg-white/10 hover:text-neutral-content"
					onclick={() => void refresh()}
					disabled={refreshing}
					aria-label="Actualizar revisiones"
				>
					<ArrowsClockwiseIcon size={16} />
					Actualizar
				</button>
				{#if canEdit}
					<a href="/reviews/new" class="btn btn-accent gap-1.5">
						<PlusIcon size={16} weight="bold" />
						Nueva revisión
					</a>
				{/if}
			</div>
		</div>
	</header>

	{#if data.loadError}
		<div class="mb-3">
			<FriendlyNotice
				title="No pudimos abrir las revisiones"
				message="Tu cola sigue guardada. Vuelve a intentarlo en unos segundos."
				detail={data.loadError}
				compact
			/>
		</div>
	{/if}

	<div class="mb-4 grid gap-3 sm:grid-cols-3">
		<div class="card border border-base-300 bg-base-100 shadow-sm">
			<div class="card-body gap-1 p-4">
				<p class="text-[10px] uppercase tracking-[0.16em] text-base-content/55">Pendientes</p>
				<p class="mt-1 flex items-center gap-2 text-2xl text-base-content">
					<ClockIcon size={20} class="text-warning" />
					{pending}
				</p>
				<p class="text-[11px] text-base-content/55">Sin revisar</p>
			</div>
		</div>
		<div class="card border border-base-300 bg-base-100 shadow-sm">
			<div class="card-body gap-1 p-4">
				<p class="text-[10px] uppercase tracking-[0.16em] text-base-content/55">Cambios pedidos</p>
				<p class="mt-1 flex items-center gap-2 text-2xl text-base-content">
					<WarningIcon size={20} class="text-warning" />
					{changes}
				</p>
				<p class="text-[11px] text-base-content/55">Esperando autor</p>
			</div>
		</div>
		<div class="card border border-base-300 bg-base-100 shadow-sm">
			<div class="card-body gap-1 p-4">
				<p class="text-[10px] uppercase tracking-[0.16em] text-base-content/55">Aprobadas</p>
				<p class="mt-1 flex items-center gap-2 text-2xl text-base-content">
					<CheckCircleIcon size={20} class="text-success" />
					{approved}
				</p>
				<p class="text-[11px] text-base-content/55">Cerradas</p>
			</div>
		</div>
	</div>

	<div class="card mb-4 border border-base-300 bg-base-100 shadow-sm">
		<div class="card-body grid gap-2 p-3 lg:grid-cols-[1fr_11rem_11rem_11rem]">
		<label class="relative block">
			<span class="sr-only">Buscar revisión</span>
			<MagnifyingGlassIcon size={16} class="pointer-events-none absolute left-3 top-3 text-base-content/40" />
			<input
				bind:value={query}
				class="input input-bordered h-10 w-full bg-base-100 pl-9 text-sm"
				placeholder="Buscar por RXP, artefacto, tarjeta o revisor…"
			/>
		</label>
		<label class="block">
			<span class="sr-only">Estado</span>
			<select bind:value={statusFilter} class="select select-bordered h-10 w-full bg-base-100 text-sm">
				<option value="all">Todos los estados</option>
				<option value="pending">Pendiente</option>
				<option value="in_progress">En revisión</option>
				<option value="changes_requested">Cambios pedidos</option>
				<option value="approved">Aprobada</option>
			</select>
		</label>
		<label class="block">
			<span class="sr-only">Tipo</span>
			<select bind:value={typeFilter} class="select select-bordered h-10 w-full bg-base-100 text-sm">
				<option value="all">Todos los tipos</option>
				<option value="crn">CRN</option>
				<option value="hu">HU</option>
				<option value="ecu">ECU</option>
				<option value="mcu">MCU</option>
				<option value="casos_prueba">Casos de prueba</option>
				<option value="prototipo">Prototipo</option>
				<option value="eiu">EIU</option>
				<option value="codigo">Código / PR</option>
			</select>
		</label>
		<label class="block">
			<span class="sr-only">Resultado</span>
			<select bind:value={resultFilter} class="select select-bordered h-10 w-full bg-base-100 text-sm">
				<option value="all">Todos los resultados</option>
				<option value="pending">Sin resultado</option>
				<option value="accepted">Aceptado</option>
				<option value="rejected">Rechazado</option>
			</select>
		</label>
		</div>
	</div>

	{#if refreshing}
		<SkeletonList rows={3} />
	{:else if filtered.length === 0}
		<div class="alert alert-info items-start text-sm">
			<GitPullRequestIcon size={20} weight="duotone" />
			<span>
				<strong>Sin revisiones con estos filtros.</strong>
				{canEdit ? 'Crea una revisión desde el botón superior.' : 'El equipo aún no ha solicitado revisión.'}
			</span>
		</div>
	{:else}
		<div class="stagger grid gap-3">
			{#each filtered as review (review.id)}
				<a
					href={`/reviews/${review.id}`}
					class="card group rounded-2xl border-4 border-transparent bg-base-100 shadow-sm transition-all duration-300 ease-in-out hover:border-base-300 hover:shadow-md"
				>
					<div class="card-body gap-2 p-4 sm:flex-row sm:items-center sm:justify-between">
						<div class="flex min-w-0 items-start gap-3">
							<span class="badge badge-sm h-7 gap-1 border-base-300 bg-base-200/70 px-2 font-mono text-[10px]">
								{review.code}
							</span>
							<div class="min-w-0">
								<p class="truncate text-sm font-semibold text-base-content group-hover:text-primary">
									{review.artifact_name || review.task_title || 'Revisión sin artefacto'}
								</p>
								<p class="mt-0.5 flex flex-wrap items-center gap-x-2 gap-y-0.5 text-[11px] text-base-content/55">
									<span>{reviewTemplate(review.review_type).label}</span>
									{#if review.task_code}<span class="font-mono">· {review.task_code}</span>{/if}
									<span>· revisa {review.reviewer_name}</span>
									<span>· pide {review.requester_name}</span>
								</p>
							</div>
						</div>
						<div class="flex shrink-0 flex-wrap items-center gap-2">
							<span class="badge badge-sm {REVIEW_STATUS_META[review.status].className}">
								{REVIEW_STATUS_META[review.status].label}
							</span>
							<span class="badge badge-sm {REVIEW_RESULT_META[review.result].className}">
								{REVIEW_RESULT_META[review.result].label}
							</span>
							<span class="text-[11px] text-base-content/55">
								{progress(review).done}/{progress(review).total}
							</span>
							<ArrowUpRightIcon size={14} class="text-base-content/35" />
						</div>
					</div>
					<div class="h-1 w-full overflow-hidden rounded-b-2xl bg-base-200">
						<div class="h-full bg-primary/70 transition-all" style={`width: ${progress(review).pct}%`}></div>
					</div>
				</a>
			{/each}
		</div>
	{/if}

	<p class="mt-4 flex items-center gap-1.5 text-[11px] text-base-content/45">
		<FunnelIcon size={12} />
		{filtered.length} de {data.reviews.length} revisiones
	</p>
</div>
