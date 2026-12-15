<script lang="ts">
	import { CaretDownIcon, CheckIcon, MagnifyingGlassIcon, XIcon } from 'phosphor-svelte';

	type RoleOption = {
		key: string;
		name: string;
		description: string;
		category: string;
	};

	let {
		roles,
		selected = []
	}: {
		roles: RoleOption[];
		selected?: string[];
	} = $props();

	let root: HTMLDivElement;
	let open = $state(false);
	let query = $state('');
	let chosen = $state<string[]>([...selected]);

	let filtered = $derived(
		roles.filter((role) => {
			const needle = query.trim().toLowerCase();
			if (!needle) return true;
			return `${role.name} ${role.description} ${role.category} ${role.key}`
				.toLowerCase()
				.includes(needle);
		})
	);

	function roleName(key: string): string {
		return roles.find((role) => role.key === key)?.name ?? key;
	}

	function toggle(key: string) {
		chosen = chosen.includes(key) ? chosen.filter((item) => item !== key) : [...chosen, key];
	}

	function remove(key: string) {
		chosen = chosen.filter((item) => item !== key);
	}

	function onWindowClick(event: MouseEvent) {
		if (open && root && !root.contains(event.target as Node)) {
			open = false;
		}
	}

	function onWindowKeydown(event: KeyboardEvent) {
		if (event.key === 'Escape') {
			open = false;
		}
	}
</script>

<svelte:window onclick={onWindowClick} onkeydown={onWindowKeydown} />

<div bind:this={root} class="relative">
	{#if chosen.length > 0}
		<div class="mb-2 flex flex-wrap gap-1.5">
			{#each chosen as key (key)}
				<span class="badge badge-soft badge-sm gap-1">
					{roleName(key)}
					<button
						type="button"
						class="rounded-full p-0.5 hover:bg-base-300/60"
						aria-label={`Quitar ${roleName(key)}`}
						onclick={() => remove(key)}
					>
						<XIcon size={10} weight="bold" />
					</button>
				</span>
			{/each}
		</div>
	{/if}

	<button
		type="button"
		class="input input-bordered input-sm flex w-full items-center justify-between gap-2 text-left"
		aria-haspopup="listbox"
		aria-expanded={open}
		onclick={() => (open = !open)}
	>
		<span class={chosen.length === 0 ? 'text-base-content/50' : 'text-base-content'}>
			{chosen.length === 0
				? 'Selecciona roles…'
				: `${chosen.length} ${chosen.length === 1 ? 'rol seleccionado' : 'roles seleccionados'}`}
		</span>
		<CaretDownIcon
			size={12}
			class={open ? 'rotate-180 transition-transform' : 'transition-transform'}
		/>
	</button>

	{#each chosen as key (key)}
		<input type="hidden" name="role_keys" value={key} />
	{/each}

	{#if open}
		<div
			class="absolute left-0 right-0 z-50 mt-1 rounded border border-base-300 bg-base-100 p-2 shadow-lg"
		>
			<label class="input input-bordered input-xs flex items-center gap-2">
				<MagnifyingGlassIcon size={13} class="text-base-content/60" />
				<input
					type="search"
					class="grow"
					placeholder="Buscar rol…"
					aria-label="Buscar rol"
					bind:value={query}
				/>
			</label>

			<ul class="mt-2 max-h-60 overflow-y-auto" role="listbox" aria-multiselectable="true">
				{#each filtered as role (role.key)}
					<li>
						<button
							type="button"
							role="option"
							aria-selected={chosen.includes(role.key)}
							class="flex w-full items-start gap-2 rounded px-2 py-1.5 text-left hover:bg-base-200/70"
							onclick={() => toggle(role.key)}
						>
							<span
								class="mt-0.5 grid h-4 w-4 shrink-0 place-items-center rounded border {chosen.includes(
									role.key
								)
									? 'border-primary bg-primary text-primary-content'
									: 'border-base-300 bg-base-100'}"
							>
								{#if chosen.includes(role.key)}
									<CheckIcon size={10} weight="bold" />
								{/if}
							</span>
							<span class="min-w-0">
								<span class="block text-xs font-medium">{role.name}</span>
								<span class="block text-[11px] leading-snug text-base-content/60">
									{role.description}
								</span>
							</span>
						</button>
					</li>
				{:else}
					<li class="px-2 py-3 text-xs text-base-content/60">
						No encontramos roles para “{query}”.
					</li>
				{/each}
			</ul>
		</div>
	{/if}
</div>
