<script lang="ts">
	import { onMount } from 'svelte';

	type Active = {
		element: HTMLElement;
		title: string;
		nativeSuppressed: boolean;
	};

	let tip: HTMLDivElement | null = $state(null);
	let active: Active | null = null;

	function positionTooltip(element: HTMLElement) {
		if (!tip) return;
		const rect = element.getBoundingClientRect();
		const width = tip.offsetWidth;
		const height = tip.offsetHeight;
		const margin = 8;
		const center = rect.left + rect.width / 2;
		const left = Math.min(Math.max(center - width / 2, margin), window.innerWidth - width - margin);
		const above = rect.top - height - margin;
		const top = above >= margin ? above : Math.min(rect.bottom + margin, window.innerHeight - height - margin);
		// La posición siempre viaja con transform: nunca animamos left/top.
		tip.style.transform = `translate3d(${Math.round(left)}px, ${Math.round(top)}px, 0)`;
	}

	function show(element: HTMLElement, fromPointer: boolean) {
		const title = element.getAttribute('title')?.trim();
		if (!title) return;

		if (active && active.element !== element) hide();

		if (!active) {
			// Quitamos el title nativo mientras mostramos el nuestro para evitar el retraso del navegador.
			element.removeAttribute('title');
			active = { element, title, nativeSuppressed: true };
		} else if (fromPointer && !active.nativeSuppressed) {
			element.removeAttribute('title');
			active.nativeSuppressed = true;
		}

		if (!tip) return;
		tip.textContent = title;
		tip.dataset.open = 'true';
		positionTooltip(element);
	}

	function hide() {
		if (!active) return;
		if (active.nativeSuppressed) {
			active.element.setAttribute('title', active.title);
		}
		active = null;
		if (tip) {
			tip.dataset.open = 'false';
			tip.textContent = '';
		}
	}

	function titledElement(target: EventTarget | null) {
		if (!(target instanceof Element)) return null;
		const element = target.closest('[title]');
		return element instanceof HTMLElement ? element : null;
	}

	onMount(() => {
		function onPointerOver(event: Event) {
			const element = titledElement(event.target);
			if (element) show(element, true);
		}

		function onPointerOut(event: Event) {
			if (!active) return;
			const related = (event as PointerEvent).relatedTarget;
			if (related instanceof Node && active.element.contains(related)) return;
			if (document.activeElement === active.element) return;
			hide();
		}

		function onFocusIn(event: Event) {
			const element = titledElement(event.target);
			// En foco no suprimimos el title: sigue disponible para tecnología de asistencia.
			if (element && (!active || active.element !== element)) show(element, false);
		}

		function onFocusOut(event: Event) {
			if (!active) return;
			const related = (event as FocusEvent).relatedTarget;
			if (related instanceof Node && active.element.contains(related)) return;
			hide();
		}

		const onViewportChange = () => hide();

		document.addEventListener('pointerover', onPointerOver);
		document.addEventListener('pointerout', onPointerOut);
		document.addEventListener('focusin', onFocusIn);
		document.addEventListener('focusout', onFocusOut);
		window.addEventListener('scroll', onViewportChange, true);
		window.addEventListener('resize', onViewportChange);

		return () => {
			document.removeEventListener('pointerover', onPointerOver);
			document.removeEventListener('pointerout', onPointerOut);
			document.removeEventListener('focusin', onFocusIn);
			document.removeEventListener('focusout', onFocusOut);
			window.removeEventListener('scroll', onViewportChange, true);
			window.removeEventListener('resize', onViewportChange);
			hide();
		};
	});
</script>

<div bind:this={tip} class="instant-tooltip" role="tooltip" aria-hidden="true" data-open="false"></div>
