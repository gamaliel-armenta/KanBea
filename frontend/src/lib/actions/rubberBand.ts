/**
 * Elasticidad de borde para un carril horizontal.
 * Resiste el gesto con una transformación amortiguada y regresa con un resorte.
 * Solo usa transform: el layout y el scroll nativo no se tocan.
 */
export function rubberBand(node: HTMLElement) {
	let pull = 0;
	let timer: ReturnType<typeof setTimeout> | undefined;
	const maxPull = 28;

	function atEdge(direction: number) {
		const max = node.scrollWidth - node.clientWidth;
		if (max <= 0) return false;
		if (direction < 0) return node.scrollLeft <= 0;
		return node.scrollLeft >= max - 1;
	}

	function release() {
		if (pull === 0) return;
		node.style.transition = 'transform 0.58s var(--ease-spring)';
		node.style.transform = 'translate3d(0, 0, 0)';
		pull = 0;
		timer = setTimeout(() => {
			node.style.transition = '';
			node.style.transform = '';
			node.style.willChange = '';
		}, 620);
	}

	function onWheel(event: WheelEvent) {
		if (event.deltaX === 0 || Math.abs(event.deltaX) <= Math.abs(event.deltaY)) return;
		const direction = Math.sign(event.deltaX);
		if (!atEdge(direction)) return;

		event.preventDefault();
		node.style.willChange = 'transform';
		pull = Math.max(-maxPull, Math.min(maxPull, pull + event.deltaX * 0.22));
		node.style.transition = 'none';
		node.style.transform = `translate3d(${pull}px, 0, 0)`;

		clearTimeout(timer);
		timer = setTimeout(release, 130);
	}

	node.addEventListener('wheel', onWheel, { passive: false });

	return {
		destroy() {
			clearTimeout(timer);
			node.removeEventListener('wheel', onWheel);
			node.style.transition = '';
			node.style.transform = '';
			node.style.willChange = '';
		}
	};
}
