# Componentes UI compartidos

Biblioteca: Svelte 5 (runes) + DaisyUI 5 + Tailwind CSS 4 + Phosphor Icons. Tema "flowdesk" en `frontend/src/app.css`. Proyecto SvelteKit 3 con alias de importación `#lib/*` (ver `frontend/package.json` y `frontend/tsconfig.json`). Los componentes usan props rune (`$props()`), snippets cuando corresponde y eventos nativos (onclick/ondragstart).

## BoardColumn

- Archivo: `src/lib/components/BoardColumn.svelte`
- Descripción: Columna Kanban con encabezado, contador y zona de soltar.

```svelte
<script lang="ts">
	import {
		CheckCircleIcon,
		CircleNotchIcon,
		ClockIcon,
		ListChecksIcon,
		TrayIcon,
		WarningIcon
	} from 'phosphor-svelte';
	import TaskCard from '#lib/components/TaskCard.svelte';
	import type { Task, TaskStatus } from '#lib/types';

	let {
		title,
		hint,
		status,
		tasks,
		accent,
		ownerName,
		limit = null,
		draggingId = null,
		canEdit = false,
		busyId = null,
		onOpen,
		onDrop,
		onDragStart,
		onDragEnd
	}: {
		title: string;
		hint: string;
		status: TaskStatus;
		tasks: Task[];
		accent: string;
		ownerName: (ownerId: string | null) => string | null;
		limit?: number | null;
		draggingId?: string | null;
		canEdit?: boolean;
		busyId?: string | null;
		onOpen: (task: Task) => void;
		onDrop: (taskId: string, status: TaskStatus) => void;
		onDragStart: (taskId: string) => void;
		onDragEnd: () => void;
	} = $props();

	let dragOver = $state(false);

	const Icon = $derived(
		status === 'backlog'
			? TrayIcon
			: status === 'ready'
				? ListChecksIcon
				: status === 'in_progress'
					? CircleNotchIcon
					: status === 'blocked'
						? WarningIcon
						: status === 'in_review'
							? ClockIcon
							: CheckCircleIcon
	);

	function handleDragOver(event: DragEvent) {
		if (!canEdit) return;
		event.preventDefault();
		if (event.dataTransfer) event.dataTransfer.dropEffect = 'move';
		dragOver = true;
	}

	function handleDrop(event: DragEvent) {
		event.preventDefault();
		dragOver = false;
		const taskId = event.dataTransfer?.getData('text/plain');
		if (taskId) onDrop(taskId, status);
	}
</script>

<section
	class="flex min-h-0 min-w-0 flex-col rounded-2xl border-4 bg-base-200/45 transition-all duration-300 ease-in-out {dragOver
		? 'border-dashed border-primary bg-primary/5'
		: 'border-transparent'}"
	aria-label={`Columna ${title}`}
	ondragover={handleDragOver}
	ondragleave={() => (dragOver = false)}
	ondrop={handleDrop}
>
	<header class="flex items-start justify-between gap-2 border-b border-base-300/60 px-3 py-2.5">
		<div class="flex min-w-0 items-start gap-2">
			<span class="mt-0.5 grid h-7 w-7 shrink-0 place-items-center rounded-lg bg-base-100/80 text-base-content/70">
				<Icon size={15} weight="duotone" />
			</span>
			<span class="mt-2 h-1.5 w-1.5 shrink-0 rounded-full {accent}" aria-hidden="true"></span>
			<div class="min-w-0">
				<div class="flex items-center gap-1.5">
					<h2 class="truncate text-[13px] font-semibold text-base-content">{title}</h2>
					<span class="badge badge-sm h-5 border-base-300 bg-base-100/80 px-1.5 font-mono text-[10px]">
						{tasks.length}{limit ? `/${limit}` : ''}
					</span>
				</div>
				<p class="mt-0.5 truncate text-[10px] text-base-content/55">{hint}</p>
			</div>
		</div>
	</header>

	<div class="stagger flex max-h-[calc(100dvh-23rem)] flex-1 flex-col gap-2 overflow-y-auto p-2">
		{#if tasks.length === 0}
			<p
				class="grid min-h-24 place-items-center rounded-xl border-2 border-dashed border-base-300 px-2 py-6 text-center text-[11px] text-base-content/50"
			>
				Sin tarjetas
			</p>
		{:else}
			{#each tasks as task (task.id)}
				<TaskCard
					{task}
					ownerName={ownerName(task.owner_id)}
					dragging={draggingId === task.id}
					busy={busyId === task.id}
					{canEdit}
					onOpen={() => onOpen(task)}
					onDragStart={() => onDragStart(task.id)}
					onDragEnd={onDragEnd}
				/>
			{/each}
		{/if}
	</div>
</section>

```

## FriendlyNotice

- Archivo: `src/lib/components/FriendlyNotice.svelte`
- Descripción: Aviso amable reutilizable con variantes de estado y detalle opcional.

```svelte
<script lang="ts">
	import Mascot from './Mascot.svelte';

	interface Props {
		title?: string;
		message: string;
		detail?: string | null;
		tone?: 'warning' | 'info' | 'success';
		compact?: boolean;
	}

	let {
		title = 'Algo no salió como esperábamos',
		message,
		detail = null,
		tone = 'warning',
		compact = false
	}: Props = $props();

	const toneClass = $derived(
		tone === 'success' ? 'alert-success' : tone === 'info' ? 'alert-info' : 'alert-warning'
	);
</script>

<div role="status" class={`alert ${toneClass} items-start gap-3 text-sm ${compact ? 'alert-sm' : ''}`}>
	{#if !compact}
		<Mascot size={42} mood="thinking" class="mt-0.5 text-base-content" />
	{/if}
	<div class="min-w-0">
		<p class="font-semibold">{title}</p>
		<p class="mt-0.5 text-current/80">{message}</p>
		{#if detail}
			<details class="mt-2 text-xs text-current/70">
				<summary class="cursor-pointer select-none">Ver detalle técnico</summary>
				<p class="mt-1 break-words font-mono">{detail}</p>
			</details>
		{/if}
	</div>
</div>

```

## KindIcon

- Archivo: `src/lib/components/KindIcon.svelte`
- Descripción: Icono según el tipo de tarjeta (FT/BK/BUG/RXP/etc.).

```svelte
<script lang="ts">
	import {
		BugIcon,
		CodeIcon,
		DatabaseIcon,
		FlaskIcon,
		PaletteIcon,
		ShieldCheckIcon,
		SquaresFourIcon,
		WrenchIcon,
		FileTextIcon
	} from 'phosphor-svelte';
	import type { TaskKind } from '#lib/types';

	let { kind, size = 14 }: { kind: TaskKind; size?: number } = $props();

	const icons = {
		frontend: PaletteIcon,
		backend: CodeIcon,
		bug: BugIcon,
		docs: FileTextIcon,
		ops: WrenchIcon,
		qa: FlaskIcon,
		ux: SquaresFourIcon,
		security: ShieldCheckIcon,
		data: DatabaseIcon
	};

	const Icon = $derived(icons[kind] ?? SquaresFourIcon);
</script>

<Icon size={size} weight="duotone" aria-hidden="true" />

```

## MarkdownPreview

- Archivo: `src/lib/components/MarkdownPreview.svelte`
- Descripción: Render seguro de Markdown con marked + DOMPurify.

```svelte
<script lang="ts">
	import { browser } from '$app/env';

	let { markdown }: { markdown: string } = $props();

	let html = $state('');
	let ready = $state(false);
	let renderVersion = 0;

	$effect(() => {
		const value = markdown;
		if (!browser) return;

		const version = ++renderVersion;
		void (async () => {
			try {
				const [{ marked }, { default: DOMPurify }] = await Promise.all([
					import('marked'),
					import('dompurify')
				]);
				const rendered = await marked.parse(value, { async: false });
				if (version !== renderVersion) return;
				html = DOMPurify.sanitize(rendered);
				ready = true;
			} catch {
				if (version === renderVersion) html = '<p class="text-warning">No pudimos mostrar este contenido.</p>';
			}
		})();
	});
</script>

{#if !ready}
	<p class="px-4 py-6 text-xs text-base-content/45">Generando vista previa…</p>
{:else}
	<div class="prose-flow px-4 py-4">{@html html}</div>
{/if}

```

## Mascot

- Archivo: `src/lib/components/Mascot.svelte`
- Descripción: Mascota FlowDesk en SVG con estados de ánimo.

```svelte
<script lang="ts">
	interface Props {
		size?: number;
		mood?: 'calm' | 'happy' | 'thinking';
		class?: string;
	}

	let { size = 72, mood = 'calm', class: className = '' }: Props = $props();
</script>

<svg
	class={`mascot shrink-0 ${className}`}
	width={size}
	height={size}
	viewBox="0 0 96 96"
	role="img"
	aria-label="Flo, la mascota de FlowDesk"
>
	<ellipse cx="48" cy="87" rx="25" ry="4" fill="currentColor" opacity="0.1" />
	<path
		d="M48 9c17 0 29 12 29 28v14c0 17-12 29-29 29S19 68 19 51V37C19 21 31 9 48 9Z"
		fill="var(--color-primary)"
	/>
	<path
		d="M48 9c1 9 6 14 14 14-2 6-7 9-14 8-7 1-12-2-14-8 8 0 13-5 14-14Z"
		fill="var(--color-warning)"
	/>
	<circle cx="38" cy="43" r="3.4" fill="var(--color-primary-content)" />
	<circle cx="58" cy="43" r="3.4" fill="var(--color-primary-content)" />
	<circle cx="39" cy="44" r="1.5" fill="var(--color-primary)" />
	<circle cx="59" cy="44" r="1.5" fill="var(--color-primary)" />
	<ellipse cx="31" cy="53" rx="4" ry="2.2" fill="var(--color-accent)" opacity="0.55" />
	<ellipse cx="65" cy="53" rx="4" ry="2.2" fill="var(--color-accent)" opacity="0.55" />
	{#if mood === 'happy'}
		<path d="M40 57c3 5 13 5 16 0" fill="none" stroke="var(--color-primary-content)" stroke-width="2.6" stroke-linecap="round" />
	{:else if mood === 'thinking'}
		<circle cx="48" cy="59" r="2.4" fill="var(--color-primary-content)" />
	{:else}
		<path d="M43 59c2 2 8 2 10 0" fill="none" stroke="var(--color-primary-content)" stroke-width="2.4" stroke-linecap="round" />
	{/if}
</svg>

```

## Navbar

- Archivo: `src/lib/components/Navbar.svelte`
- Descripción: Barra de navegación superior con secciones Operación/Proyecto/Equipo, menú móvil y menú de cuenta.

```svelte
<script lang="ts">
	import {
		BooksIcon,
		CaretDownIcon,
		ChartBarIcon,
		ChatTextIcon,
		GitPullRequestIcon,
		InfoIcon,
		KanbanIcon,
		ListChecksIcon,
		ListIcon,
		ScalesIcon,
		SignOutIcon,
		UsersThreeIcon,
		WarningIcon,
		XIcon
	} from 'phosphor-svelte';
	import { session } from '#lib/stores/session.svelte';
	import type { Role } from '#lib/types';
	import { ROLE_LABELS } from '#lib/auth/roles';

	let {
		profileName,
		role,
		pathname
	}: {
		profileName: string;
		role: Role | null;
		pathname: string;
	} = $props();

	const primary = [
		{ href: '/board', label: 'Tablero', icon: KanbanIcon, hint: 'Ver y mover el trabajo en curso' },
		{ href: '/reviews', label: 'Revisiones', icon: GitPullRequestIcon, hint: 'Cola de revisiones por par con su checklist' },
		{ href: '/docs', label: 'Documentación', icon: BooksIcon, hint: 'ADR, runbooks, charter y decisiones documentadas' }
	];

	const project = [
		{ href: '/project/requirements', label: 'Requisitos', icon: ListChecksIcon, hint: 'Historias de usuario y criterios de aceptación' },
		{ href: '/project/risks', label: 'Riesgos', icon: WarningIcon, hint: 'Matriz de probabilidad e impacto, mitigación y contingencia' },
		{ href: '/project/decisions', label: 'Decisiones', icon: ScalesIcon, hint: 'Contexto, alternativas y justificación de cada decisión' },
		{ href: '/project/guide', label: 'Guía de módulos', icon: InfoIcon, hint: 'Qué guarda cada módulo y cuándo usarlo' }
	];

	const team = [
		{ href: '/metrics', label: 'Métricas', icon: ChartBarIcon, hint: 'Flujo agregado: throughput, cycle time, bloqueos y SLA' },
		{ href: '/agreements', label: 'Acuerdos', icon: UsersThreeIcon, hint: 'Reglas escritas antes de la discusión' },
		{ href: '/feedback', label: 'Feedback SBI', icon: ChatTextIcon, hint: 'Feedback privado con estructura Situación, Conducta e Impacto' }
	];

	let mobileOpen = $state(false);

	$effect(() => {
		void pathname;
		mobileOpen = false;
	});

	const isActive = (href: string) => pathname === href || pathname.startsWith(`${href}/`);
	const projectActive = $derived(project.some((item) => isActive(item.href)));
	const teamActive = $derived(team.some((item) => isActive(item.href)));

	const initials = $derived(
		profileName
			.split(/\s+/)
			.filter(Boolean)
			.slice(0, 2)
			.map((part) => part[0]?.toUpperCase() ?? '')
			.join('') || 'FD'
	);
</script>

<header class="sticky top-0 z-40 border-b border-primary/40 bg-primary text-primary-content shadow-sm">
	<a
		href="#contenido"
		class="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded-xl focus:bg-primary focus:px-4 focus:py-2 focus:text-sm focus:font-semibold focus:text-primary-content"
	>
		Saltar al contenido
	</a>

	<div class="navbar mx-auto min-h-14 w-full max-w-[110rem] gap-2 px-3 sm:px-5">
		<div class="navbar-start w-auto flex-none gap-1">
			<button
				type="button"
				class="btn btn-ghost btn-square btn-sm text-primary-content hover:bg-primary-content/10 lg:hidden"
				aria-label={mobileOpen ? 'Cerrar menú' : 'Abrir menú'}
				aria-expanded={mobileOpen}
				aria-controls="flowdesk-mobile-nav"
				onclick={() => (mobileOpen = !mobileOpen)}
			>
				{#if mobileOpen}
					<XIcon size={20} weight="bold" />
				{:else}
					<ListIcon size={20} weight="bold" />
				{/if}
			</button>

			<a href="/board" class="flex items-center gap-2 rounded-xl px-1 py-1" aria-label="FlowDesk, ir al tablero" title="FlowDesk · ir al tablero">
				<span
					class="grid h-8 w-8 place-items-center rounded-lg bg-primary-content font-display text-sm font-semibold text-primary shadow-sm"
				>
					F
				</span>
				<span class="hidden leading-none sm:block">
					<span class="block font-display text-base tracking-tight">FlowDesk</span>
					<span class="mt-1 block text-[9px] uppercase tracking-[0.16em] text-primary-content/60">
						Scrumban interno
					</span>
				</span>
			</a>
		</div>

		<nav class="navbar-center hidden lg:flex" aria-label="Navegación principal">
			<ul class="menu menu-horizontal gap-0.5 px-1">
				{#each primary as item}
					<li>
						<a
							href={item.href}
							aria-current={isActive(item.href) ? 'page' : undefined}
							title={item.hint}
							class="rounded-lg gap-1.5 px-2.5 text-sm {isActive(item.href)
								? 'bg-primary-content text-primary'
								: 'text-primary-content/80 hover:bg-primary-content/10 hover:text-primary-content'}"
						>
							<item.icon size={15} weight={isActive(item.href) ? 'fill' : 'regular'} />
							{item.label}
						</a>
					</li>
				{/each}

				<li>
					<details class="dropdown">
						<summary
							title="Proyecto: requisitos, riesgos, decisiones y guía"
							class="rounded-lg gap-1.5 px-2.5 text-sm {projectActive
								? 'bg-primary-content text-primary'
								: 'text-primary-content/80 hover:bg-primary-content/10 hover:text-primary-content'}"
						>
							<ListChecksIcon size={15} weight={projectActive ? 'fill' : 'regular'} />
							Proyecto
							<CaretDownIcon size={12} />
						</summary>
						<ul class="menu dropdown-content z-50 mt-2 w-56 rounded-box border border-base-300 bg-base-100 p-2 text-base-content shadow-xl">
							{#each project as item}
								<li>
									<a
										href={item.href}
										aria-current={isActive(item.href) ? 'page' : undefined}
										title={item.hint}
										class="rounded-lg gap-2 {isActive(item.href) ? 'bg-primary text-primary-content' : ''}"
									>
										<item.icon size={15} />
										{item.label}
									</a>
								</li>
							{/each}
						</ul>
					</details>
				</li>

				<li>
					<details class="dropdown">
						<summary
							title="Equipo: métricas, acuerdos y feedback SBI"
							class="rounded-lg gap-1.5 px-2.5 text-sm {teamActive
								? 'bg-primary-content text-primary'
								: 'text-primary-content/80 hover:bg-primary-content/10 hover:text-primary-content'}"
						>
							<ChartBarIcon size={15} weight={teamActive ? 'fill' : 'regular'} />
							Equipo
							<CaretDownIcon size={12} />
						</summary>
						<ul class="menu dropdown-content z-50 mt-2 w-48 rounded-box border border-base-300 bg-base-100 p-2 text-base-content shadow-xl">
							{#each team as item}
								<li>
									<a
										href={item.href}
										aria-current={isActive(item.href) ? 'page' : undefined}
										title={item.hint}
										class="rounded-lg gap-2 {isActive(item.href) ? 'bg-primary text-primary-content' : ''}"
									>
										<item.icon size={15} />
										{item.label}
									</a>
								</li>
							{/each}
						</ul>
					</details>
				</li>
			</ul>
		</nav>

		<div class="navbar-end ml-auto hidden items-center gap-2 lg:flex">
			<details class="dropdown dropdown-end">
				<summary
					class="flex cursor-pointer list-none items-center gap-2 rounded-xl border border-primary-content/20 bg-primary-content/10 px-2 py-1.5 text-left text-primary-content hover:bg-primary-content/15"
					aria-label="Cuenta y sesión"
					title="Tu cuenta y el cierre de sesión"
				>
					<span
						class="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-primary-content text-xs font-semibold text-primary"
					>
						{initials}
					</span>
					<span class="hidden max-w-36 leading-tight xl:block">
						<span class="block truncate text-xs font-semibold" title={profileName}>{profileName}</span>
						<span class="block truncate text-[10px] text-primary-content/65">
							{role ? ROLE_LABELS[role] : 'Cargando…'}
						</span>
					</span>
					<CaretDownIcon size={12} class="text-primary-content/65" />
				</summary>
				<ul class="menu dropdown-content z-50 mt-2 w-52 rounded-box border border-base-300 bg-base-100 p-2 text-base-content shadow-xl">
					<li class="menu-title text-[10px] uppercase tracking-wider text-base-content/50">
						{role ? ROLE_LABELS[role] : 'Sesión'}
					</li>
					<li>
						<button type="button" class="gap-2 rounded-lg text-base-content/75" title="Cerrar sesión en este dispositivo" onclick={() => void session.signOut()}>
							<SignOutIcon size={15} />
							Salir
						</button>
					</li>
				</ul>
			</details>
		</div>
	</div>

	{#if mobileOpen}
		<nav
			id="flowdesk-mobile-nav"
			aria-label="Navegación principal móvil"
			class="border-t border-base-300 bg-base-100 px-3 pb-4 pt-2 lg:hidden"
		>
			<p class="px-2 pb-1 pt-2 text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">
				Operación
			</p>
			<ul class="menu w-full gap-0.5 p-0">
				{#each primary as item}
					<li>
						<a
							href={item.href}
							aria-current={isActive(item.href) ? 'page' : undefined}
							title={item.hint}
							class="rounded-lg gap-2 {isActive(item.href) ? 'bg-primary text-primary-content' : ''}"
						>
							<item.icon size={16} />
							{item.label}
						</a>
					</li>
				{/each}
			</ul>

			<p class="px-2 pb-1 pt-4 text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">
				Proyecto
			</p>
			<ul class="menu w-full gap-0.5 p-0">
				{#each project as item}
					<li>
						<a
							href={item.href}
							aria-current={isActive(item.href) ? 'page' : undefined}
							title={item.hint}
							class="rounded-lg gap-2 {isActive(item.href) ? 'bg-primary text-primary-content' : ''}"
						>
							<item.icon size={16} />
							{item.label}
						</a>
					</li>
				{/each}
			</ul>

			<p class="px-2 pb-1 pt-4 text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">
				Equipo
			</p>
			<ul class="menu w-full gap-0.5 p-0">
				{#each team as item}
					<li>
						<a
							href={item.href}
							aria-current={isActive(item.href) ? 'page' : undefined}
							title={item.hint}
							class="rounded-lg gap-2 {isActive(item.href) ? 'bg-primary text-primary-content' : ''}"
						>
							<item.icon size={16} />
							{item.label}
						</a>
					</li>
				{/each}
			</ul>

			<div class="mt-4 flex items-center gap-2 border-t border-base-200 px-2 pt-3">
				<span
					class="grid h-9 w-9 place-items-center rounded-full bg-gradient-to-br from-secondary to-primary text-xs font-semibold text-primary-content"
				>
					{initials}
				</span>
				<div class="min-w-0 flex-1">
					<p class="truncate text-sm font-semibold">{profileName}</p>
					<p class="text-xs text-base-content/55">{role ? ROLE_LABELS[role] : 'Cargando…'}</p>
				</div>
				<button type="button" class="btn btn-ghost btn-sm gap-1 text-base-content/70" title="Cerrar sesión en este dispositivo" onclick={() => void session.signOut()}>
					<SignOutIcon size={15} />
					Salir
				</button>
			</div>
		</nav>
	{/if}
</header>

```

## ProjectTabs

- Archivo: `src/lib/components/ProjectTabs.svelte`
- Descripción: Pestañas de los módulos de proyecto, incluida la pestaña Guía.

```svelte
<script lang="ts">
	import { InfoIcon } from 'phosphor-svelte';
	import { MODULE_META, PROJECT_MODULES, type ModuleName } from '#lib/project/modules';

	let { active }: { active: ModuleName | 'guide' } = $props();
</script>

<div class="tabs tabs-box w-fit max-w-full flex-wrap gap-1 border border-base-300 bg-base-200 p-1" role="tablist" aria-label="Módulos del proyecto">
	{#each PROJECT_MODULES as item}
		<a
			role="tab"
			href={`/project/${item}`}
			aria-selected={active === item}
			aria-current={active === item ? 'page' : undefined}
			title={MODULE_META[item].description}
			class="tab gap-1.5 rounded-lg px-3 py-1.5 text-xs font-medium {active === item
				? 'tab-active bg-primary text-primary-content'
				: 'hover:bg-base-100'}"
		>
			{MODULE_META[item].label}
		</a>
	{/each}
	<a
		role="tab"
		href="/project/guide"
		aria-selected={active === 'guide'}
		aria-current={active === 'guide' ? 'page' : undefined}
		title="Explicación breve de cada módulo y de cómo se conectan"
		class="tab gap-1.5 rounded-lg px-3 py-1.5 text-xs font-medium {active === 'guide'
			? 'tab-active bg-primary text-primary-content'
			: 'hover:bg-base-100'}"
	>
		<InfoIcon size={14} />
		Guía
	</a>
</div>

```

## SkeletonBoard

- Archivo: `src/lib/components/SkeletonBoard.svelte`
- Descripción: Esqueleto de carga con animación suave.

```svelte
<script lang="ts">
	import SkeletonCard from '#lib/components/SkeletonCard.svelte';
</script>

<div class="grid min-w-[1180px] grid-cols-6 gap-3" aria-hidden="true">
	{#each Array(6) as _}
		<section class="rounded-2xl border-4 border-transparent bg-base-200/45 p-2">
			<div class="flex items-center gap-2 px-1 py-2">
				<div class="skeleton h-7 w-7 rounded-lg"></div>
				<div class="min-w-0 flex-1">
					<div class="skeleton h-3 w-20"></div>
					<div class="skeleton mt-1 h-2 w-28"></div>
				</div>
				<div class="skeleton h-5 w-8"></div>
			</div>
			<div class="mt-2 space-y-2">
				{#each Array(2) as _}
					<SkeletonCard />
				{/each}
			</div>
		</section>
	{/each}
</div>

```

## SkeletonCard

- Archivo: `src/lib/components/SkeletonCard.svelte`
- Descripción: Esqueleto de carga con animación suave.

```svelte
<script lang="ts">
	let { className = '', lines = 2 }: { className?: string; lines?: number } = $props();
</script>

<div class="card border-4 border-transparent bg-base-100 {className}" aria-hidden="true">
	<div class="card-body gap-2 p-3">
		<div class="flex items-center justify-between">
			<div class="skeleton h-4 w-16"></div>
			<div class="skeleton h-4 w-4"></div>
		</div>
		<div class="skeleton h-3 w-11/12"></div>
		{#each Array(lines) as _}
			<div class="skeleton h-3 w-full"></div>
		{/each}
		<div class="flex gap-2 pt-1">
			<div class="skeleton h-4 w-10"></div>
			<div class="skeleton h-4 w-8"></div>
		</div>
	</div>
</div>

```

## SkeletonList

- Archivo: `src/lib/components/SkeletonList.svelte`
- Descripción: Esqueleto de carga con animación suave.

```svelte
<script lang="ts">
	let { rows = 3 }: { rows?: number } = $props();
</script>

<div class="grid gap-3" role="status" aria-label="Cargando contenido">
	{#each Array(rows) as _}
		<div class="card border-4 border-transparent bg-base-100">
			<div class="card-body gap-2 p-4">
				<div class="flex flex-wrap items-center justify-between gap-2">
					<div class="skeleton h-4 w-20"></div>
					<div class="skeleton h-4 w-24"></div>
				</div>
				<div class="skeleton h-3 w-2/3"></div>
				<div class="skeleton h-3 w-1/2"></div>
			</div>
		</div>
	{/each}
	<span class="sr-only">Cargando…</span>
</div>

```

## TaskCard

- Archivo: `src/lib/components/TaskCard.svelte`
- Descripción: Tarjeta Kanban de tarea con arrastre, badges, bloqueo, PR y fecha.

```svelte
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
	class="card card-compact card-lift group relative min-w-0 overflow-hidden border-4 border-base-300 bg-base-100 shadow-sm transition-[border-color,box-shadow,transform] duration-300 ease-in-out {dragging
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
					<span class="text-base-content/25" aria-hidden="true" title="Arrastrar">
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
			<p class="line-clamp-2 text-[11px] leading-relaxed text-base-content/55">{task.description}</p>
		{/if}

		<div class="flex flex-wrap items-center gap-1.5 text-[10px]">
			<span class="badge badge-ghost badge-sm gap-1 px-1.5" title={kind.hint}>
				{kind.prefix}
			</span>
			<span class="badge badge-ghost badge-sm">{task.size}</span>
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
			<p class="rounded-lg bg-warning/10 px-2 py-1 text-[10px] leading-snug text-warning">
				{task.blocked_reason}
			</p>
		{/if}

		<div class="mt-auto flex items-center justify-between gap-2 border-t border-base-200 pt-1.5 text-[10px] text-base-content/55">
			<span class="flex min-w-0 items-center gap-1.5" title={ownerName ?? 'Sin dueño'}>
				<span class="h-1.5 w-1.5 shrink-0 rounded-full bg-primary/50" aria-hidden="true"></span>
				<span class="truncate">{ownerName ?? 'Sin dueño'}</span>
			</span>
			{#if dueLabel}
				<span class="flex items-center gap-1 {overdue ? 'text-warning' : 'text-base-content/55'}">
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

```

## TaskCreateDialog

- Archivo: `src/lib/components/TaskCreateDialog.svelte`
- Descripción: Diálogo nativo para crear una tarea.

```svelte
<script lang="ts">
	import { onMount } from 'svelte';
	import { apiFetch } from '#lib/api/client';
	import { TASK_KINDS, type Profile, type Task, type TaskKind, type TaskSize } from '#lib/types';

	let {
		profiles,
		onClose,
		onSaved
	}: {
		profiles: Profile[];
		onClose: () => void;
		onSaved: (task: Task) => void;
	} = $props();

	let dialogEl = $state<HTMLDialogElement | null>(null);
	let title = $state('');
	let description = $state('');
	let ownerId = $state('');
	let kind = $state<TaskKind>('frontend');
	let size = $state<TaskSize>('M');
	let dueDate = $state('');
	let saving = $state(false);
	let error = $state<string | null>(null);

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
	});

	async function create(event: SubmitEvent) {
		event.preventDefault();
		if (saving) return;
		error = null;
		if (title.trim().length < 3) {
			error = 'El título debe tener al menos 3 caracteres.';
			return;
		}

		saving = true;
		try {
			const created = await apiFetch<Task>('/api/tasks', {
				method: 'POST',
				body: JSON.stringify({
					title: title.trim(),
					description: description.trim(),
					ownerId: ownerId || null,
					kind,
					size,
					dueDate: dueDate || null,
					prUrl: null,
					evidence: null
				})
			});
			onSaved(created);
			dialogEl?.close();
		} catch (err) {
			error = err instanceof Error ? err.message : 'No pudimos crear la tarjeta.';
		} finally {
			saving = false;
		}
	}
</script>

<dialog
	bind:this={dialogEl}
	class="modal modal-bottom sm:modal-middle"
	aria-labelledby="create-title"
	onclose={onClose}
>
	<form class="modal-box max-w-xl overflow-hidden border border-base-300 bg-base-100 p-0" onsubmit={create}>
		<header class="flex items-start justify-between gap-4 border-b border-base-200 px-5 py-4">
			<div>
				<p class="text-[10px] font-semibold uppercase tracking-[0.18em] text-accent">Nueva tarjeta</p>
				<h2 id="create-title" class="mt-1 font-display text-2xl tracking-tight text-base-content">
					Captura una idea
				</h2>
				<p class="mt-1 text-xs leading-relaxed text-base-content/60">
					Entra a la bandeja. Para iniciarla necesitará dueño y criterios claros.
				</p>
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

		<div class="max-h-[70vh] space-y-4 overflow-y-auto px-5 py-4">
			{#if error}
				<div role="alert" class="alert alert-warning text-sm">
					<span>{error}</span>
				</div>
			{/if}

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">Título</span>
				<input
					bind:value={title}
					maxlength={200}
					class="input input-bordered w-full bg-base-100"
					placeholder="Implementar endpoint de login con tests"				/>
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
					placeholder="Qué incluye, qué no, y cómo se comprueba que está terminado…"
				></textarea>
			</label>

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">Tipo de tarjeta</span>
				<select bind:value={kind} class="select select-bordered w-full bg-base-100">
					{#each TASK_KINDS as option (option.value)}
						<option value={option.value}>{option.prefix} · {option.label}</option>
					{/each}
				</select>
				<span class="mt-1 block text-[11px] text-base-content/55">
					{TASK_KINDS.find((option) => option.value === kind)?.hint}
				</span>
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

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">
					Fecha compromiso <span class="font-normal text-base-content/55">(opcional)</span>
				</span>
				<input
					type="date"
					bind:value={dueDate}
					class="input input-bordered w-full bg-base-100"
				/>
			</label>
		</div>

		<footer class="modal-action m-0 border-t border-base-200 bg-base-200/30 px-5 py-4">
			<button type="button" class="btn btn-ghost" onclick={() => dialogEl?.close()} disabled={saving}>
				Cancelar
			</button>
			<button type="submit" class="btn btn-primary" disabled={saving}>
				{#if saving}
					<span class="loading loading-spinner loading-xs" aria-hidden="true"></span>
				{/if}
				{saving ? 'Creando…' : 'Crear tarjeta'}
			</button>
		</footer>
	</form>

	<form method="dialog" class="modal-backdrop">
		<button aria-label="Cerrar">close</button>
	</form>
</dialog>

```

## TaskDetailDialog

- Archivo: `src/lib/components/TaskDetailDialog.svelte`
- Descripción: Diálogo nativo de detalle/edición de tarea, criterios y transiciones.

```svelte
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
					<span class="badge badge-outline font-mono text-[10px] text-base-content/60">{task.code}</span>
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

		<div class="max-h-[68vh] space-y-4 overflow-y-auto px-5 py-4">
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
					<p class="text-xs text-base-content/60">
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
										class="btn btn-ghost btn-xs text-warning"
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
					<span class="text-xs text-warning">Se quitará del tablero; no se borra de la base.</span>
				{/if}
			</div>
		</div>

		<footer class="modal-action m-0 border-t border-base-200 bg-base-200/30 px-5 py-4">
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

```

## Tooltip

- Archivo: `src/lib/components/Tooltip.svelte`
- Descripción: Tooltip accesible basado en title/aria-label con burbuja visual.

```svelte
<script lang="ts">
	import type { Snippet } from 'svelte';

	interface Props {
		text: string;
		position?: 'top' | 'bottom' | 'left' | 'right';
		class?: string;
		children: Snippet;
	}

	let {
		text,
		position = 'bottom',
		class: className = '',
		children
	}: Props = $props();
</script>

<span class={`tooltip tooltip-${position} ${className}`} data-tip={text}>
	{@render children()}
</span>

```

