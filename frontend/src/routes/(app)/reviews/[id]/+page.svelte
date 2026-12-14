<script lang="ts">
	import { invalidateAll } from '$app/navigation';
	import type { PageData } from './$types';
	import {
		ArrowLeftIcon,
		CheckCircleIcon,
		GitPullRequestIcon,
		InfoIcon,
		XCircleIcon
	} from 'phosphor-svelte';
	import { getSupabase } from '#lib/supabase/client';
	import { session } from '#lib/stores/session.svelte';
	import { canWrite } from '#lib/auth/roles';
	import {
		buildChecklist,
		checklistProgress,
		parseChecklist,
		REVIEW_RESULT_META,
		REVIEW_STATUS_META,
		reviewTemplate
	} from '#lib/reviews/templates';
	import type { ChecklistItem, ChecklistResult, ReviewStatus } from '#lib/types';

	let { data }: { data: PageData } = $props();

	const savedItems = parseChecklist(data.review.checklist);
	let items = $state<ChecklistItem[]>(
		savedItems.length ? savedItems : buildChecklist(data.review.review_type)
	);
	let notes = $state(data.review.notes ?? '');
	let artifactName = $state(data.review.artifact_name ?? '');
	let prUrl = $state(data.review.pr_url ?? '');
	let complexity = $state(data.review.complexity ?? 0);
	let saving = $state(false);
	let saved = $state(false);
	let error = $state<string | null>(null);

	const template = $derived(reviewTemplate(data.review.review_type));
	const progress = $derived(checklistProgress(items));
	const canEdit = $derived(canWrite(session.profile?.role));
	const counts = $derived({
		si: items.filter((item) => item.result === 'si').length,
		no: items.filter((item) => item.result === 'no').length,
		na: items.filter((item) => item.result === 'na').length
	});

	function setResult(item: ChecklistItem, result: ChecklistResult) {
		item.result = result;
		saved = false;
	}

	async function persist(nextStatus: ReviewStatus = data.review.status, nextResult = data.review.result) {
		if (saving || !canEdit) return;
		saving = true;
		error = null;
		saved = false;
		try {
			const { error: updateError } = await getSupabase()
				.from('reviews')
				.update({
					artifact_name: artifactName.trim() || null,
					pr_url: prUrl.trim() || null,
					complexity,
					status: nextStatus,
					result: nextResult,
					checklist: items,
					notes: notes.trim() || null
				})
				.eq('id', data.review.id);
			if (updateError) throw new Error(updateError.message);
			saved = true;
			await invalidateAll();
		} catch (err) {
			error = err instanceof Error ? err.message : 'No pudimos guardar la revisión.';
		} finally {
			saving = false;
		}
	}

	async function accept() {
		await persist('approved', 'accepted');
	}

	async function reject() {
		await persist('changes_requested', 'rejected');
	}
</script>

<svelte:head>
	<title>{data.review.code} · Revisión · FlowDesk</title>
</svelte:head>

<div class="mx-auto w-full max-w-5xl animate-rise">
	<a href="/reviews" class="btn btn-ghost btn-sm mb-3 gap-1.5 px-2 text-base-content/65">
		<ArrowLeftIcon size={15} />
		Volver a revisiones
	</a>

	<header class="mb-4 rounded-2xl border border-base-300 bg-base-100 p-5 shadow-sm">
		<div class="flex flex-wrap items-start justify-between gap-3">
			<div class="min-w-0">
				<div class="flex flex-wrap items-center gap-2">
					<span class="badge badge-sm gap-1 border-base-300 bg-base-200/70 px-2 font-mono text-[10px]">
						{data.review.code}
					</span>
					<span class="badge badge-sm border-base-300 bg-base-200/60 text-[10px]">{template.short}</span>
					<span class="badge badge-sm {REVIEW_STATUS_META[data.review.status].className}">
						{REVIEW_STATUS_META[data.review.status].label}
					</span>
					<span class="badge badge-sm {REVIEW_RESULT_META[data.review.result].className}">
						{REVIEW_RESULT_META[data.review.result].label}
					</span>
				</div>
				<h1 class="mt-2 font-display text-3xl tracking-tight">
					{artifactName || data.task?.title || 'Revisión por par'}
				</h1>
				<p class="mt-1 text-xs text-base-content/55">
					{template.label} · revisa {data.reviewerName} · pide {data.requesterName}
					{#if data.task}· <a class="link link-hover text-primary" href="/board">{data.task.code}</a>{/if}
				</p>
			</div>
			<div class="flex flex-wrap gap-2">
				{#if canEdit}
					<button type="button" class="btn btn-sm btn-ghost" onclick={() => void persist()} disabled={saving}>
						{#if saving}<span class="loading loading-spinner loading-xs"></span>{/if}
						{saving ? 'Guardando…' : 'Guardar'}
					</button>
					<button type="button" class="btn btn-sm btn-success gap-1" onclick={() => void accept()} disabled={saving}>
						<CheckCircleIcon size={15} weight="fill" />
						Aceptar
					</button>
					<button type="button" class="btn btn-sm btn-warning gap-1" onclick={() => void reject()} disabled={saving}>
						<XCircleIcon size={15} weight="fill" />
						Rechazar
					</button>
				{/if}
			</div>
		</div>
		{#if saved}
			<div role="status" class="alert alert-success mt-3 py-2 text-xs">
				<span>Cambios guardados.</span>
			</div>
		{/if}
		{#if error}
			<div role="alert" class="alert alert-warning mt-3 py-2 text-xs"><span>{error}</span></div>
		{/if}
	</header>

	<div class="grid gap-4 lg:grid-cols-[1fr_19rem]">
		<section class="rounded-2xl border border-base-300 bg-base-100 shadow-sm">
			<header class="flex flex-wrap items-center justify-between gap-2 border-b border-base-200 px-4 py-3">
				<div>
					<h2 class="text-sm font-semibold">Checklist de revisión</h2>
					<p class="text-[11px] text-base-content/55">
						{progress.done}/{progress.total} puntos evaluados · {progress.pct}%
					</p>
				</div>
				<div class="flex items-center gap-1.5 text-[10px]">
					<span class="badge badge-success badge-sm">{counts.si} sí</span>
					<span class="badge badge-warning badge-sm">{counts.no} no</span>
					<span class="badge badge-ghost badge-sm">{counts.na} n/a</span>
				</div>
			</header>

			<div class="h-1 w-full bg-base-200">
				<div class="h-full bg-primary transition-all duration-500" style={`width: ${progress.pct}%`}></div>
			</div>

			<ul class="divide-y divide-base-200">
				{#each items as item, index (item.id)}
					<li class="px-4 py-3">
						<div class="flex items-start gap-3">
							<span class="mt-0.5 font-mono text-[10px] text-base-content/35">{String(index + 1).padStart(2, '0')}</span>
							<div class="min-w-0 flex-1">
								<p class="text-[13px] leading-snug text-base-content/85">{item.label}</p>
								<div class="mt-2 flex flex-wrap items-center gap-1.5">
									<div class="join">
										<button
											type="button"
											class="btn btn-xs join-item {item.result === 'si' ? 'btn-success' : 'btn-ghost border-base-300'}"
											onclick={() => setResult(item, 'si')}
											disabled={!canEdit}
											aria-pressed={item.result === 'si'}>Sí</button
										>
										<button
											type="button"
											class="btn btn-xs join-item {item.result === 'no' ? 'btn-warning' : 'btn-ghost border-base-300'}"
											onclick={() => setResult(item, 'no')}
											disabled={!canEdit}
											aria-pressed={item.result === 'no'}>No</button
										>
										<button
											type="button"
											class="btn btn-xs join-item {item.result === 'na' ? 'btn-neutral' : 'btn-ghost border-base-300'}"
											onclick={() => setResult(item, 'na')}
											disabled={!canEdit}
											aria-pressed={item.result === 'na'}>N/A</button
										>
									</div>
									<input
										bind:value={item.observation}
										class="input input-bordered input-xs h-7 min-w-40 flex-1 bg-base-100 text-[11px]"
										placeholder="Observación (opcional)"
										disabled={!canEdit}
									/>
								</div>
							</div>
						</div>
					</li>
				{/each}
			</ul>
		</section>

		<aside class="space-y-4">
			<section class="rounded-2xl border border-base-300 bg-base-100 p-4 shadow-sm">
				<h2 class="text-sm font-semibold">Datos de la revisión</h2>
				<div class="mt-3 space-y-3">
					<label class="block">
						<span class="mb-1 block text-[11px] font-medium text-base-content/65">Artefacto</span>
						<input bind:value={artifactName} class="input input-bordered input-sm w-full bg-base-100" disabled={!canEdit} />
					</label>
					<label class="block">
						<span class="mb-1 block text-[11px] font-medium text-base-content/65">PR / referencia</span>
						<input bind:value={prUrl} class="input input-bordered input-sm w-full bg-base-100" disabled={!canEdit} />
					</label>
					<label class="block">
						<span class="mb-1 block text-[11px] font-medium text-base-content/65">Complejidad</span>
						<input
							type="number"
							min="0"
							max="100"
							bind:value={complexity}
							class="input input-bordered input-sm w-full bg-base-100"
							disabled={!canEdit}
						/>
					</label>
				</div>
				{#if data.review.completed_at}
					<p class="mt-3 text-[11px] text-base-content/55">
						Completada: {new Date(data.review.completed_at).toLocaleString('es-MX')}
					</p>
				{/if}
			</section>

			<section class="rounded-2xl border border-base-300 bg-base-100 p-4 shadow-sm">
				<h2 class="flex items-center gap-1.5 text-sm font-semibold">
					<GitPullRequestIcon size={15} />
					Notas
				</h2>
				<textarea
					bind:value={notes}
					rows={6}
					class="textarea textarea-bordered mt-2 w-full bg-base-100 text-xs leading-relaxed"
					placeholder="Hallazgos, acuerdos o siguiente paso…"
					disabled={!canEdit}
				></textarea>
				<p class="mt-2 flex items-start gap-1.5 text-[10px] leading-relaxed text-base-content/45">
					<InfoIcon size={12} class="mt-0.5 shrink-0" />
					Las notas no se muestran al patrón. El PR y el código se revisan en GitHub.
				</p>
			</section>
		</aside>
	</div>
</div>
