<script lang="ts">
	import {
		ArrowUpRightIcon,
		CalendarBlankIcon,
		DotsSixVerticalIcon,
		GitPullRequestIcon,
		WarningIcon
	} from 'phosphor-svelte';
	import KindIcon from '#lib/components/KindIcon.svelte';
	import { taskKindMeta, type Task } from '#lib/types';

	let {
		task,
		ownerName,
		dragging = false,
		busy = false,
		canEdit = false,
		onOpen,
		onDragStart,
		onDragEnd
	}: {
		task: Task;
		ownerName: string | null;
		dragging?: boolean;
		busy?: boolean;
		canEdit?: boolean;
		onOpen: () => void;
		onDragStart: () => void;
		onDragEnd: () => void;
	} = $props();

	const kind = $derived(taskKindMeta(task.kind));
	const due = $derived(task.due_date ? new Date(`${task.due_date}T12:00:00`) : null);
	const dueLabel = $derived(
		due ? due.toLocaleDateString('es-MX', { day: '2-digit', month: 'short' }) : null
	);
	const overdue = $derived(!!due && task.status !== 'done' && due.getTime() < Date.now());
	const blockedDays = $derived(
		task.blocked_since
			? Math.max(0, Math.floor((Date.now() - new Date(task.blocked_since).getTime()) / 86_400_000))
			: null
	);

	function handleDragStart(event: DragEvent) {
		if (!canEdit || busy) {
			event.preventDefault();
			return;
		}
		event.dataTransfer?.setData('text/plain', task.id);
		if (event.dataTransfer) event.dataTransfer.effectAllowed = 'move';
		onDragStart();
	}
</script>

<article
	class="card card-compact card-lift group relative min-w-0 shrink-0 overflow-hidden border-4 border-base-300 bg-base-100 shadow-sm transition-[border-color,box-shadow,transform] duration-300 ease-in-out {dragging
		? 'border-base-content/60 opacity-50'
		: 'hover:border-base-content/30'} {busy
		? 'pointer-events-none opacity-60'
		: ''}"
	draggable={canEdit && !busy}
	ondragstart={handleDragStart}
	ondragend={onDragEnd}
	data-task-id={task.id}
	aria-busy={busy}
>
	<div class="card-body gap-2 p-3">
		<div class="flex items-center justify-between gap-2">
			<span class="badge badge-sm gap-1 border-base-300 bg-base-200/70 font-mono text-[10px] text-base-content/70">
				<KindIcon kind={task.kind} size={12} />
				{task.code}
			</span>
			<div class="flex items-center gap-1">
				{#if canEdit}
					<span class="text-base-content/25" aria-hidden="true">
						<DotsSixVerticalIcon size={15} weight="bold" />
					</span>
				{/if}
			</div>
		</div>

		<button
			type="button"
			class="block w-full text-left"
			onclick={onOpen}
			aria-label={`Abrir tarea ${task.code}: ${task.title}`}
		>
			<span class="line-clamp-2 text-[13px] font-semibold leading-snug text-base-content transition-colors group-hover:text-primary">
				{task.title}
			</span>
		</button>

		{#if task.description}
			<p class="line-clamp-2 text-[11px] leading-relaxed text-base-content/70">{task.description}</p>
		{/if}

		<div class="flex flex-wrap items-center gap-1.5 text-[10px]">
			<span class="badge badge-ghost badge-sm gap-1 px-1.5">
				{kind.prefix}
			</span>
			<span class="badge badge-ghost badge-sm">{task.size}</span>
			{#if task.pending}
				<span class="badge badge-warning badge-sm">Pendiente</span>
			{/if}
			{#if task.status === 'blocked'}
				<span class="badge badge-warning badge-sm gap-1">
					<WarningIcon size={11} weight="fill" />
					{blockedDays ?? 0} d
				</span>
			{/if}
			{#if task.pr_url}
				<a
					href={task.pr_url}
					target="_blank"
					rel="noreferrer"
					class="badge badge-outline badge-sm gap-1 border-base-300 text-primary"
					aria-label={`Abrir PR de ${task.code}`}
					onclick={(event) => event.stopPropagation()}
				>
					<GitPullRequestIcon size={11} />
					PR
					<ArrowUpRightIcon size={10} />
				</a>
			{/if}
		</div>

		{#if task.status === 'blocked' && task.blocked_reason}
			<p class="rounded-lg bg-warning/15 px-2 py-1 text-[10px] leading-snug text-base-content/75">
				{task.blocked_reason}
			</p>
		{/if}

		<div class="mt-auto flex items-center justify-between gap-2 border-t border-base-200 pt-1.5 text-[10px] text-base-content/70">
			<span class="flex min-w-0 items-center gap-1.5">
				<span class="h-1.5 w-1.5 shrink-0 rounded-full bg-primary/50" aria-hidden="true"></span>
				<span class="truncate">{ownerName ?? 'Sin dueño'}</span>
			</span>
			{#if dueLabel}
				<span class="flex items-center gap-1 {overdue ? 'text-error' : 'text-base-content/70'}">
					<CalendarBlankIcon size={11} />
					{dueLabel}
				</span>
			{/if}
			<button type="button" class="btn btn-ghost btn-xs h-6 min-h-0 px-1.5 text-primary" onclick={onOpen}>
				Abrir
			</button>
		</div>
	</div>
</article>
