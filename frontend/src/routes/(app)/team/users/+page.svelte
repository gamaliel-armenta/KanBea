<script lang="ts">
	import { enhance } from '$app/forms';
	import { CheckCircleIcon, UserPlusIcon, UsersThreeIcon } from 'phosphor-svelte';
	import FriendlyNotice from '#lib/components/FriendlyNotice.svelte';
	import RoleMultiSelect from '#lib/components/RoleMultiSelect.svelte';
	import { ROLE_LABELS } from '#lib/auth/roles';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	const EDIT_ROLES = ['lead', 'desarrollador', 'practicante', 'patron', 'lector'] as const;

	let email = $state(form?.emailValue ?? '');
	let displayName = $state(form?.nameValue ?? '');
	let role = $state(form?.roleValue ?? 'desarrollador');
	let saving = $state(false);
</script>

<svelte:head>
	<title>Usuarios · KanBea</title>
</svelte:head>

<section class="atlas-hero px-5 py-5 sm:px-7">
	<div class="flex items-start gap-3">
		<span class="grid h-10 w-10 shrink-0 place-items-center rounded bg-primary text-primary-content">
			<UsersThreeIcon size={22} />
		</span>
		<div>
			<h1 class="font-display text-3xl leading-none tracking-tight sm:text-4xl">Usuarios</h1>
			<p class="mt-2 max-w-3xl text-sm leading-relaxed text-base-content/75">
				Crea y administra las cuentas del equipo. Solo el lead puede hacerlo. Las cuentas nuevas
				entran con su correo y una contraseña inicial (por defecto <strong>FlowDesk123!</strong> si
				no defines otra), y el lead puede cambiar los datos o restablecer la contraseña de cada
				perfil.
			</p>
		</div>
	</div>
</section>

{#if !data.allowed}
	<div class="mt-4">
		<FriendlyNotice
			title="Esta sección es del lead"
			message="Tu rol puede usar el tablero, pero no administrar cuentas."
		/>
	</div>
{:else}
	{#if form?.rolesError}
		<div class="mt-4">
			<FriendlyNotice compact title="No pudimos guardar los roles" message={form.rolesError} />
		</div>
	{/if}
	{#if form?.rolesSuccess}
		<div class="mt-4">
			<FriendlyNotice
				compact
				tone="success"
				title="Roles actualizados"
				message="Los roles de equipo quedaron guardados."
			/>
		</div>
	{/if}

	<div class="mt-4 grid gap-4 lg:grid-cols-[minmax(0,1fr)_22rem]">
		<section class="rounded border border-base-300 bg-base-100">
			<header class="border-b border-base-200 px-5 py-4">
				<h2 class="font-display text-xl">Nueva cuenta</h2>
				<p class="mt-1 text-sm text-base-content/70">
					La persona entra con este correo y la contraseña inicial. Elige solo el rol que necesita.
				</p>
			</header>

			{#if form?.error}
				<div class="px-5 pt-4">
					<FriendlyNotice compact title="No pudimos crear la cuenta" message={form.error} />
				</div>
			{/if}
			{#if form?.success}
				<div class="px-5 pt-4">
					<FriendlyNotice
						compact
						tone="success"
						title="Cuenta creada"
						message={`${form.createdName} ya puede entrar con ${form.emailValue}. Contraseña inicial: ${
							form.usedDefaultPassword ? 'FlowDesk123!' : 'la que definiste'
						}.`}
					/>
				</div>
			{/if}

			<form
				method="post"
				action="?/create"
				class="space-y-4 p-5"
				onsubmit={() => (saving = true)}
			>
				<label class="form-control">
					<span class="label-text text-xs">Nombre</span>
					<input
						type="text"
						name="display_name"
						class="input input-bordered input-sm w-full"
						placeholder="Nombre de la persona"
						bind:value={displayName}
						required
						minlength="2"
						maxlength="80"
						autocomplete="off"
					/>
				</label>

				<label class="form-control">
					<span class="label-text text-xs">Correo</span>
					<input
						type="email"
						name="email"
						class="input input-bordered input-sm w-full"
						placeholder="nombre@equipo.com"
						bind:value={email}
						required
						autocomplete="off"
					/>
				</label>

				<label class="form-control">
					<span class="label-text text-xs">Rol</span>
					<select name="role" class="select select-bordered select-sm w-full" bind:value={role}>
						<option value="desarrollador">Desarrollador</option>
						<option value="practicante">Practicante</option>
						<option value="lector">Solo documentación (solo ve Documentación)</option>
					</select>
				</label>

				<label class="form-control">
					<span class="label-text text-xs">Contraseña inicial (opcional)</span>
					<input
						type="password"
						name="password"
						class="input input-bordered input-sm w-full"
						placeholder="FlowDesk123!"
						autocomplete="new-password"
					/>
					<span class="mt-1 block text-xs text-base-content/60">
						Déjala vacía para usar FlowDesk123!.
					</span>
				</label>

				<div class="flex items-center justify-between gap-3 border-t border-base-200 pt-4">
					<p class="text-xs text-base-content/65">El rol de lead no se puede asignar desde aquí.</p>
					<button type="submit" class="btn btn-primary btn-sm gap-1.5" disabled={saving}>
						<UserPlusIcon size={15} />
						{saving ? 'Creando…' : 'Crear usuario'}
					</button>
				</div>
			</form>
		</section>

		<section class="rounded border border-base-300 bg-base-100">
			<header class="flex items-center justify-between border-b border-base-200 px-5 py-4">
				<h2 class="font-display text-xl">Equipo actual</h2>
				<span class="badge badge-ghost badge-sm">{data.users.length}</span>
			</header>
			<ul class="divide-y divide-base-200">
				{#each data.users as user}
					<li class="px-5 py-4">
						<div class="flex items-start justify-between gap-3">
							<div class="min-w-0">
								<p class="truncate text-sm font-medium">{user.display_name}</p>
								<p class="mt-0.5 truncate text-xs text-base-content/65">{user.email}</p>
								<p class="mt-0.5 text-xs text-base-content/65">
									{ROLE_LABELS[user.role as keyof typeof ROLE_LABELS] ?? user.role}
								</p>
							</div>
							{#if user.role === 'lead'}
								<span class="badge badge-outline badge-sm">Lead</span>
							{/if}
						</div>

						{#if form?.memberError && form.profileId === user.id}
							<div class="mt-3">
								<FriendlyNotice compact title="No pudimos guardar los cambios" message={form.memberError} />
							</div>
						{/if}
						{#if form?.memberSuccess && form.profileId === user.id}
							<div class="mt-3">
								<FriendlyNotice
									compact
									tone="success"
									title="Cambios guardados"
									message={form.memberPasswordChanged
										? 'Los datos y la contraseña quedaron guardados.'
										: 'Los datos quedaron guardados.'}
								/>
							</div>
						{/if}

						<details class="mt-3 rounded border border-base-200">
							<summary class="cursor-pointer select-none px-3 py-2 text-xs font-medium text-base-content/80">
								Editar datos y contraseña
							</summary>
							<form method="post" action="?/update" class="space-y-3 border-t border-base-200 p-3" use:enhance>
								<input type="hidden" name="profile_id" value={user.id} />
								<label class="form-control">
									<span class="label-text text-xs">Nombre</span>
									<input
										type="text"
										name="display_name"
										class="input input-bordered input-sm w-full"
										value={user.display_name}
										required
										minlength="2"
										maxlength="80"
										autocomplete="off"
									/>
								</label>
								<label class="form-control">
									<span class="label-text text-xs">Correo</span>
									<input
										type="email"
										name="email"
										class="input input-bordered input-sm w-full"
										value={user.email}
										required
										autocomplete="off"
									/>
								</label>
								<label class="form-control">
									<span class="label-text text-xs">Rol</span>
									<select name="role" class="select select-bordered select-sm w-full">
										{#each EDIT_ROLES as editRole}
											<option value={editRole} selected={editRole === user.role}>{ROLE_LABELS[editRole]}</option>
										{/each}
									</select>
								</label>
								<label class="form-control">
									<span class="label-text text-xs">Nueva contraseña (opcional)</span>
									<input
										type="password"
										name="password"
										class="input input-bordered input-sm w-full"
										placeholder="Déjala vacía para no cambiarla"
										autocomplete="new-password"
									/>
									<span class="mt-1 block text-xs text-base-content/60">
										Mínimo 8 caracteres. Cambiarla no cierra la sesión actual de la persona.
									</span>
								</label>
								<button type="submit" class="btn btn-primary btn-xs">Guardar cambios</button>
							</form>
						</details>

						<form method="post" action="?/setRoles" class="mt-3 space-y-2" use:enhance>
							<input type="hidden" name="profile_id" value={user.id} />
							<p class="text-xs font-medium text-base-content/80">Roles de equipo</p>
							<RoleMultiSelect
								roles={data.roles}
								selected={data.roleAssignments[user.id] ?? []}
							/>
							<button type="submit" class="btn btn-primary btn-xs">Guardar roles</button>
						</form>
					</li>
				{/each}
			</ul>
			{#if data.loadError}
				<p class="border-t border-base-200 px-5 py-3 text-xs text-base-content/65">
					No pudimos cargar la lista completa.
				</p>
			{/if}
		</section>
	</div>

	<div class="mt-4 flex items-start gap-2 rounded border border-base-300 bg-base-100 px-4 py-3 text-xs text-base-content/70">
		<CheckCircleIcon size={16} class="mt-0.5 shrink-0 text-success" />
		<p>
			Las cuentas nuevas se crean en Supabase y reciben su perfil en KanBea automáticamente.
			Las contraseñas se guardan protegidas y el lead puede restablecerlas desde cada perfil.
			También puede entrar con “Enviar enlace” en el login.
		</p>
	</div>
{/if}
