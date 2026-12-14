<script lang="ts">
	import { goto } from '$app/navigation';
	import type { PageData } from './$types';
	import { ArrowLeftIcon, FloppyDiskIcon, TrashIcon } from 'phosphor-svelte';
	import MarkdownPreview from '#lib/components/MarkdownPreview.svelte';
	import { getSupabase } from '#lib/supabase/client';
	import { session } from '#lib/stores/session.svelte';
	import { canWrite } from '#lib/auth/roles';
	import { DOC_STATUS_META, DOC_TYPES, DOC_TYPE_META } from '#lib/docs/meta';
	import type { DocumentStatus, DocumentType } from '#lib/types';

	let { data }: { data: PageData } = $props();

	let title = $state(data.doc.title);
	let body = $state(data.doc.body_md);
	let type = $state<DocumentType>(data.doc.type);
	let status = $state<DocumentStatus>(data.doc.status);
	let saving = $state(false);
	let saved = $state(false);
	let error = $state<string | null>(null);

	const canEdit = $derived(canWrite(session.profile?.role));

	async function save(nextStatus: DocumentStatus = status) {
		if (saving || !canEdit) return;
		saving = true;
		error = null;
		saved = false;
		try {
			const { error: updateError } = await getSupabase()
				.from('documents')
				.update({ title: title.trim(), body_md: body, type, status: nextStatus })
				.eq('id', data.doc.id);
			if (updateError) throw new Error(updateError.message);
			status = nextStatus;
			saved = true;
		} catch (err) {
			error = err instanceof Error ? err.message : 'No pudimos guardar el documento.';
		} finally {
			saving = false;
		}
	}

	async function archive() {
		await save('archived');
	}

	async function remove() {
		if (!canEdit) return;
		if (!window.confirm(`¿Archivar definitivamente ${data.doc.code}? Esta acción no se puede deshacer desde la UI.`)) {
			return;
		}
		saving = true;
		error = null;
		try {
			const { error: deleteError } = await getSupabase()
				.from('documents')
				.delete()
				.eq('id', data.doc.id);
			if (deleteError) throw new Error(deleteError.message);
			await goto('/docs');
		} catch (err) {
			error = err instanceof Error ? err.message : 'No pudimos eliminar el documento.';
		} finally {
			saving = false;
		}
	}
</script>

<svelte:head>
	<title>{data.doc.code} · Documentación · FlowDesk</title>
</svelte:head>

<div class="mx-auto w-full max-w-[88rem] animate-rise">
	<a href="/docs" class="btn btn-ghost btn-sm mb-3 gap-1.5 px-2 text-base-content/65">
		<ArrowLeftIcon size={15} />
		Volver a documentación
	</a>

	{#if error}
		<div role="alert" class="alert alert-warning mb-3 text-sm"><span>{error}</span></div>
	{/if}
	{#if saved}
		<div role="status" class="alert alert-success mb-3 py-2 text-xs"><span>Documento guardado.</span></div>
	{/if}

	<header class="mb-4 rounded-2xl border border-base-300 bg-base-100 p-5 shadow-sm">
		<div class="flex flex-wrap items-start justify-between gap-3">
			<div class="min-w-0 flex-1">
				<div class="flex flex-wrap items-center gap-2">
					<span class="badge badge-sm gap-1 border-base-300 bg-base-200/70 px-2 font-mono text-[10px]">
						{data.doc.code}
					</span>
					<span class="badge badge-sm border-base-300 bg-base-200/60 text-[10px]">
						{DOC_TYPE_META[type].short}
					</span>
					<span class="badge badge-sm {DOC_STATUS_META[status].className}">
						{DOC_STATUS_META[status].label}
					</span>
				</div>
				<h1 class="mt-2 font-display text-3xl leading-tight tracking-tight">{title || 'Sin título'}</h1>
				<p class="mt-1 text-xs text-base-content/55">
					{DOC_TYPE_META[type].label} · {data.ownerName} · actualizado
					{new Date(data.doc.updated_at).toLocaleDateString('es-MX')}
				</p>
			</div>
			{#if canEdit}
				<div class="flex flex-wrap gap-2">
					<button type="button" class="btn btn-sm btn-primary gap-1.5" onclick={() => void save()} disabled={saving}>
						{#if saving}<span class="loading loading-spinner loading-xs"></span>{/if}
						<FloppyDiskIcon size={15} />
						{saving ? 'Guardando…' : 'Guardar'}
					</button>
					{#if status !== 'active'}
						<button type="button" class="btn btn-sm btn-ghost" onclick={() => void save('active')} disabled={saving}>
							Publicar
						</button>
					{:else}
						<button type="button" class="btn btn-sm btn-ghost" onclick={() => void archive()} disabled={saving}>
							Archivar
						</button>
					{/if}
					<button
						type="button"
						class="btn btn-sm btn-ghost px-2 text-warning"
						onclick={() => void remove()}
						disabled={saving}
						aria-label="Eliminar documento"
					>
						<TrashIcon size={15} />
					</button>
				</div>
			{/if}
		</div>
	</header>

	<div class="grid gap-4 lg:grid-cols-[1fr_1fr]">
		<section class="rounded-2xl border border-base-300 bg-base-100 shadow-sm">
			<header class="flex items-center justify-between border-b border-base-200 px-4 py-3">
				<h2 class="text-sm font-semibold">Editor Markdown</h2>
				<select
					bind:value={type}
					class="select select-bordered select-xs w-auto bg-base-100"
					disabled={!canEdit}
					aria-label="Tipo de documento"
				>
					{#each DOC_TYPES as option (option)}
						<option value={option}>{DOC_TYPE_META[option].short}</option>
					{/each}
				</select>
			</header>
			<div class="p-3">
				<label class="block">
					<span class="sr-only">Título</span>
					<input
						bind:value={title}
						class="input input-bordered mb-2 w-full bg-base-100 font-display text-lg"
						maxlength={200}
						disabled={!canEdit}
					/>
				</label>
				<textarea
					bind:value={body}
					rows={22}
					class="textarea min-h-[32rem] w-full resize-y rounded-xl border-base-300 bg-base-100 font-mono text-xs leading-relaxed"
					placeholder="# Contenido…"
					disabled={!canEdit}
				></textarea>
				<p class="mt-2 text-[10px] text-base-content/45">
					{body.length} caracteres · Markdown estándar · se guarda en Supabase
				</p>
			</div>
		</section>

		<section class="rounded-2xl border border-base-300 bg-base-100 shadow-sm">
			<header class="flex items-center justify-between border-b border-base-200 px-4 py-3">
				<h2 class="text-sm font-semibold">Vista previa</h2>
				<span class="badge badge-ghost badge-sm text-[10px]">sanitizada</span>
			</header>
			<div class="max-h-[42rem] overflow-y-auto">
				<MarkdownPreview markdown={body} />
			</div>
		</section>
	</div>
</div>
