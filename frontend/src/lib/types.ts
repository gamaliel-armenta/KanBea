export type Role = 'lead' | 'desarrollador' | 'practicante' | 'patron' | 'lector';

export type TaskStatus = 'backlog' | 'ready' | 'in_progress' | 'blocked' | 'in_review' | 'done';
export type BoardColumnId = TaskStatus | 'pending';

export type TaskSize = 'S' | 'M' | 'L';

export type TaskKind =
	| 'frontend'
	| 'backend'
	| 'bug'
	| 'docs'
	| 'ops'
	| 'qa'
	| 'ux'
	| 'security'
	| 'data';

export const TASK_KINDS: { value: TaskKind; label: string; prefix: string; hint: string }[] = [
	{ value: 'frontend', label: 'Frontend', prefix: 'FT', hint: 'Interfaz Svelte, estilos, accesibilidad' },
	{ value: 'backend', label: 'Backend', prefix: 'BK', hint: 'API C#, reglas, persistencia' },
	{ value: 'bug', label: 'Bug', prefix: 'BUG', hint: 'Defecto reportado y reproducible' },
	{ value: 'docs', label: 'Documentación', prefix: 'DOC', hint: 'ADR, runbook, guía o decisión' },
	{ value: 'ops', label: 'Operación', prefix: 'OPS', hint: 'Despliegue, CI/CD, infraestructura' },
	{ value: 'qa', label: 'Pruebas', prefix: 'QA', hint: 'Casos, regresión, evidencia de prueba' },
	{ value: 'ux', label: 'UX', prefix: 'UX', hint: 'Investigación, flujo, prototipo' },
	{ value: 'security', label: 'Seguridad', prefix: 'SEC', hint: 'RLS, auth, dependencias, datos' },
	{ value: 'data', label: 'Datos', prefix: 'DATA', hint: 'Esquema, migraciones, consultas' }
];

export function taskKind(value: string): TaskKind {
	return (TASK_KINDS.find((kind) => kind.value === value)?.value ?? 'frontend') as TaskKind;
}

export function taskKindMeta(value: string) {
	return TASK_KINDS.find((kind) => kind.value === value) ?? TASK_KINDS[0]!;
}

export interface Profile {
	id: string;
	display_name: string;
	role: Role;
}

export interface Task {
	id: string;
	code: string;
	title: string;
	description: string;
	kind: TaskKind;
	status: TaskStatus;
	owner_id: string | null;
	size: TaskSize;
	due_date: string | null;
	started_at: string | null;
	blocked_reason: string | null;
	blocked_since: string | null;
	pr_url: string | null;
	evidence: string | null;
	pending: boolean;
	created_at: string;
	moved_at: string;
	done_at: string | null;
	archived_at: string | null;
}

export interface MeResponse {
	id: string;
	displayName: string;
	role: Role;
	email: string | null;
}

export interface TaskCriterion {
	id: string;
	task_id: string;
	text: string;
	checked: boolean;
	sort_order: number;
}

export type ReviewStatus = 'pending' | 'in_progress' | 'changes_requested' | 'approved';
export type ReviewResult = 'pending' | 'accepted' | 'rejected';
export type ReviewType =
	| 'crn'
	| 'hu'
	| 'ecu'
	| 'mcu'
	| 'casos_prueba'
	| 'prototipo'
	| 'eiu'
	| 'codigo';

export type ChecklistResult = 'si' | 'no' | 'na';

export interface ChecklistItem {
	id: string;
	label: string;
	result: ChecklistResult;
	observation: string;
}

export interface Review {
	id: string;
	code: string;
	task_id: string | null;
	artifact_name: string | null;
	review_type: ReviewType | null;
	complexity: number | null;
	pr_url: string | null;
	requested_by: string;
	reviewer_id: string;
	status: ReviewStatus;
	result: ReviewResult;
	requested_at: string;
	completed_at: string | null;
	checklist: ChecklistItem[] | Record<string, boolean> | null;
	notes: string | null;
}

export type DocumentType = 'adr' | 'runbook' | 'charter' | 'decision' | 'risk' | 'other';
export type DocumentStatus = 'draft' | 'active' | 'archived';

export interface DocumentRecord {
	id: string;
	code: string;
	type: DocumentType;
	title: string;
	body_md: string;
	status: DocumentStatus;
	owner_id: string | null;
	created_at: string;
	updated_at: string;
}

export type AgreementCategory = 'wip' | 'dod' | 'review_sla' | 'publicacion' | 'otro';

export interface Agreement {
	id: string;
	text: string;
	category: AgreementCategory;
	pinned: boolean;
	created_by: string | null;
	created_at: string;
	archived_at: string | null;
}

export interface Feedback {
	id: string;
	from_id: string;
	to_id: string;
	situation: string;
	behavior: string;
	impact: string;
	date: string;
	private: boolean;
	created_at: string;
}

export type RequirementPriority = 'alta' | 'media' | 'baja';
export type RequirementStatus = 'backlog' | 'analizando' | 'aprobado' | 'en_progreso' | 'hecho' | 'rechazado';

export interface Requirement {
	id: string;
	code: string;
	title: string;
	role: string;
	need: string;
	benefit: string;
	acceptance_criteria: string;
	priority: RequirementPriority;
	size: TaskSize;
	status: RequirementStatus;
	owner_id: string | null;
	task_id: string | null;
	created_at: string;
	updated_at: string;
}

export type RiskPriority = 'alta' | 'media' | 'baja';
export type RiskStatus = 'abierto' | 'mitigando' | 'cerrado';

export interface Risk {
	id: string;
	code: string;
	title: string;
	description: string;
	probability: number;
	impact: number;
	magnitude: number;
	priority: RiskPriority;
	mitigation: string;
	contingency: string;
	owner_id: string | null;
	status: RiskStatus;
	task_id: string | null;
	created_at: string;
	updated_at: string;
}

export type DecisionStatus = 'propuesta' | 'aceptada' | 'rechazada' | 'reemplazada';

export interface Decision {
	id: string;
	code: string;
	title: string;
	context: string;
	alternatives: string;
	decision: string;
	justification: string;
	consequences: string;
	risks: string;
	contingency: string;
	status: DecisionStatus;
	decided_at: string | null;
	owner_id: string | null;
	task_id: string | null;
	created_at: string;
	updated_at: string;
}

export interface WeeklyThroughput {
	weekStart: string;
	count: number;
}

export interface BlockedTaskMetric {
	code: string;
	title: string;
	ownerName: string | null;
	days: number;
}

export interface Metrics {
	throughput: WeeklyThroughput[];
	throughputTotal: number;
	cycleAverageHours: number;
	cycleMedianHours: number;
	blocked: BlockedTaskMetric[];
	blockedCount: number;
	reviewSlaPercent: number;
	reviewAverageHours: number;
	pendingReviews: number;
	inProgress: number;
	wipByOwner: { ownerName: string; count: number }[];
	generatedAt: string;
}
