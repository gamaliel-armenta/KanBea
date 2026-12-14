<script lang="ts">
	import {
		ListChecksIcon,
		ScalesIcon,
		WarningIcon,
		BooksIcon,
		GitPullRequestIcon
	} from 'phosphor-svelte';
	import Mascot from '#lib/components/Mascot.svelte';
	import ProjectTabs from '#lib/components/ProjectTabs.svelte';

	const modules = [
		{
			href: '/project/requirements',
			label: 'Requisitos',
			icon: ListChecksIcon,
			what: 'Guarda las historias de usuario: quién necesita algo, qué necesita y para qué le sirve.',
			when: 'Úsalo cuando aparezca una necesidad nueva, antes de convertirla en tarea.',
			fields: 'Como / quiero / para, criterios de aceptación, prioridad, tamaño, dueño y tarea relacionada.'
		},
		{
			href: '/project/risks',
			label: 'Riesgos',
			icon: WarningIcon,
			what: 'Registra lo que podría salir mal y cómo lo vamos a mitigar o contener.',
			when: 'Úsalo cuando detectes una dependencia, una suposición frágil o un riesgo técnico.',
			fields: 'Probabilidad (0–10), impacto (0–10), magnitud, mitigación, contingencia y dueño.'
		},
		{
			href: '/project/decisions',
			label: 'Decisiones',
			icon: ScalesIcon,
			what: 'Deja por escrito qué se decidió, qué alternativas había y por qué se eligió una.',
			when: 'Úsalo cuando una decisión afecte el diseño, el alcance o el trabajo de más de una persona.',
			fields: 'Contexto, alternativas, decisión, justificación, consecuencias, riesgos y contingencia.'
		}
	];
</script>

<svelte:head>
	<title>Guía del proyecto · FlowDesk</title>
</svelte:head>

<div class="mx-auto w-full max-w-[96rem] space-y-4 animate-rise">
	<header class="card border-4 border-base-300 bg-neutral text-neutral-content shadow-sm" title="Explicación de los módulos del proyecto">
		<div class="card-body gap-4 p-5 sm:p-7">
			<div class="flex items-start justify-between gap-4">
				<div class="flex items-start gap-3">
					<Mascot size={58} mood="happy" class="mt-1 hidden text-neutral-content sm:block" />
					<div>
						<span class="badge badge-sm border-white/15 bg-white/10 text-neutral-content/75" title="Ayuda contextual">
							PROYECTO · GUÍA
						</span>
						<h1 class="mt-3 font-display text-3xl leading-tight sm:text-4xl" title="Qué guarda cada módulo y cuándo usarlo">Guía de módulos</h1>
						<p class="mt-2 max-w-2xl text-sm text-neutral-content/70">
							Un módulo por pregunta. Si no sabes dónde va algo, empieza por la pregunta que intentas responder.
						</p>
					</div>
				</div>
			</div>
		</div>
	</header>

	<ProjectTabs active="guide" />

	<div class="grid gap-4 lg:grid-cols-3">
		{#each modules as item}
			<a
				href={item.href}
				class="card border-4 border-base-300 bg-base-100 transition-colors hover:border-primary/40 focus-visible:border-primary"
				title={`Ir a ${item.label}`}
			>
				<div class="card-body gap-2 p-5">
					<div class="flex items-center gap-2">
						<span class="grid h-9 w-9 place-items-center rounded-xl bg-primary/10 text-primary" title={`Icono de ${item.label}`}>
							<item.icon size={19} />
						</span>
						<h2 class="font-display text-xl">{item.label}</h2>
					</div>
					<p class="text-sm leading-relaxed text-base-content/75">{item.what}</p>
					<p class="text-xs leading-relaxed text-base-content/60"><strong>Cuándo:</strong> {item.when}</p>
					<p class="text-xs leading-relaxed text-base-content/50"><strong>Qué guarda:</strong> {item.fields}</p>
				</div>
			</a>
		{/each}
	</div>

	<div class="card border-4 border-base-300 bg-base-100 shadow-sm" title="Cómo se conectan los módulos">
		<div class="card-body gap-4 p-5 sm:p-7">
			<div class="flex items-center gap-2">
				<Mascot size={34} mood="calm" class="text-base-content" />
				<h2 class="font-display text-xl">Cómo se conectan</h2>
			</div>
			<ol class="grid gap-3 text-sm leading-relaxed text-base-content/75 sm:grid-cols-2 lg:grid-cols-4">
				<li class="rounded-xl bg-base-200/60 p-3" title="Punto de partida">
					<span class="block text-[10px] font-semibold uppercase tracking-[0.14em] text-base-content/45">1 · Necesidad</span>
					Un <strong>requisito</strong> describe qué necesita el equipo o el cliente.
				</li>
				<li class="rounded-xl bg-base-200/60 p-3" title="Lo que puede salir mal">
					<span class="block text-[10px] font-semibold uppercase tracking-[0.14em] text-base-content/45">2 · Incertidumbre</span>
					Un <strong>riesgo</strong> anota lo que puede complicar ese requisito y cómo lo cuidamos.
				</li>
				<li class="rounded-xl bg-base-200/60 p-3" title="La decisión y su porqué">
					<span class="block text-[10px] font-semibold uppercase tracking-[0.14em] text-base-content/45">3 · Rumbo</span>
					Una <strong>decisión</strong> explica el camino elegido y sus consecuencias.
				</li>
				<li class="rounded-xl bg-base-200/60 p-3" title="El trabajo visible del día a día">
					<span class="block text-[10px] font-semibold uppercase tracking-[0.14em] text-base-content/45">4 · Ejecución</span>
					Los requisitos se relacionan con tareas del <a class="link link-primary" href="/board" title="Ir al tablero">tablero</a>, y su revisión vive en <a class="link link-primary" href="/reviews" title="Ir a revisiones">Revisiones</a>.
				</li>
			</ol>
			<div class="flex flex-wrap items-center gap-2 border-t border-base-200 pt-3 text-xs text-base-content/55">
				<BooksIcon size={15} />
				<span>La documentación extensa (ADR, runbooks, charter) sigue en</span>
				<a class="link link-primary" href="/docs" title="Ir a documentación">Documentación</a>.
				<GitPullRequestIcon size={15} class="ml-2" />
				<span>La revisión de código vive en <a class="link link-primary" href="/reviews" title="Ir a revisiones">Revisiones</a>.</span>
			</div>
		</div>
	</div>
</div>
