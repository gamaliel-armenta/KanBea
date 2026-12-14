<script lang="ts">
	import { ChatTextIcon, LockSimpleIcon, PaperPlaneRightIcon, WarningCircleIcon } from 'phosphor-svelte';
	import type { PageProps } from './$types';
	import { canWrite } from '#lib/auth/roles';
	import FriendlyNotice from '#lib/components/FriendlyNotice.svelte';

	let { data, form }: PageProps = $props();

	const recipients = $derived(data.profiles.filter((profile) => profile.role !== 'patron'));
	const canSend = $derived(canWrite(data.role));

	function dateLabel(value: string) {
		return new Date(`${value}T12:00:00`).toLocaleDateString('es-MX', {
			day: '2-digit',
			month: 'short',
			year: 'numeric'
		});
	}
</script>

<svelte:head>
	<title>Feedback SBI · FlowDesk</title>
</svelte:head>

<section class="space-y-6">
	<header class="card border border-base-300 bg-neutral text-neutral-content shadow-sm">
		<div class="card-body gap-3 p-6 sm:p-8">
			<div class="flex flex-wrap items-start justify-between gap-3">
				<div>
					<span class="badge badge-sm border-white/15 bg-white/10 text-neutral-content/75">FASE 5 · FEEDBACK</span>
					<h1 class="mt-3 font-display text-3xl leading-tight sm:text-4xl" title="Feedback privado con estructura Situación, Conducta e Impacto">Feedback SBI</h1>
					<p class="mt-2 max-w-2xl text-sm text-neutral-content/70">
						Situación, conducta e impacto. Privado entre emisor y receptor; ni el patrón puede leerlo.
					</p>
				</div>
				<span class="badge badge-outline border-white/20 text-neutral-content/70">
					<LockSimpleIcon size={13} />
					Privado
				</span>
			</div>
		</div>
	</header>

	{#if data.loadError}
		<div class="mb-4">
			<FriendlyNotice
				title="No pudimos abrir el feedback"
				message="La conversación sigue privada y guardada. Intenta de nuevo en un momento."
				detail={data.loadError}
			/>
		</div>
	{/if}

	{#if form?.error}
		<div class="alert alert-warning items-start gap-3">
			<WarningCircleIcon size={20} weight="bold" />
			<p>{form.error}</p>
		</div>
	{:else if form?.success}
		<div class="alert alert-success items-start gap-3">
			<span class="badge badge-success badge-sm">OK</span>
			<p>Feedback guardado. Solo tú y la otra persona pueden verlo.</p>
		</div>
	{/if}

	{#if canSend}
		<section class="card border border-base-300 bg-base-100 shadow-sm" aria-labelledby="feedback-form-title">
			<div class="card-body gap-4 p-5">
				<div>
					<h2 id="feedback-form-title" class="font-display text-xl" title="Hechos concretos y observables, no etiquetas">Enviar feedback</h2>
					<p class="mt-1 text-sm text-base-content/60">
						Hechos concretos, sin etiquetas. Si no puedes describir la conducta observable, todavía no es feedback.
					</p>
				</div>

				<form method="POST" action="?/create" class="grid gap-4">
					<label class="form-control w-full sm:max-w-sm">
						<span class="label-text mb-1 text-xs font-semibold uppercase tracking-[0.14em] text-base-content/55">Para</span>
						<select name="to_id" class="select select-bordered w-full border-base-300 bg-base-100" required>
							<option value="">Elige a una persona</option>
							{#each recipients as profile}
								<option value={profile.id}>{profile.display_name}</option>
							{/each}
						</select>
					</label>

					<div class="grid gap-4 lg:grid-cols-3">
						<label class="form-control w-full">
							<span class="label-text mb-1 text-xs font-semibold uppercase tracking-[0.14em] text-base-content/55">
								Situación
							</span>
							<textarea
								name="situation"
								class="textarea textarea-bordered min-h-28 w-full border-base-300 bg-base-100"
								placeholder="Cuándo y dónde ocurrió, sin interpretar."
								maxlength="2000"
								required
							></textarea>
						</label>
						<label class="form-control w-full">
							<span class="label-text mb-1 text-xs font-semibold uppercase tracking-[0.14em] text-base-content/55">
								Conducta
							</span>
							<textarea
								name="behavior"
								class="textarea textarea-bordered min-h-28 w-full border-base-300 bg-base-100"
								placeholder="Lo que hizo o dejó de hacer, observable."
								maxlength="2000"
								required
							></textarea>
						</label>
						<label class="form-control w-full">
							<span class="label-text mb-1 text-xs font-semibold uppercase tracking-[0.14em] text-base-content/55">
								Impacto
							</span>
							<textarea
								name="impact"
								class="textarea textarea-bordered min-h-28 w-full border-base-300 bg-base-100"
								placeholder="Efecto en el trabajo, el flujo o el equipo."
								maxlength="2000"
								required
							></textarea>
						</label>
					</div>

					<div class="flex justify-end">
						<button class="btn btn-accent" type="submit">
							<PaperPlaneRightIcon size={16} weight="bold" />
							Guardar feedback
						</button>
					</div>
				</form>
			</div>
		</section>
	{/if}

	<div class="grid gap-4 xl:grid-cols-2">
		<section class="card border border-base-300 bg-base-100 shadow-sm" aria-labelledby="received-title">
			<div class="card-body gap-3 p-5">
				<div class="flex items-center justify-between gap-2">
					<h2 id="received-title" class="flex items-center gap-2 font-display text-xl" title="Solo tú y la persona que lo envió pueden leerlo">
						<ChatTextIcon size={18} />
						Recibido
					</h2>
					<span class="badge badge-outline border-base-300 text-base-content/60">{data.received.length}</span>
				</div>

				{#if data.received.length === 0}
					<p class="text-sm text-base-content/55">Nada recibido todavía.</p>
				{:else}
					<ul class="space-y-3">
						{#each data.received as item (item.id)}
							<li class="rounded-2xl border border-base-300 bg-base-200/35 p-4">
								<div class="flex flex-wrap items-center justify-between gap-2">
									<p class="text-sm font-semibold">De {item.from_name}</p>
									<time class="text-xs text-base-content/45" datetime={item.date}>{dateLabel(item.date)}</time>
								</div>
								<dl class="mt-3 space-y-2 text-sm">
									<div>
										<dt class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">Situación</dt>
										<dd class="mt-0.5 text-base-content/80">{item.situation}</dd>
									</div>
									<div>
										<dt class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">Conducta</dt>
										<dd class="mt-0.5 text-base-content/80">{item.behavior}</dd>
									</div>
									<div>
										<dt class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">Impacto</dt>
										<dd class="mt-0.5 text-base-content/80">{item.impact}</dd>
									</div>
								</dl>
							</li>
						{/each}
					</ul>
				{/if}
			</div>
		</section>

		<section class="card border border-base-300 bg-base-100 shadow-sm" aria-labelledby="sent-title">
			<div class="card-body gap-3 p-5">
				<div class="flex items-center justify-between gap-2">
					<h2 id="sent-title" class="flex items-center gap-2 font-display text-xl">
						<PaperPlaneRightIcon size={18} />
						Enviado
					</h2>
					<span class="badge badge-outline border-base-300 text-base-content/60">{data.sent.length}</span>
				</div>

				{#if data.sent.length === 0}
					<p class="text-sm text-base-content/55">Aún no has enviado feedback.</p>
				{:else}
					<ul class="space-y-3">
						{#each data.sent as item (item.id)}
							<li class="rounded-2xl border border-base-300 bg-base-200/35 p-4">
								<div class="flex flex-wrap items-center justify-between gap-2">
									<p class="text-sm font-semibold">Para {item.to_name}</p>
									<time class="text-xs text-base-content/45" datetime={item.date}>{dateLabel(item.date)}</time>
								</div>
								<dl class="mt-3 space-y-2 text-sm">
									<div>
										<dt class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">Situación</dt>
										<dd class="mt-0.5 text-base-content/80">{item.situation}</dd>
									</div>
									<div>
										<dt class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">Conducta</dt>
										<dd class="mt-0.5 text-base-content/80">{item.behavior}</dd>
									</div>
									<div>
										<dt class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">Impacto</dt>
										<dd class="mt-0.5 text-base-content/80">{item.impact}</dd>
									</div>
								</dl>
							</li>
						{/each}
					</ul>
				{/if}
			</div>
		</section>
	</div>
</section>
