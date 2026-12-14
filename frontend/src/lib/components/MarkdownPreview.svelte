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
