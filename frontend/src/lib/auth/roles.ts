import type { Role } from '#lib/types';

export const ROLE_LABELS: Record<Role, string> = {
	lead: 'Lead',
	desarrollador: 'Desarrollador',
	practicante: 'Practicante',
	patron: 'Patrón'
};

/** Roles que participan en el ciclo de trabajo y pueden crear o mover trabajo. */
export function canWrite(role: Role | null | undefined): boolean {
	return role === 'lead' || role === 'desarrollador' || role === 'practicante';
}

export function isLead(role: Role | null | undefined): boolean {
	return role === 'lead';
}

export function isPatron(role: Role | null | undefined): boolean {
	return role === 'patron';
}
