<script lang="ts">
	import { onMount, untrack } from 'svelte';
	import { apiFetch } from '#lib/api/client';
	import { getSupabase } from '#lib/supabase/client';
	import type { Profile, Task, TaskSize, TaskStatus } from '#lib/types';

	let {
		task,
		profiles,
		initialStatus = null,
		canDeleteCriteria = false,
		onClose,
		onSaved
	}: {
		task: Task;
		profiles: Profile[];
		initialStatus?: TaskStatus | null;
		canDeleteCriteria?: boolean;
		onClose: () => void;
		onSaved: () => void;
	} = $props();

	type DraftCriterion = { id: string | null; text: string; checked: boolean; sort_order: number };

	let dialogEl = $state<HTMLDialogElement | null>(null);
	let title = $state(untrack(() => task.title));
	let description = $state(untrack(() => task.description));
	let ownerId = $state(untrack(() => task.owner_id ?? ''));
	let size = $state<TaskSize>(untrack(() => task.size));
	let dueDate = $state(untrack(() => task.due_date ?? ''));
	let status = $state<TaskStatus>(untrack(() => initialStatus ?? task.status));
	let prUrl = $state(untrack(() => task.pr_url ?? ''));
	let evidence = $state(untrack(() => task.evidence ?? ''));
	let pending = $state(untrack(() => task.pending));
	let blockedReason = $state(untrack(() => task.blocked_reason ?? ''));
	let criteria = $state<DraftCriterion[]>([]);
	let newCriterion = $state('');
	let removedIds = $state<string[]>([]);
	let loadingCriteria = $state(true);
	let saving = $state(false);
	let confirmArchive = $state(false);
	let error = $state<string | null>(null);

	const statusOptions = [
		{ value: 'backlog', label: 'Bandeja' },
		{ value: 'ready', label: 'Listo' },
		{ value: 'in_progress', label: 'En curso' },
		{ value: 'blocked', label: 'Bloqueada' },
		{ value: 'in_review', label: 'En revisión' },
		{ value: 'done', label: 'Hecho' }
	] as const;

	const sizeOptions = [
		{ value: 'S', label: 'S · 1-2 h' },
		{ value: 'M', label: 'M · medio día' },
		{ value: 'L', label: 'L · 1 día o más' }
	] as const;

	const ownerOptions = $derived([
		{ value: '', label: 'Sin dueño' },
		...profiles.map((profile) => ({ value: profile.id, label: profile.display_name }))
	]);

	onMount(() => {
		dialogEl?.showModal();
		void loadCriteria();
	});

	async function loadCriteria() {
		const supabase = getSupabase();
		const { data, error: loadError } = await supabase
			.from('task_criteria')
			.select('id, text, checked, sort_order')
			.eq('task_id', task.id)
			.order('sort_order', { ascending: true });

		if (loadError) {
			error = `No pudimos cargar los criterios: ${loadError.message}`;
		} else {
			criteria = (data ?? []).map((row) => ({
				id: row.id,
				text: row.text,
				checked: row.checked,
				sort_order: row.sort_order
			}));
		}
		loadingCriteria = false;
	}

	function addCriterion() {
		const text = newCriterion.trim();
		if (!text) return;
		criteria.push({ id: null, text, checked: false, sort_order: criteria.length });
		newCriterion = '';
	}

	function removeCriterion(index: number) {
		const [removed] = criteria.splice(index, 1);
		if (removed?.id) removedIds.push(removed.id);
	}

	function validate(): boolean {
		const trimmedTitle = title.trim();
		if (trimmedTitle.length < 3) {
			error = 'El título debe tener al menos 3 caracteres.';
			return false;
		}
		if (status === 'in_progress' && !ownerId) {
			error = 'Para pasar a «En curso» hace falta un dueño.';
			return false;
		}
		if (status === 'blocked' && blockedReason.trim().length === 0) {
			error = 'Una tarjeta bloqueada necesita un motivo.';
			return false;
		}
		if (status === 'done' && !prUrl.trim() && !evidence.trim()) {
			error = 'Para cerrar hace falta un PR o una evidencia.';
			return false;
		}
		return true;
	}

	async function saveCriteria() {
		const supabase = getSupabase();

		for (const [index, criterion] of criteria.entries()) {
			const text = criterion.text.trim();
			if (!text) continue;
			if (criterion.id) {
				const { error: updateError } = await supabase
					.from('task_criteria')
					.update({ text, checked: criterion.checked, sort_order: index })
					.eq('id', criterion.id);
				if (updateError) throw new Error(updateError.message);
			} else {
				const { error: insertError } = await supabase.from('task_criteria').insert({
					task_id: task.id,
					text,
					checked: criterion.checked,
					sort_order: index
				});
				if (insertError) throw new Error(insertError.message);
			}
		}

		if (removedIds.length > 0 && !canDeleteCriteria) {
			throw new Error('Solo el lead puede quitar criterios.');
		}
		for (const id of removedIds) {
			const { error: deleteError } = await supabase.from('task_criteria').delete().eq('id', id);
			if (deleteError) throw new Error(deleteError.message);
		}
	}

	async function save(event: SubmitEvent) {
		event.preventDefault();
		if (saving) return;
		error = null;
		if (!validate()) return;

		saving = true;
		try {
			await saveCriteria();
			await apiFetch(`/api/tasks/${task.id}`, {
				method: 'PUT',
				body: JSON.stringify({
					title: title.trim(),
					description: description.trim(),
					ownerId: ownerId || null,
					size,
					dueDate: dueDate || null,
					prUrl: prUrl.trim() || null,
					evidence: evidence.trim() || null,
					pending,
					blockedReason: status === 'blocked' ? blockedReason.trim() : null
				})
			});

			if (status !== task.status) {
				await apiFetch(`/api/tasks/${task.id}/transition`, {
					method: 'POST',
					body: JSON.stringify({
						status,
						blockedReason: status === 'blocked' ? blockedReason.trim() : null
					})
				});
			}

			onSaved();
			dialogEl?.close();
		} catch (err) {
			error = err instanceof Error ? err.message : 'No pudimos guardar la tarjeta.';
		} finally {
			saving = false;
		}
	}

	async function archive() {
		if (!confirmArchive) {
			confirmArchive = true;
			return;
		}
		saving = true;
		error = null;
		try {
			await apiFetch(`/api/tasks/${task.id}/archive`, { method: 'POST' });
			onSaved();
			dialogEl?.close();
		} catch (err) {
			error = err instanceof Error ? err.message : 'No pudimos archivar la tarjeta.';
			confirmArchive = false;
		} finally {
			saving = false;
		}
	}
</script>

<dialog
	bind:this={dialogEl}
	class="modal modal-bottom sm:modal-middle"
	aria-labelledby="detail-title"
	onclose={onClose}
>
	<form class="modal-box max-w-3xl overflow-hidden border border-base-300 bg-base-100 p-0" onsubmit={save}>
		<header class="flex items-start justify-between gap-4 border-b border-base-200 px-5 py-4">
			<div class="min-w-0">
				<div class="flex flex-wrap items-center gap-2">
					<span class="badge badge-outline font-mono text-[10px] text-base-content/70">{task.code}</span>
					<span class="badge badge-ghost badge-sm">Editar</span>
				</div>
				<h2 id="detail-title" class="mt-2 truncate font-display text-2xl tracking-tight text-base-content">
					{task.title}
				</h2>
			</div>
			<button
				type="button"
				class="btn btn-ghost btn-sm btn-circle"
				aria-label="Cerrar"
				onclick={() => dialogEl?.close()}
				disabled={saving}
			>
				✕
			</button>
		</header>

		<div class="modal-scroll max-h-[68vh] space-y-4 overflow-y-auto px-5 py-4">
			{#if error}
				<div role="alert" class="alert alert-warning text-sm">
					<span>{error}</span>
				</div>
			{/if}

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">Título</span>
				<input bind:value={title} maxlength={200} class="input input-bordered w-full bg-base-100" />
			</label>

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">
					Descripción y criterios de aceptación
				</span>
				<textarea
					bind:value={description}
					rows={4}
					maxlength={10000}
					class="textarea textarea-bordered w-full bg-base-100 leading-relaxed"
				></textarea>
			</label>

			<div class="grid gap-4 sm:grid-cols-2">
				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">Dueño único</span>
					<select bind:value={ownerId} class="select select-bordered w-full bg-base-100">
						{#each ownerOptions as option (option.value)}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
				</label>

				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">Tamaño</span>
					<select bind:value={size} class="select select-bordered w-full bg-base-100">
						{#each sizeOptions as option (option.value)}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
				</label>
			</div>

			<label class="flex items-center gap-2 text-sm text-base-content/80">
				<input type="checkbox" bind:checked={pending} class="checkbox checkbox-primary checkbox-sm" />
				<span>Pendiente <span class="text-xs text-base-content/60">(mientras esté marcada, vive en su propia columna)</span></span>
			</label>

			<div class="grid gap-4 sm:grid-cols-2">
				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">Fecha compromiso</span>
					<input type="date" bind:value={dueDate} class="input input-bordered w-full bg-base-100" />
				</label>

				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">Estado</span>
					<select bind:value={status} class="select select-bordered w-full bg-base-100">
						{#each statusOptions as option (option.value)}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
				</label>
			</div>

			{#if status === 'blocked' || task.status === 'blocked'}
				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">Motivo del bloqueo</span>
					<textarea
						bind:value={blockedReason}
						rows={2}
						maxlength={1000}
						class="textarea textarea-bordered w-full bg-base-100"
						placeholder="Qué falta y quién puede desbloquearlo…"
					></textarea>
				</label>
			{/if}

			<div class="grid gap-4 sm:grid-cols-2">
				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">
						PR / enlace de revisión
					</span>
					<input
						bind:value={prUrl}
						type="url"
						maxlength={500}
						class="input input-bordered w-full bg-base-100"
						placeholder="https://github.com/…"
					/>
				</label>

				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">Evidencia</span>
					<input
						bind:value={evidence}
						maxlength={2000}
						class="input input-bordered w-full bg-base-100"
						placeholder="Commit, captura o enlace"
					/>
				</label>
			</div>

			<section class="rounded-2xl border border-base-300 bg-base-200/35 p-4">
				<div class="mb-3 flex items-center justify-between gap-2">
					<h3 class="text-sm font-semibold text-base-content">Criterios de aceptación</h3>
					<span class="badge badge-ghost badge-sm font-mono">{criteria.length}</span>
				</div>

				{#if loadingCriteria}
					<div class="space-y-2" role="status" aria-label="Cargando criterios">
						{#each Array(2) as _}
							<div class="skeleton h-9 w-full"></div>
						{/each}
					</div>
				{:else if criteria.length === 0}
					<p class="text-xs text-base-content/70">
						Todavía no hay criterios. Añade el primero para que la tarjeta sea accionable.
					</p>
				{:else}
					<ul class="space-y-1.5">
						{#each criteria as criterion, index (criterion.id ?? `nuevo-${index}`)}
							<li class="flex items-start gap-2 rounded-lg px-1 py-1 hover:bg-base-100/70">
								<input
									type="checkbox"
									bind:checked={criterion.checked}
									class="checkbox checkbox-primary checkbox-sm mt-0.5"
								/>
								<span class="flex-1 text-sm leading-snug text-base-content/80">{criterion.text}</span>
								{#if canDeleteCriteria}
									<button
										type="button"
										class="btn btn-ghost btn-xs text-error"
										aria-label={`Quitar criterio ${criterion.text}`}
										onclick={() => removeCriterion(index)}
									>
										Quitar
									</button>
								{/if}
							</li>
						{/each}
					</ul>
				{/if}

				<div class="mt-3 flex gap-2">
					<input
						bind:value={newCriterion}
						placeholder="Nuevo criterio…"
						class="input input-bordered input-sm flex-1 bg-base-100"
						onkeydown={(event) => {
							if (event.key === 'Enter') {
								event.preventDefault();
								addCriterion();
							}
						}}
					/>
					<button type="button" class="btn btn-secondary btn-sm" onclick={addCriterion}>Añadir</button>
				</div>
			</section>

			<div class="flex flex-wrap items-center gap-2 border-t border-base-200 pt-4">
				<button type="button" class="btn btn-warning btn-outline btn-sm" onclick={archive} disabled={saving}>
					{confirmArchive ? 'Confirmar archivo' : 'Archivar tarjeta'}
				</button>
				{#if confirmArchive}
					<span class="text-xs text-base-content/65">Se quitará del tablero; no se borra de la base.</span>
				{/if}
			</div>
		</div>

		<footer class="modal-actions modal-action m-0 border-t border-base-200 bg-base-200/30 px-5 py-4">
			<button type="button" class="btn btn-ghost" onclick={() => dialogEl?.close()} disabled={saving}>
				Cancelar
			</button>
			<button type="submit" class="btn btn-primary" disabled={saving}>
				{#if saving}
					<span class="loading loading-spinner loading-xs" aria-hidden="true"></span>
				{/if}
				{saving ? 'Guardando…' : 'Guardar'}
			</button>
		</footer>
	</form>

	<form method="dialog" class="modal-backdrop">
		<button aria-label="Cerrar">close</button>
	</form>
</dialog>
