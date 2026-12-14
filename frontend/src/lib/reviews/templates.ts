import type { ChecklistItem, ReviewResult, ReviewStatus, ReviewType } from '#lib/types';

export interface ReviewTemplate {
	id: ReviewType;
	label: string;
	short: string;
	description: string;
	items: string[];
}

/**
 * Plantillas basadas en el formato "Revisión por par de análisis" v5.2
 * (CRN, HU, ECU, MCU, casos de prueba, prototipo y EIU).
 * Se condensaron los puntos repetidos o de formato para que la revisión
 * quepa en una sesión de 30–45 minutos.
 */
export const REVIEW_TEMPLATES: ReviewTemplate[] = [
	{
		id: 'crn',
		label: 'CRN · Reglas de negocio',
		short: 'CRN',
		description: 'Reglas únicas, claras, rastreables y sin ambigüedades.',
		items: [
			'Cada regla de negocio tiene un identificador único.',
			'La descripción de la regla es clara y no ambigua.',
			'La regla está ligada a un requerimiento u origen rastreable.',
			'No se usan fórmulas abiertas como “etc.” o “y similares”.',
			'Las condiciones, excepciones y resultados están explícitos.',
			'Las reglas no se contradicen entre sí.',
			'Los mensajes y alertas asociados están definidos.',
			'El responsable de validar la regla está identificado.'
		]
	},
	{
		id: 'hu',
		label: 'HU · Historias de usuario',
		short: 'HU',
		description: 'Formato, criterios de aceptación, alcance y valor.',
		items: [
			'Usa el formato “Como [usuario], quiero [acción], para [resultado]”.',
			'La historia es comprensible sin contexto externo.',
			'Los criterios de aceptación son específicos y verificables.',
			'Los criterios permiten diseñar pruebas sin ambigüedad.',
			'La historia entrega valor al usuario o al negocio.',
			'Tiene tamaño estimado y cabe en una iteración.',
			'Los mensajes y alertas de la historia son correctos.',
			'Los requerimientos funcionales y no funcionales están cubiertos.',
			'El alcance coincide con la estimación inicial.',
			'Cada requerimiento se puede rastrear hasta su origen.'
		]
	},
	{
		id: 'ecu',
		label: 'ECU · Casos de uso',
		short: 'ECU',
		description: 'Actores, flujos, precondiciones y cobertura.',
		items: [
			'Los casos de uso cubren todos los requerimientos del alcance.',
			'Actores y nombres de actores están definidos correctamente.',
			'Cada caso de uso está dirigido al actor correcto.',
			'Las precondiciones y postcondiciones son necesarias y suficientes.',
			'El flujo principal y los alternos son coherentes.',
			'Los diagramas de actividad y estado son correctos.',
			'Las referencias cruzadas y la trazabilidad están completas.',
			'Los escenarios de alertas y mensajes están considerados.',
			'No hay casos de uso redundantes o innecesarios.'
		]
	},
	{
		id: 'mcu',
		label: 'MCU · Modelo de casos de uso',
		short: 'MCU',
		description: 'Alcance del sistema, actores y relaciones.',
		items: [
			'Todos los casos de uso del alcance están considerados.',
			'Los actores están definidos en el diagrama.',
			'Los nombres y responsabilidades de los actores son correctos.',
			'Cada caso de uso está relacionado con su actor.',
			'La descripción del sistema o subsistema es clara.',
			'El objetivo del sistema está descrito.',
			'Las relaciones entre casos de uso son correctas.',
			'El diagrama es consistente con el resto del análisis.'
		]
	},
	{
		id: 'casos_prueba',
		label: 'Casos de prueba',
		short: 'QA',
		description: 'Cobertura, repetibilidad, datos y evidencia.',
		items: [
			'El formato del script de prueba es el oficial.',
			'Cada caso de prueba tiene identificador único.',
			'El caso indica diseñador, descripción y pasos.',
			'Todos los pasos tienen resultado esperado.',
			'Incluye happy path y al menos un caso negativo.',
			'Incluye al menos un caso no funcional cuando aplica.',
			'Los datos y entradas de prueba están identificados.',
			'La secuencia y dependencias entre casos son correctas.',
			'La prioridad o urgencia está clasificada.',
			'No hay casos duplicados que validen lo mismo.',
			'Los prerrequisitos de configuración están considerados.',
			'Se cubren formatos, cálculos, tipos, tamaños y obligatorios.'
		]
	},
	{
		id: 'prototipo',
		label: 'Prototipo',
		short: 'UX',
		description: 'Calidad, usabilidad, coherencia y accesibilidad.',
		items: [
			'La información de captura es útil y no redundante.',
			'El diseño permite completar tareas de forma rápida.',
			'El diseño es accesible (contraste, foco, teclado).',
			'El diseño atiende problemas de usabilidad investigados.',
			'El diseño está optimizado para la plataforma objetivo.',
			'El diseño es intuitivo y fácil de aprender.',
			'La navegación y la jerarquía visual son claras.',
			'El diseño da feedback útil durante la interacción.',
			'El estilo, tipografía y color son consistentes.',
			'El flujo es lógico y cubre las historias comprometidas.'
		]
	},
	{
		id: 'eiu',
		label: 'EIU · Interacción de usuario',
		short: 'EIU',
		description: 'Pantallas, elementos, campos y flujos del ECU.',
		items: [
			'Los ECU están correctamente relacionados con el EIU.',
			'El documento referencia los casos de uso correspondientes.',
			'Los escenarios de alertas y mensajes son correctos.',
			'Todos los flujos del ECU están representados en páginas.',
			'Todas las pantallas del prototipo están incluidas.',
			'Todos los elementos de diseño están descritos.',
			'La descripción de campos tiene la información necesaria.',
			'Los estados vacíos, error y carga están contemplados.'
		]
	},
	{
		id: 'codigo',
		label: 'Código · Pull request',
		short: 'PR',
		description: 'Legibilidad, pruebas, seguridad y mantenibilidad.',
		items: [
			'Los nombres de variables, funciones y tipos son claros.',
			'La lógica compleja tiene comentarios o se puede seguir.',
			'Hay pruebas para el comportamiento nuevo o modificado.',
			'Los errores se manejan y no se silencian.',
			'No hay secretos, credenciales ni datos personales expuestos.',
			'No hay código muerto, duplicado o comentado sin motivo.',
			'La documentación o el README se actualizaron si hacía falta.',
			'El cambio respeta RLS, permisos y validaciones del servidor.',
			'El tamaño del PR permite revisarlo en una sesión.',
			'El cambio cumple los criterios de aceptación de la tarjeta.'
		]
	}
];

export function reviewTemplate(type: ReviewType | null): ReviewTemplate {
	return REVIEW_TEMPLATES.find((template) => template.id === type) ?? REVIEW_TEMPLATES[0]!;
}

export function buildChecklist(type: ReviewType | null): ChecklistItem[] {
	return reviewTemplate(type).items.map((label, index) => ({
		id: `${type ?? 'codigo'}-${index + 1}`,
		label,
		result: 'na',
		observation: ''
	}));
}

export const REVIEW_STATUS_META: Record<ReviewStatus, { label: string; className: string }> = {
	pending: { label: 'Pendiente', className: 'badge-warning' },
	in_progress: { label: 'En revisión', className: 'badge-info' },
	changes_requested: { label: 'Cambios pedidos', className: 'badge-warning' },
	approved: { label: 'Aprobada', className: 'badge-success' }
};

export const REVIEW_RESULT_META: Record<ReviewResult, { label: string; className: string }> = {
	pending: { label: 'Sin resultado', className: 'badge-ghost' },
	accepted: { label: 'Aceptado', className: 'badge-success' },
	rejected: { label: 'Rechazado', className: 'badge-warning' }
};

export function checklistProgress(items: ChecklistItem[] | null): { done: number; total: number; pct: number } {
	if (!items?.length) return { done: 0, total: 0, pct: 0 };
	const done = items.filter((item) => item.result !== 'na').length;
	return { done, total: items.length, pct: Math.round((done / items.length) * 100) };
}

export function parseChecklist(value: unknown): ChecklistItem[] {
	if (!Array.isArray(value)) return [];
	return value.flatMap((item) => {
		if (!item || typeof item !== 'object') return [];
		const candidate = item as Partial<ChecklistItem>;
		if (typeof candidate.label !== 'string') return [];
		return [
			{
				id: typeof candidate.id === 'string' ? candidate.id : candidate.label,
				label: candidate.label,
				result: candidate.result === 'si' || candidate.result === 'no' ? candidate.result : 'na',
				observation: typeof candidate.observation === 'string' ? candidate.observation : ''
			}
		];
	});
}
