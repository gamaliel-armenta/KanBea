import { readdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const migrationsDir = join(root, 'supabase', 'migrations');
const outputPath = join(root, 'supabase', 'setup.sql');

const files = (await readdir(migrationsDir))
	.filter((name) => name.endsWith('.sql'))
	.sort((a, b) => a.localeCompare(b));

if (files.length === 0) {
	throw new Error(`No se encontraron migraciones en ${migrationsDir}`);
}

const parts = [
	'-- FlowDesk · instalación completa de base de datos (Supabase)',
	'-- Generado automáticamente desde supabase/migrations/*.sql por scripts/build-supabase-setup.mjs.',
	'-- Ejecutar en el SQL Editor de un proyecto NUEVO o con respaldo reciente.',
	'-- Para usuarios demo, ejecutar después supabase/seed.sql (solo en desarrollo).',
	'-- No editar a mano: modificar la migración correspondiente y regenerar.',
	''
];

for (const file of files) {
	const sql = (await readFile(join(migrationsDir, file), 'utf8')).trimEnd();
	parts.push(
		'-- ============================================================',
		`-- ${file}`,
		'-- ============================================================',
		'',
		sql,
		''
	);
}

await writeFile(outputPath, parts.join('\n'), 'utf8');
console.log(`Generado ${outputPath} con ${files.length} migraciones.`);
