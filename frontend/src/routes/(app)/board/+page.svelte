<script lang="ts">
	import { invalidateAll } from '$app/navigation';
	import { onMount } from 'svelte';
	import type { RealtimeChannel } from '@supabase/supabase-js';
	import {
		ArrowsClockwiseIcon,
		FunnelIcon,
		GitPullRequestIcon,
		PlusIcon
	} from 'phosphor-svelte';
	import BoardColumn from '#lib/components/BoardColumn.svelte';
	import SkeletonBoard from '#lib/components/SkeletonBoard.svelte';
	import TaskCreateDialog from '#lib/components/TaskCreateDialog.svelte';
	import TaskDetailDialog from '#lib/components/TaskDetailDialog.svelte';
	import FriendlyNotice from '#lib/components/FriendlyNotice.svelte';
	import Mascot from '#lib/components/Mascot.svelte';
	import { apiFetch } from '#lib/api/client';
	import { rubberBand } from '#lib/actions/rubberBand';
	import { getSupabase } from '#lib/supabase/client';
	import { session } from '#lib/stores/session.svelte';
	import { canWrite } from '#lib/auth/roles';
	import type { PageProps } from './$types';
	import type { BoardColumnId, Task, TaskStatus } from '#lib/types';

	let { data }: PageProps = $props();

	const columns: { id: BoardColumnId; title: string; hint: string; accent: string }[] = [
		{ id: 'pending', title: 'Pendiente', hint: 'En espera de retomarse', accent: 'bg-accent' },
		{ id: 'backlog', title: 'Bandeja', hint: 'Ideas sin dueño ni fecha', accent: 'bg-neutral/40' },
		{ id: 'ready', title: 'Listo', hint: 'Criterios y dueño definidos', accent: 'bg-info' },
		{ id: 'in_progress', title: 'En curso', hint: 'WIP 2 lead · 1 desarrollador', accent: 'bg-primary' },
		{ id: 'blocked', title: 'Bloqueado', hint: 'Motivo y edad del bloqueo', accent: 'bg-warning' },
		{ id: 'in_review', title: 'En revisión', hint: 'SLA de 24 h hábiles', accent: 'bg-secondary' },
		{ id: 'done', title: 'Hecho', hint: 'Con PR o evidencia', accent: 'bg-success' }
	];

	const statusLabel: Record<BoardColumnId, string> = {
		pending: 'Pendiente',
		backlog: 'Bandeja',
		ready: 'Listo',
		in_progress: 'En curso',
		blocked: 'Bloqueada',
		in_review: 'En revisión',
		done: 'Hecho'
	};

	let filterOwner = $state('');
	let filterSize = $state('');
	let filterStatus = $state('');
	let draggingId = $state<string | null>(null);
	let busyId = $state<string | null>(null);
	let detailTask = $state<Task | null>(null);
	let detailStatus = $state<TaskStatus | null>(null);
	let createOpen = $state(false);
	let refreshing = $state(false);
	let boardLayout = $state<'all' | 'wrap'>('all');
	let toast = $state<string | null>(null);
	let toastError = $state(false);
	let toastTimer: ReturnType<typeof setTimeout> | null = null;
	let channel: RealtimeChannel | null = null;

	const tasks = $derived((data.tasks ?? []) as Task[]);
	const profiles = $derived(data.profiles ?? []);
	const assignableProfiles = $derived(profiles.filter((profile) => profile.role !== 'patron'));
	const canEdit = $derived(canWrite(session.profile?.role));

	const ownerOptions = $derived([
		{ value: '', label: 'Todos los dueños' },
		...profiles.map((p) => ({ value: p.id, label: p.display_name }))
	]);
	const sizeOptions = [
		{ value: '', label: 'Todos los tamaños' },
		{ value: 'S', label: 'S' },
		{ value: 'M', label: 'M' },
		{ value: 'L', label: 'L' }
	];
	const statusOptions = [
		{ value: '', label: 'Todos los estados' },
		...columns.map((column) => ({ value: column.id, label: column.title }))
	];

	function matchesStatusFilter(task: Task, status: string): boolean {
		if (!status) return true;
		if (status === 'pending') return task.pending;
		return !task.pending && task.status === status;
	}

	const filteredTasks = $derived(
		tasks.filter(
			(task) =>
				(!filterOwner || task.owner_id === filterOwner) &&
				(!filterSize || task.size === filterSize) &&
				matchesStatusFilter(task, filterStatus)
		)
	);
	const activeTasks = $derived(tasks.filter((task) => !task.pending));

	const activeFilterCount = $derived(
		[filterOwner, filterSize, filterStatus].filter((value) => value !== '').length
	);
	const completedCount = $derived(activeTasks.filter((task) => task.status === 'done').length);
	const completionPct = $derived(
		activeTasks.length > 0 ? Math.round((completedCount / activeTasks.length) * 100) : 0
	);

	function clearFilters() {
		filterOwner = '';
		filterSize = '';
		filterStatus = '';
	}

	const ownerName = (ownerId: string | null): string | null => {
		if (!ownerId) return null;
		return profiles.find((profile) => profile.id === ownerId)?.display_name ?? null;
	};

	const stats = $derived.by(() => ({
		inProgress: activeTasks.filter((task) => task.status === 'in_progress').length,
		blocked: activeTasks.filter((task) => task.status === 'blocked').length,
		inReview: activeTasks.filter((task) => task.status === 'in_review').length
	}));

	const wipByOwner = $derived.by(() => {
		const counts = new Map<string, number>();
		for (const task of activeTasks) {
			if (task.status === 'in_progress' && task.owner_id) {
				counts.set(task.owner_id, (counts.get(task.owner_id) ?? 0) + 1);
			}
		}
		return counts;
	});

	const wipSummary = $derived(
		profiles
			.filter((profile) => profile.role !== 'patron')
			.map((profile) => ({
				id: profile.id,
				name: profile.display_name,
				count: wipByOwner.get(profile.id) ?? 0,
				limit: profile.role === 'lead' ? 2 : 1
			}))
	);

	const overloaded = $derived(wipSummary.filter((owner) => owner.count > owner.limit));
	const wipExceeded = $derived(overloaded.length > 0);

	onMount(() => {
		boardLayout = localStorage.getItem('flowdesk.board.layout') === 'wrap' ? 'wrap' : 'all';
		const client = getSupabase();
		channel = client
			.channel('board-tasks')
			.on(
				'postgres_changes',
				{ event: '*', schema: 'public', table: 'tasks' },
				() => {
					void invalidateAll();
				}
			)
			.subscribe();

		return () => {
			if (channel) void client.removeChannel(channel);
			if (toastTimer) clearTimeout(toastTimer);
		};
	});

	function showToast(message: string, isError = false) {
		toast = message;
		toastError = isError;
		if (toastTimer) clearTimeout(toastTimer);
		toastTimer = setTimeout(() => {
			toast = null;
		}, 4500);
	}

	async function refreshBoard() {
		if (refreshing) return;
		refreshing = true;
		try {
			await invalidateAll();
		} finally {
			refreshing = false;
		}
	}

	function setBoardLayout(layout: 'all' | 'wrap') {
		boardLayout = layout;
		localStorage.setItem('flowdesk.board.layout', layout);
	}

	async function setPending(taskId: string, pending: boolean) {
		const task = tasks.find((item) => item.id === taskId);
		if (!task) throw new Error('La tarjeta ya no está en el tablero.');
		await apiFetch(`/api/tasks/${taskId}`, {
			method: 'PUT',
			body: JSON.stringify({
				title: task.title,
				description: task.description,
				ownerId: task.owner_id,
				kind: task.kind,
				size: task.size,
				dueDate: task.due_date,
				prUrl: task.pr_url,
				evidence: task.evidence,
				blockedReason: task.blocked_reason,
				pending
			})
		});
	}

	async function moveTask(taskId: string, target: BoardColumnId) {
		const task = tasks.find((item) => item.id === taskId);
		if (!task || busyId) return;
		if (target === 'pending' ? task.pending : !task.pending && task.status === target) return;

		busyId = taskId;
		try {
			if (target === 'pending') {
				await setPending(taskId, true);
				showToast('Movida a «Pendiente».');
				await invalidateAll();
				return;
			}

			if (task.pending && task.status === target) {
				await setPending(taskId, false);
				showToast(`Movida a «${statusLabel[target]}».`);
				await invalidateAll();
				return;
			}

			await apiFetch(`/api/tasks/${taskId}/transition`, {
				method: 'POST',
				body: JSON.stringify({ status: target })
			});
			if (task.pending) await setPending(taskId, false);
			showToast(`Movida a «${statusLabel[target]}».`);
			await invalidateAll();
		} catch (err) {
			const message = err instanceof Error ? err.message : 'No pudimos mover la tarjeta.';
			showToast(message, true);
			if (target === 'blocked' || target === 'done') {
				detailTask = task;
				detailStatus = target;
			}
		} finally {
			busyId = null;
			draggingId = null;
		}
	}

	function handleDragStart(taskId: string) {
		if (!canEdit) return;
		draggingId = taskId;
	}

	function handleDrop(taskId: string, status: BoardColumnId) {
		void moveTask(taskId, status);
	}
</script>

<svelte:head>
	<title>Tablero · KanBea</title>
</svelte:head>

<section
	class="atlas-hero mb-3 animate-rise px-5 py-4 sm:px-6"
>
	<div class="relative flex flex-col gap-4 lg:flex-row lg:items-end lg:justify-between">
		<div class="flex items-start gap-3">
			<Mascot size={42} mood="happy" class="mt-1 hidden shrink-0 sm:block" />
			<div class="max-w-2xl">
				<h1 class="font-display text-3xl leading-none tracking-tight sm:text-4xl">
					Tablero
				</h1>
				<p class="mt-2 max-w-xl text-[13px] leading-relaxed text-base-content/70">
					Arrastra o abre una tarjeta para moverla con teclado. El detalle edita criterios,
					evidencia y bloqueos.
				</p>
			</div>
		</div>

		<div class="flex flex-wrap items-center gap-2">
			<a
				href="/reviews"
				class="btn btn-ghost border-base-300"
			>
				<GitPullRequestIcon size={16} />
				Revisiones
			</a>
			{#if canEdit}
				<button type="button" class="btn btn-primary gap-1.5" onclick={() => (createOpen = true)}>
					<PlusIcon size={16} weight="bold" />
					Nueva tarjeta
				</button>
			{/if}
			<button
				type="button"
				class="btn btn-ghost border-base-300"
				onclick={() => void refreshBoard()}
				disabled={refreshing}
				aria-label="Actualizar tablero"
			>
				<ArrowsClockwiseIcon size={16} />
				Actualizar
			</button>
		</div>
	</div>

	<div class="relative mt-5 grid gap-0 border-t border-base-300 pt-4 sm:grid-cols-3 sm:divide-x sm:divide-base-300">
		<div class="px-0 py-2 sm:px-5">
			<p class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/65">
				En curso
			</p>
			<p class="mt-1 font-display text-3xl">
				{stats.inProgress}<span class="ml-1 text-sm font-normal text-base-content/60">/ 3</span>
			</p>
			<p class="mt-1 text-[11px] text-base-content/65">WIP del equipo</p>
		</div>
		<div class="px-0 py-2 sm:px-5">
			<p class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/65">
				Bloqueados
			</p>
			<p class="mt-1 font-display text-3xl">{stats.blocked}</p>
			<p class="mt-1 text-[11px] text-base-content/65">Con motivo visible</p>
		</div>
		<div class="px-0 py-2 sm:px-5">
			<p class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/65">
				En revisión
			</p>
			<p class="mt-1 font-display text-3xl">{stats.inReview}</p>
			<p class="mt-1 text-[11px] text-base-content/65">SLA de 24 h hábiles</p>
		</div>
	</div>

	<div
		class="relative mt-4 flex flex-wrap items-center gap-3 border-t border-base-300 pt-4 text-[11px] text-base-content/65"
	>
		<span class="font-semibold uppercase tracking-[0.16em]">Avance del equipo</span>
		<div class="h-1.5 min-w-32 flex-1 overflow-hidden rounded-full bg-base-300">
			<div
				class="h-full rounded-full bg-accent transition-[width] duration-500 ease-out"
				style={`width: ${completionPct}%`}
				role="progressbar"
				aria-label="Tarjetas cerradas"
				aria-valuemin="0"
				aria-valuemax="100"
				aria-valuenow={completionPct}
			></div>
		</div>
		<span>{completedCount} de {activeTasks.length} cerradas</span>
	</div>

	{#if data.charter}
		<div class="relative mt-3 flex flex-wrap items-center gap-3 border-t border-base-300 pt-3">
			<div class="min-w-0 flex-1">
				<p class="text-[10px] font-semibold uppercase tracking-[0.16em] text-primary">Acuerdo vigente</p>
				<h2 id="charter-title" class="mt-0.5 font-display text-base leading-tight">{data.charter.title}</h2>
				<p class="mt-0.5 line-clamp-1 text-xs text-base-content/70">{data.charter.body_md.replace(/[#*_>`]/g, '').slice(0, 220)}</p>
			</div>
			<a class="btn btn-ghost btn-sm border-base-300" href={`/docs/${data.charter.id}`}>Leer completo</a>
		</div>
	{/if}
</section>

{#if data.loadError}
	<div class="mb-4">
		<FriendlyNotice
			title="No pudimos abrir el tablero"
			message="Revisa tu conexión o vuelve a intentarlo en unos segundos."
			detail={data.loadError}
		/>
	</div>
{/if}

{#if session.profile?.role === 'patron'}
	<div class="alert alert-info mb-4 items-start text-sm">
		<span>
			<strong>Vista del patrón.</strong> En Métricas verás aquí métricas agregadas y SLA, sin detalle
			individual de tareas.
		</span>
	</div>
{:else}
	<details
		class="collapse collapse-arrow mb-4 border border-base-300 bg-base-100 shadow-sm"
		open={activeFilterCount > 0}
	>
		<summary
			class="collapse-title flex min-h-0 cursor-pointer flex-wrap items-center gap-2 p-3 pr-10 text-sm font-medium sm:p-4 sm:pr-10"
		>
			<FunnelIcon size={14} class="text-primary" />
			<span>Filtros</span>
			{#if activeFilterCount > 0}
				<span class="badge badge-sm badge-primary">{activeFilterCount}</span>
			{/if}
			<span class="ml-auto text-xs font-normal text-base-content/70">
				Opcional · reduce el ruido del tablero
			</span>
		</summary>
		<div class="collapse-content px-3 pb-4 pt-0 sm:px-4">
			{#if activeFilterCount > 0}
				<div class="mb-3 flex justify-end">
					<button type="button" class="btn btn-ghost btn-xs" onclick={clearFilters}>
						Limpiar filtros
					</button>
				</div>
			{/if}
			<div class="grid gap-3 sm:grid-cols-3">
				<label class="block">
					<span class="mb-1 block text-xs font-medium text-base-content/70">Dueño</span>
					<select id="filter-owner" bind:value={filterOwner} class="select select-bordered w-full bg-base-100">
						{#each ownerOptions as option (option.value)}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
				</label>
				<label class="block">
					<span class="mb-1 block text-xs font-medium text-base-content/70">Tamaño</span>
					<select id="filter-size" bind:value={filterSize} class="select select-bordered w-full bg-base-100">
						{#each sizeOptions as option (option.value)}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
				</label>
				<label class="block">
					<span class="mb-1 block text-xs font-medium text-base-content/70">Estado</span>
					<select id="filter-status" bind:value={filterStatus} class="select select-bordered w-full bg-base-100">
						{#each statusOptions as option (option.value)}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
				</label>
			</div>
		</div>
	</details>

	{#if wipExceeded}
		<div role="alert" class="alert alert-warning mb-4 items-start text-sm">
			<div>
				<p class="font-semibold">WIP excedido</p>
				<p class="mt-1">
					{#each overloaded as owner (owner.id)}
						<span class="mr-3">{owner.name}: {owner.count}/{owner.limit}</span>
					{/each}
					Mueve una tarjeta a «Listo» o «Bloqueado» antes de iniciar otra.
				</p>
			</div>
		</div>
	{:else}
		<div class="mb-4 flex flex-wrap gap-2">
			{#each wipSummary as owner (owner.id)}
				<span class="badge badge-lg border-base-300 bg-base-100/70 text-[11px] font-medium text-base-content/70">
					{owner.name}: {owner.count}/{owner.limit} en curso
				</span>
			{/each}
		</div>
	{/if}

	<div class="mb-3 flex flex-wrap items-center justify-between gap-2">
		<p class="text-xs text-base-content/70">
			<span class="font-semibold text-base-content/70">Columnas</span>
			· {columns.length} en orden
		</p>
		<div class="join" role="group" aria-label="Disposición del tablero">
			<button
				type="button"
				class="btn btn-xs join-item {boardLayout === 'all' ? 'btn-active' : 'btn-ghost'}"
				aria-pressed={boardLayout === 'all'}
				onclick={() => setBoardLayout('all')}
			>
				Todas en fila
			</button>
			<button
				type="button"
				class="btn btn-xs join-item {boardLayout === 'wrap' ? 'btn-active' : 'btn-ghost'}"
				aria-pressed={boardLayout === 'wrap'}
				onclick={() => setBoardLayout('wrap')}
			>
				En bloques
			</button>
		</div>
	</div>

	{#if refreshing}
		<SkeletonBoard />
	{:else}
		<div class="overflow-x-auto pb-2" use:rubberBand>
			<div
				class="grid gap-3 {boardLayout === 'all'
					? 'min-w-[1380px] grid-cols-7'
					: 'grid-cols-1 sm:grid-cols-2 xl:grid-cols-3'}"
			>
				{#each columns as column (column.id)}
			<BoardColumn
				title={column.title}
				hint={column.hint}
				status={column.id}
				accent={column.accent}
				tasks={filteredTasks.filter((task) =>
					column.id === 'pending'
						? task.pending
						: !task.pending && task.status === column.id
				)}
				{ownerName}
				limit={column.id === 'in_progress' ? 3 : null}
				{draggingId}
				{canEdit}
				{busyId}
				onOpen={(task) => {
					detailTask = task;
					detailStatus = null;
				}}
				onDrop={handleDrop}
					onDragStart={handleDragStart}
					onDragEnd={() => (draggingId = null)}
				/>
			{/each}
			</div>
		</div>
	{/if}

	{#if canEdit && tasks.length === 0}
		<div class="alert alert-info mt-4 items-start text-sm">
			<span>
				<strong>El tablero está vacío.</strong> Crea la primera tarjeta con «Nueva tarjeta».
			</span>
		</div>
	{/if}
{/if}

{#if toast}
	<div class="toast toast-end z-50">
 		<div
			role="status"
			class="alert {toastError
				? 'alert-warning animate-shake'
				: 'alert-success animate-slide-right'} max-w-sm text-sm shadow-xl"
		>
			{#if !toastError}
				<Mascot size={28} mood="happy" />
			{/if}
			<span>{toast}</span>
		</div>
	</div>
{/if}

{#if createOpen}
	<TaskCreateDialog
		profiles={assignableProfiles}
		defaultOwnerId={session.profile?.id ?? ''}
		onClose={() => (createOpen = false)}
		onSaved={() => {
			createOpen = false;
			showToast('Listo: la tarjeta ya está en el tablero.');
			void invalidateAll();
		}}
	/>
{/if}

{#if detailTask}
	<TaskDetailDialog
		task={detailTask}
		profiles={assignableProfiles}
		canDeleteCriteria={session.profile?.role === 'lead'}
		initialStatus={detailStatus}
		onClose={() => {
			detailTask = null;
			detailStatus = null;
		}}
		onSaved={() => {
			detailTask = null;
			detailStatus = null;
			showToast('Tarjeta actualizada.');
			void invalidateAll();
		}}
	/>
{/if}
