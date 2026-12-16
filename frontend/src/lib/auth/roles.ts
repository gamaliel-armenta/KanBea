import type { Role } from '#lib/types';

export const ROLE_LABELS: Record<Role, string> = {
	lead: 'Lead',
	desarrollador: 'Desarrollador',
	practicante: 'Practicante',
	patron: 'Patrón',
	lector: 'Solo documentación'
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

/** Rol de solo lectura que únicamente puede ver la sección de Documentación. */
export function isDocReader(role: Role | null | undefined): boolean {
	return role === 'lector';
}

/** Página de inicio según el rol. */
export function homePathForRole(role: Role | null | undefined): string {
	return isDocReader(role) ? '/docs' : '/board';
}
