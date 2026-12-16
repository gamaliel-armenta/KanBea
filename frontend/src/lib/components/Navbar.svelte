<script lang="ts">
	import { onMount } from 'svelte';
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
		MoonIcon,
		ScalesIcon,
		SignOutIcon,
		SunIcon,
		UserPlusIcon,
		UsersThreeIcon,
		WarningIcon,
		XIcon
	} from 'phosphor-svelte';
	import { session } from '#lib/stores/session.svelte';
	import type { Role } from '#lib/types';
	import { ROLE_LABELS, isDocReader } from '#lib/auth/roles';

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

	const isReader = $derived(isDocReader(role));
	const visiblePrimary = $derived(isReader ? primary.filter((item) => item.href === '/docs') : primary);

	const project = [
		{ href: '/project/requirements', label: 'Requisitos', icon: ListChecksIcon, hint: 'Historias de usuario y criterios de aceptación' },
		{ href: '/project/risks', label: 'Riesgos', icon: WarningIcon, hint: 'Matriz de probabilidad e impacto, mitigación y contingencia' },
		{ href: '/project/decisions', label: 'Decisiones', icon: ScalesIcon, hint: 'Contexto, alternativas y justificación de cada decisión' },
	];

	const teamBase = [
		{ href: '/metrics', label: 'Métricas', icon: ChartBarIcon, hint: 'Flujo agregado: throughput, cycle time, bloqueos y SLA' },
		{ href: '/agreements', label: 'Acuerdos', icon: UsersThreeIcon, hint: 'Reglas escritas antes de la discusión' },
		{ href: '/feedback', label: 'Feedback SBI', icon: ChatTextIcon, hint: 'Feedback privado con estructura Situación, Conducta e Impacto' }
	];
	const team = $derived(
		role === 'lead'
			? [
					...teamBase,
					{ href: '/team/users', label: 'Usuarios', icon: UserPlusIcon, hint: 'Crear cuentas del equipo' }
				]
			: teamBase
	);

	let mobileOpen = $state(false);
	let openMenu = $state<'project' | 'team' | 'account' | null>(null);
	let theme = $state<'flowdesk' | 'flowdesk-dark'>('flowdesk');

	onMount(() => {
		theme = document.documentElement.dataset.theme === 'flowdesk-dark' ? 'flowdesk-dark' : 'flowdesk';

		function onPointerDown(event: PointerEvent) {
			const target = event.target;
			if (target instanceof Element && target.closest('[data-menu-root]')) return;
			openMenu = null;
		}

		function onKeydown(event: KeyboardEvent) {
			if (event.key !== 'Escape') return;
			openMenu = null;
			mobileOpen = false;
		}

		document.addEventListener('pointerdown', onPointerDown);
		window.addEventListener('keydown', onKeydown);
		return () => {
			document.removeEventListener('pointerdown', onPointerDown);
			window.removeEventListener('keydown', onKeydown);
		};
	});

	function toggleTheme() {
		const root = document.documentElement;
		const next = theme === 'flowdesk' ? 'flowdesk-dark' : 'flowdesk';
		// Un cambio de tema se aplica en el mismo frame: sin cross-fade ni transiciones.
		root.classList.add('theme-switching');
		root.dataset.theme = next;
		theme = next;
		try {
			localStorage.setItem('flowdesk-theme', next);
		} catch {
			/* El tema sigue funcionando durante la sesión. */
		}
		// Dos frames para que el navegador pinte el tema nuevo antes de reactivar las animaciones.
		requestAnimationFrame(() => requestAnimationFrame(() => root.classList.remove('theme-switching')));
	}

	function toggleMenu(menu: 'project' | 'team' | 'account') {
		openMenu = openMenu === menu ? null : menu;
	}

	function closeMenus() {
		openMenu = null;
	}

	$effect(() => {
		void pathname;
		mobileOpen = false;
		openMenu = null;
	});

	const isActive = (href: string) => pathname === href || pathname.startsWith(`${href}/`);
	const projectActive = $derived(project.some((item) => isActive(item.href)));
	const teamActive = $derived(team.some((item) => isActive(item.href)));

	const navLink = (active: boolean) =>
		`flex items-center gap-1.5 rounded px-2.5 py-2 text-sm transition-colors ${
			active
				? 'bg-primary-content font-semibold text-primary'
				: 'text-primary-content/85 hover:bg-primary-content/10 hover:text-primary-content'
		}`;

	const menuLink = (active: boolean) =>
		`flex items-start gap-2 rounded px-2.5 py-2 text-sm transition-colors ${
			active ? 'bg-primary/10 text-primary' : 'text-base-content hover:bg-base-200'
		}`;
</script>

<header class="sticky top-0 z-40 border-b border-primary/40 bg-primary text-primary-content shadow-sm">
	<a
		href="#contenido"
		class="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded focus:bg-primary focus:px-4 focus:py-2 focus:text-sm focus:font-semibold focus:text-primary-content"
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
				aria-controls="kanbea-mobile-nav"
				onclick={() => (mobileOpen = !mobileOpen)}
			>
				{#if mobileOpen}
					<XIcon size={20} weight="bold" />
				{:else}
					<ListIcon size={20} weight="bold" />
				{/if}
			</button>

			<a
				href={isReader ? '/docs' : '/board'}
				class="flex items-center px-2 py-1 font-display text-lg tracking-tight text-primary-content"
				aria-label={isReader ? 'KanBea, ir a documentación' : 'KanBea, ir al tablero'}
			>
				KanBea
			</a>
		</div>

		<nav class="navbar-center hidden lg:flex" aria-label="Navegación principal">
			<ul class="flex items-center gap-0.5">
				{#each visiblePrimary as item}
					<li>
						<a
							href={item.href}
							aria-current={isActive(item.href) ? 'page' : undefined}
							class={navLink(isActive(item.href))}
						>
							<item.icon size={15} weight={isActive(item.href) ? 'fill' : 'regular'} />
							{item.label}
						</a>
					</li>
				{/each}

				{#if !isReader}
				<li class="relative" data-menu-root>
					<button
						type="button"
						class={navLink(projectActive)}
						aria-expanded={openMenu === 'project'}
						aria-haspopup="menu"
						aria-controls="kanbea-project-menu"
						onclick={() => toggleMenu('project')}
					>
						<ListChecksIcon size={15} weight={projectActive ? 'fill' : 'regular'} />
						Proyecto
						<CaretDownIcon size={12} class={openMenu === 'project' ? 'rotate-180 transition-transform' : 'transition-transform'} />
					</button>
					{#if openMenu === 'project'}
						<ul
							id="kanbea-project-menu"
							role="menu"
							class="absolute left-0 top-full z-[60] mt-1 w-64 rounded border border-base-300 bg-base-100 p-1.5 text-base-content shadow-lg"
						>
							{#each project as item}
								<li role="none">
									<a
										role="menuitem"
										href={item.href}
										aria-current={isActive(item.href) ? 'page' : undefined}
										class={menuLink(isActive(item.href))}
										onclick={closeMenus}
									>
										<item.icon size={16} class="mt-0.5 shrink-0" />
										<span>
											<span class="block font-medium">{item.label}</span>
											<span class="mt-0.5 block text-xs text-base-content/65">{item.hint}</span>
										</span>
									</a>
								</li>
							{/each}
						</ul>
					{/if}
				</li>

				<li class="relative" data-menu-root>
					<button
						type="button"
						class={navLink(teamActive)}
						aria-expanded={openMenu === 'team'}
						aria-haspopup="menu"
						aria-controls="kanbea-team-menu"
						onclick={() => toggleMenu('team')}
					>
						<ChartBarIcon size={15} weight={teamActive ? 'fill' : 'regular'} />
						Equipo
						<CaretDownIcon size={12} class={openMenu === 'team' ? 'rotate-180 transition-transform' : 'transition-transform'} />
					</button>
					{#if openMenu === 'team'}
						<ul
							id="kanbea-team-menu"
							role="menu"
							class="absolute left-0 top-full z-[60] mt-1 w-64 rounded border border-base-300 bg-base-100 p-1.5 text-base-content shadow-lg"
						>
							{#each team as item}
								<li role="none">
									<a
										role="menuitem"
										href={item.href}
										aria-current={isActive(item.href) ? 'page' : undefined}
										class={menuLink(isActive(item.href))}
										onclick={closeMenus}
									>
										<item.icon size={16} class="mt-0.5 shrink-0" />
										<span>
											<span class="block font-medium">{item.label}</span>
											<span class="mt-0.5 block text-xs text-base-content/65">{item.hint}</span>
										</span>
									</a>
								</li>
							{/each}
						</ul>
					{/if}
				</li>

				<li>
					<a
						href="/info"
						aria-current={isActive('/info') ? 'page' : undefined}
						class={navLink(isActive('/info'))}
					>
						<InfoIcon size={15} weight={isActive('/info') ? 'fill' : 'regular'} />
						Información
					</a>
				</li>
				{/if}
			</ul>
		</nav>

		<div class="navbar-end ml-auto hidden items-center gap-2 lg:flex">
			<button
				type="button"
				class="btn btn-ghost btn-sm btn-square text-primary-content hover:bg-primary-content/10"
				aria-label={theme === 'flowdesk' ? 'Cambiar a modo oscuro' : 'Cambiar a modo claro'}
				onclick={toggleTheme}
			>
				{#if theme === 'flowdesk'}
					<MoonIcon size={18} weight="bold" />
				{:else}
					<SunIcon size={18} weight="bold" />
				{/if}
			</button>
			<div class="relative" data-menu-root>
				<button
					type="button"
					class="flex items-center gap-2 rounded border border-primary-content/20 bg-primary-content/10 px-2.5 py-1.5 text-left text-primary-content hover:bg-primary-content/15"
					aria-label="Cuenta y sesión"
					aria-expanded={openMenu === 'account'}
					aria-haspopup="menu"
					aria-controls="kanbea-account-menu"
					onclick={() => toggleMenu('account')}
				>
					<span class="max-w-40 leading-tight">
						<span class="block truncate text-xs font-semibold">{profileName || 'Tu cuenta'}</span>
						<span class="block truncate text-[10px] text-primary-content/65">
							{role ? ROLE_LABELS[role] : 'Cargando…'}
						</span>
					</span>
					<CaretDownIcon size={12} class={openMenu === 'account' ? 'rotate-180 transition-transform' : 'transition-transform'} />
				</button>
				{#if openMenu === 'account'}
					<ul
						id="kanbea-account-menu"
						role="menu"
						class="absolute right-0 top-full z-[60] mt-1 w-52 rounded border border-base-300 bg-base-100 p-1.5 text-base-content shadow-lg"
					>
						<li class="px-2.5 py-1.5 text-[10px] uppercase tracking-wider text-base-content/65" role="presentation">
							{role ? ROLE_LABELS[role] : 'Sesión'}
						</li>
						<li role="none">
							<button
								type="button"
								role="menuitem"
								class="flex w-full items-center gap-2 rounded px-2.5 py-2 text-sm text-base-content/80 hover:bg-base-200"
								onclick={() => {
									closeMenus();
									void session.signOut();
								}}
							>
								<SignOutIcon size={15} />
								Salir
							</button>
						</li>
					</ul>
				{/if}
			</div>
		</div>
	</div>

	{#if mobileOpen}
		<nav
			id="kanbea-mobile-nav"
			aria-label="Navegación principal móvil"
			class="border-t border-base-300 bg-base-100 px-3 pb-4 pt-2 lg:hidden"
		>
			<p class="px-2 pb-1 pt-2 text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/70">
				Operación
			</p>
			<ul class="menu w-full gap-0.5 p-0">
				{#each visiblePrimary as item}
					<li>
						<a
							href={item.href}
							aria-current={isActive(item.href) ? 'page' : undefined}
							class="rounded gap-2 {isActive(item.href) ? 'bg-primary text-primary-content' : ''}"
						>
							<item.icon size={16} />
							{item.label}
						</a>
					</li>
				{/each}
				{#if !isReader}
				<li>
					<a
						href="/info"
						aria-current={isActive('/info') ? 'page' : undefined}
						class="rounded gap-2 {isActive('/info') ? 'bg-primary text-primary-content' : ''}"
					>
						<InfoIcon size={16} />
						Información
					</a>
				</li>
				{/if}
			</ul>

			{#if !isReader}
			<p class="px-2 pb-1 pt-4 text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/70">
				Proyecto
			</p>
			<ul class="menu w-full gap-0.5 p-0">
				{#each project as item}
					<li>
						<a
							href={item.href}
							aria-current={isActive(item.href) ? 'page' : undefined}
							class="rounded gap-2 {isActive(item.href) ? 'bg-primary text-primary-content' : ''}"
						>
							<item.icon size={16} />
							{item.label}
						</a>
					</li>
				{/each}
			</ul>

			<p class="px-2 pb-1 pt-4 text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/70">
				Equipo
			</p>
			<ul class="menu w-full gap-0.5 p-0">
				{#each team as item}
					<li>
						<a
							href={item.href}
							aria-current={isActive(item.href) ? 'page' : undefined}
							class="rounded gap-2 {isActive(item.href) ? 'bg-primary text-primary-content' : ''}"
						>
							<item.icon size={16} />
							{item.label}
						</a>
					</li>
				{/each}
			</ul>
			{/if}

			<div class="mt-4 flex items-center gap-2 border-t border-base-200 px-2 pt-3">
				<div class="min-w-0 flex-1">
					<p class="truncate text-sm font-semibold">{profileName || 'Tu cuenta'}</p>
					<p class="text-xs text-base-content/70">{role ? ROLE_LABELS[role] : 'Cargando…'}</p>
				</div>
				<button
					type="button"
					class="btn btn-ghost btn-sm gap-1 text-base-content/70"
					onclick={() => void session.signOut()}
				>
					<SignOutIcon size={15} />
					Salir
				</button>
			</div>
			<button
				type="button"
				class="btn btn-ghost btn-sm mt-2 w-full justify-start gap-2 text-base-content/75"
				aria-label={theme === 'flowdesk' ? 'Cambiar a modo oscuro' : 'Cambiar a modo claro'}
				onclick={toggleTheme}
			>
				{#if theme === 'flowdesk'}
					<MoonIcon size={16} />
					Modo oscuro
				{:else}
					<SunIcon size={16} />
					Modo claro
				{/if}
			</button>
		</nav>
	{/if}
</header>
