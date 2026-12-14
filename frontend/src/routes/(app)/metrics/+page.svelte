<script lang="ts">
	import { onMount } from 'svelte';
	import { ArrowClockwiseIcon, ChartBarIcon, DownloadSimpleIcon, WarningCircleIcon } from 'phosphor-svelte';
	import { apiFetch } from '#lib/api/client';
	import { session } from '#lib/stores/session.svelte';
	import type { Metrics } from '#lib/types';

	let metrics = $state<Metrics | null>(null);
	let loading = $state(true);
	let error = $state<string | null>(null);

	const isPatron = $derived(session.profile?.role === 'patron');
	const maxWeek = $derived(
		Math.max(1, ...(metrics?.throughput.map((week) => week.count) ?? [1]))
	);

	const weekLabel = new Intl.DateTimeFormat('es-MX', { day: '2-digit', month: 'short' });

	async function load() {
		loading = true;
		error = null;
		try {
			metrics = await apiFetch<Metrics>('/api/metrics');
		} catch (cause) {
			error = cause instanceof Error ? cause.message : 'No pudimos cargar las métricas.';
		} finally {
			loading = false;
		}
	}

	function exportCsv() {
		if (!metrics) return;
		const rows: string[][] = [
			['semana', 'cerradas'],
			...metrics.throughput.map((week) => [
				new Date(week.weekStart).toISOString().slice(0, 10),
				String(week.count)
			]),
			[],
			['indicador', 'valor'],
			['throughput_total', String(metrics.throughputTotal)],
			['cycle_time_promedio_h', String(metrics.cycleAverageHours)],
			['cycle_time_mediana_h', String(metrics.cycleMedianHours)],
			['bloqueos_abiertos', String(metrics.blockedCount)],
			['review_sla_pct', String(metrics.reviewSlaPercent)],
			['review_promedio_h', String(metrics.reviewAverageHours)],
			['reviews_pendientes', String(metrics.pendingReviews)],
			['wip_en_curso', String(metrics.inProgress)],
			[],
			['tarjeta', 'título', 'dueño', 'días_bloqueada'],
			...metrics.blocked.map((task) => [
				task.code,
				task.title,
				task.ownerName ?? 'Sin dueño',
				String(task.days)
			])
		];
		const csv = rows
			.map((row) => row.map((cell) => `"${cell.replaceAll('"', '""')}"`).join(','))
			.join('\r\n');
		const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' });
		const url = URL.createObjectURL(blob);
		const link = document.createElement('a');
		link.href = url;
		link.download = `flowdesk-metricas-${new Date().toISOString().slice(0, 10)}.csv`;
		link.click();
		URL.revokeObjectURL(url);
	}

	onMount(() => {
		void load();
	});
</script>

<svelte:head>
	<title>Métricas · FlowDesk</title>
</svelte:head>

<section class="space-y-6">
	<header class="card border border-base-300 bg-neutral text-neutral-content shadow-sm">
		<div class="card-body gap-4 p-6 sm:p-8">
			<div class="flex flex-wrap items-start justify-between gap-4">
				<div>
					<span class="badge badge-sm border-white/15 bg-white/10 text-neutral-content/75">FASE 4 · FLUJO</span>
					<h1 class="mt-3 font-display text-3xl leading-tight sm:text-4xl" title="Agregados de flujo; no mide horas de conexión ni compara personas">Métricas</h1>
					<p class="mt-2 max-w-2xl text-sm text-neutral-content/70">
						Cuatro números y una gráfica. Agregados de flujo, sin horas de conexión ni ranking de personas.
					</p>
				</div>
				<div class="flex flex-wrap gap-2">
					<button class="btn btn-sm border-white/15 bg-white/10 text-neutral-content hover:bg-white/20" onclick={() => void load()}>
						<ArrowClockwiseIcon size={15} />
						Actualizar
					</button>
					<button class="btn btn-sm btn-accent" onclick={exportCsv} disabled={!metrics}>
						<DownloadSimpleIcon size={15} />
						CSV
					</button>
				</div>
			</div>
		</div>
	</header>

	{#if error}
		<div class="alert alert-warning items-start gap-3">
			<WarningCircleIcon size={20} weight="bold" />
			<div>
				<p class="font-semibold">No pudimos cargar las métricas</p>
				<p class="mt-1 text-sm">{error}</p>
			</div>
			<button class="btn btn-sm btn-ghost ml-auto" onclick={() => void load()}>Reintentar</button>
		</div>
	{/if}

	{#if loading}
		<div class="grid gap-4 sm:grid-cols-2 xl:grid-cols-4" aria-label="Cargando métricas">
			{#each Array(4) as _}
				<div class="card border border-base-300 bg-base-100 p-5">
					<div class="skeleton h-3 w-24"></div>
					<div class="skeleton mt-4 h-10 w-20"></div>
					<div class="skeleton mt-3 h-3 w-32"></div>
				</div>
			{/each}
		</div>
		<div class="card border border-base-300 bg-base-100 p-5">
			<div class="skeleton h-4 w-40"></div>
			<div class="skeleton mt-4 h-56 w-full"></div>
		</div>
	{:else if metrics}
		<div class="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
			<article class="card border border-base-300 bg-base-100 shadow-sm">
				<div class="card-body gap-1 p-5">
					<p class="text-xs font-semibold uppercase tracking-[0.16em] text-base-content/55">Throughput</p>
					<p class="font-display text-4xl">{metrics.throughputTotal}</p>
					<p class="text-xs text-base-content/60">tareas cerradas · últimas 8 semanas</p>
				</div>
			</article>
			<article class="card border border-base-300 bg-base-100 shadow-sm">
				<div class="card-body gap-1 p-5">
					<p class="text-xs font-semibold uppercase tracking-[0.16em] text-base-content/55">Cycle time</p>
					<p class="font-display text-4xl">{metrics.cycleAverageHours.toFixed(1)} h</p>
					<p class="text-xs text-base-content/60">promedio · mediana {metrics.cycleMedianHours.toFixed(1)} h</p>
				</div>
			</article>
			<article class="card border border-base-300 bg-base-100 shadow-sm">
				<div class="card-body gap-1 p-5">
					<p class="text-xs font-semibold uppercase tracking-[0.16em] text-base-content/55">Bloqueos abiertos</p>
					<p class="font-display text-4xl">{metrics.blockedCount}</p>
					<p class="text-xs text-base-content/60">
						{#if metrics.blocked.length > 0}
							el más antiguo: {Math.max(...metrics.blocked.map((task) => task.days)).toFixed(1)} días
						{:else}
							sin bloqueos
						{/if}
					</p>
				</div>
			</article>
			<article class="card border border-base-300 bg-base-100 shadow-sm">
				<div class="card-body gap-1 p-5">
					<p class="text-xs font-semibold uppercase tracking-[0.16em] text-base-content/55">SLA de revisión</p>
					<p class="font-display text-4xl">{Math.round(metrics.reviewSlaPercent)}%</p>
					<p class="text-xs text-base-content/60">
						{metrics.reviewAverageHours.toFixed(1)} h promedio · {metrics.pendingReviews} pendientes
					</p>
				</div>
			</article>
		</div>

		<section class="card border border-base-300 bg-base-100 shadow-sm" aria-labelledby="throughput-title">
			<div class="card-body gap-5 p-5 sm:p-6">
				<div class="flex flex-wrap items-end justify-between gap-2">
					<div>
						<p class="text-xs font-semibold uppercase tracking-[0.16em] text-base-content/55">Flujo semanal</p>
						<h2 id="throughput-title" class="mt-1 font-display text-2xl" title="Tareas que llegaron a Hecho en las últimas 8 semanas">Tareas cerradas por semana</h2>
					</div>
					<span class="badge badge-outline border-base-300 text-base-content/65">
						<ChartBarIcon size={13} />
						8 semanas
					</span>
				</div>

				<div class="flex h-64 items-end gap-2 border-b border-base-300 pb-2 sm:gap-3" role="img" aria-label="Gráfica de throughput semanal">
					{#each metrics.throughput as week}
						<div class="group flex h-full min-w-0 flex-1 flex-col items-center justify-end gap-1">
							<span class="text-[11px] font-semibold text-base-content/65">{week.count}</span>
							<div
								class="w-full rounded-t-lg bg-accent/80 transition-all duration-500 ease-in-out group-hover:bg-accent"
								style="height: {Math.max(6, (week.count / maxWeek) * 170)}px"
								title="{week.count} tareas cerradas"
							></div>
							<span class="truncate text-[10px] uppercase tracking-wide text-base-content/45">
								{weekLabel.format(new Date(week.weekStart))}
							</span>
						</div>
					{/each}
				</div>
			</div>
		</section>

		<div class="grid gap-4 lg:grid-cols-2">
			<section class="card border border-base-300 bg-base-100 shadow-sm" aria-labelledby="blocked-title">
				<div class="card-body gap-3 p-5">
					<h2 id="blocked-title" class="font-display text-xl" title="Tarjetas bloqueadas y cuántos días llevan esperando">Bloqueos abiertos</h2>
					{#if isPatron}
						<p class="text-sm text-base-content/60">
							Vista de patrón: solo el agregado. El detalle de las tarjetas queda en el equipo.
						</p>
					{:else if metrics.blocked.length === 0}
						<p class="text-sm text-base-content/60">No hay tarjetas bloqueadas.</p>
					{:else}
						<ul class="divide-y divide-base-200">
							{#each metrics.blocked as task}
								<li class="flex flex-wrap items-center justify-between gap-2 py-2.5">
									<div class="min-w-0">
										<p class="flex items-center gap-2 text-sm font-semibold">
											<span class="badge badge-sm border-base-300 bg-base-200">{task.code}</span>
											<span class="truncate">{task.title}</span>
										</p>
										<p class="mt-1 text-xs text-base-content/55">{task.ownerName ?? 'Sin dueño'}</p>
									</div>
									<span class="badge badge-warning badge-sm">{task.days.toFixed(1)} d</span>
								</li>
							{/each}
						</ul>
					{/if}
				</div>
			</section>

			<section class="card border border-base-300 bg-base-100 shadow-sm" aria-labelledby="wip-title">
				<div class="card-body gap-3 p-5">
					<h2 id="wip-title" class="font-display text-xl" title="Trabajo en curso por persona frente a su límite">WIP en curso</h2>
					<p class="text-sm text-base-content/60">
						{metrics.inProgress} {metrics.inProgress === 1 ? 'tarjeta' : 'tarjetas'} en curso en el equipo.
					</p>
					{#if isPatron}
						<p class="text-xs text-base-content/50">Sin desglose nominal para el patrón.</p>
					{:else}
						<ul class="mt-1 space-y-2">
							{#each metrics.wipByOwner as owner}
								<li class="flex items-center justify-between gap-3 text-sm">
									<span>{owner.ownerName}</span>
									<span class="badge badge-sm border-base-300 bg-base-200">{owner.count}</span>
								</li>
							{/each}
						</ul>
					{/if}
				</div>
			</section>
		</div>

		<p class="text-xs text-base-content/45">
			Actualizado {new Date(metrics.generatedAt).toLocaleString('es-MX')} · caché de 5 minutos.
		</p>
	{/if}
</section>
