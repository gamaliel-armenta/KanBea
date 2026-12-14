export const PROJECT_MODULES = ['requirements', 'risks', 'decisions'] as const;
export type ModuleName = (typeof PROJECT_MODULES)[number];

export const MODULE_META: Record<
	ModuleName,
	{ label: string; singular: string; description: string; table: string }
> = {
	requirements: {
		label: 'Requisitos',
		singular: 'requisito',
		description: 'Historias de usuario con criterios de aceptación y trazabilidad hacia tareas.',
		table: 'requirements'
	},
	risks: {
		label: 'Riesgos',
		singular: 'riesgo',
		description: 'Matriz probabilidad × impacto, mitigación y contingencia.',
		table: 'risks'
	},
	decisions: {
		label: 'Decisiones',
		singular: 'decisión',
		description: 'Registro de decisiones con contexto, alternativas y justificación.',
		table: 'decisions'
	}
};

export function isModuleName(value: string): value is ModuleName {
	return (PROJECT_MODULES as readonly string[]).includes(value);
}
