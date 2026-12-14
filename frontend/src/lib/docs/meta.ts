import type { DocumentStatus, DocumentType } from '#lib/types';

export const DOC_TYPE_META: Record<
	DocumentType,
	{ label: string; short: string; description: string; template: string }
> = {
	adr: {
		label: 'ADR · decisión de arquitectura',
		short: 'ADR',
		description: 'Contexto, decisión, alternativas y consecuencias.',
		template: `# Contexto

¿Qué situación exige una decisión? ¿Qué restricciones aplican?

# Decisión

¿Qué se decidió y por qué?

# Alternativas consideradas

- Alternativa A: ventajas y costo.
- Alternativa B: ventajas y costo.

# Consecuencias

- Positivas:
- Negativas:
- Seguimiento:
`
	},
	runbook: {
		label: 'Runbook · operación',
		short: 'RUN',
		description: 'Pasos reproducibles para operar o recuperar un servicio.',
		template: `# Objetivo

¿Qué resuelve este runbook?

# Requisitos

- Acceso:
- Herramientas:
- Ventana de mantenimiento:

# Pasos

1. 
2. 
3. 

# Verificación

¿Cómo sabemos que quedó bien?

# Rollback

¿Cómo se revierte?
`
	},
	charter: {
		label: 'Team charter',
		short: 'CHARTER',
		description: 'Acuerdos del equipo: cómo trabajamos y qué no hacemos.',
		template: `# Propósito

# Acuerdos de trabajo

- WIP:
- Revisiones:
- Comunicación:
- Horarios de foco:

# Decisiones que no se reabren sin conversación

# Cómo pedimos ayuda

# Qué hacemos cuando algo se bloquea
`
	},
	decision: {
		label: 'Registro de decisión',
		short: 'DEC',
		description: 'Decisión operativa con fecha, dueño y efecto.',
		template: `# Decisión

# Fecha y dueño

# Motivo

# Impacto

# Revisión
`
	},
	risk: {
		label: 'Risk log',
		short: 'RISK',
		description: 'Riesgo, probabilidad, impacto, mitigación y dueño.',
		template: `# Riesgo

# Probabilidad

Alta / Media / Baja

# Impacto

Alto / Medio / Bajo

# Mitigación

# Dueño

# Fecha de revisión
`
	},
	other: {
		label: 'Otro documento',
		short: 'DOC',
		description: 'Notas, guía o referencia interna.',
		template: `# Título

Contenido en Markdown.
`
	}
};

export const DOC_TYPES: DocumentType[] = ['adr', 'runbook', 'charter', 'decision', 'risk', 'other'];

export const DOC_STATUS_META: Record<DocumentStatus, { label: string; className: string }> = {
	draft: { label: 'Borrador', className: 'badge-warning' },
	active: { label: 'Activo', className: 'badge-success' },
	archived: { label: 'Archivado', className: 'badge-ghost' }
};
