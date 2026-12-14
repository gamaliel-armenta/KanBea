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
