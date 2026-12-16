/**
 * Genera supabase/elena_docs.sql a partir de los documentos Markdown de ELENA
 * en docs/elena/*.md.
 *
 * Cada archivo lleva un encabezado con:
 *   ---
 *   title: "ELENA · Título"
 *   type: other | adr | runbook | charter | decision | risk
 *   status: active | draft | archived
 *   ---
 *
 * Uso: node scripts/generate-elena-docs.mjs
 */
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const sourceDir = join(root, 'docs', 'elena');
const outputFile = join(root, 'supabase', 'elena_docs.sql');

const VALID_TYPES = new Set(['adr', 'runbook', 'charter', 'decision', 'risk', 'other']);
const VALID_STATUS = new Set(['draft', 'active', 'archived']);

function parseFrontMatter(raw, file) {
	const text = raw.replace(/^\uFEFF/, '').replace(/\r\n/g, '\n');
	if (!text.startsWith('---\n')) {
		throw new Error(`${file}: falta el encabezado --- al inicio.`);
	}
	const end = text.indexOf('\n---\n', 4);
	if (end === -1) {
		throw new Error(`${file}: falta el cierre --- del encabezado.`);
	}
	const head = text.slice(4, end);
	const body = text.slice(end + 5).trim();
	const meta = {};
	for (const line of head.split('\n')) {
		const match = /^([a-z_]+):\s*(.*)$/.exec(line.trim());
		if (!match) {
			throw new Error(`${file}: línea de encabezado inválida: ${line}`);
		}
		meta[match[1]] = match[2].trim().replace(/^["']|["']$/g, '');
	}
	if (!meta.title) throw new Error(`${file}: falta title.`);
	if (!VALID_TYPES.has(meta.type)) throw new Error(`${file}: type inválido (${meta.type}).`);
	if (!VALID_STATUS.has(meta.status)) throw new Error(`${file}: status inválido (${meta.status}).`);
	if (!body) throw new Error(`${file}: el cuerpo está vacío.`);
	return { title: meta.title, type: meta.type, status: meta.status, body };
}

function sqlString(value) {
	return `'${String(value).replace(/'/g, "''")}'`;
}

// El cuerpo se envuelve en una cadena con signos de dólar. Si el texto
// contuviera el delimitador elegido, se alarga hasta que no aparezca.
function dollarString(body) {
	let tag = '$md$';
	while (body.includes(tag)) {
		tag = `$${tag.slice(1, -1)}x$`;
	}
	return `${tag}${body}${tag}`;
}

const files = readdirSync(sourceDir)
	.filter((name) => name.endsWith('.md'))
	.sort();
if (files.length === 0) throw new Error('No hay documentos en docs/elena.');

const docs = files.map((file) => {
	const doc = parseFrontMatter(readFileSync(join(sourceDir, file), 'utf8'), file);
	return { ...doc, file };
});

const seen = new Set();
for (const doc of docs) {
	if (seen.has(doc.title)) throw new Error(`Título duplicado: ${doc.title}`);
	seen.add(doc.title);
}

const sql = `-- ============================================================
-- KanBea · Documentación de ELENA generada desde los chats
-- Proyectos revisados: elena y elena-pipeline
-- Generado con: node scripts/generate-elena-docs.mjs
--
-- Uso:
--   1. Ejecuta este archivo en el SQL Editor de Supabase.
--   2. Los documentos quedan en /docs con el estado indicado.
--
-- Idempotente por título: volver a ejecutarlo no duplica documentos.
-- Si editas el texto de un documento, borra el existente (o actualiza
-- body_md a mano) antes de re-ejecutar; este script no sobrescribe.
-- ============================================================

begin;

insert into public.documents (type, title, body_md, status)
select v.type, v.title, v.body_md, v.status
from (values
${docs
	.map(
		(doc) =>
			`\t(${sqlString(doc.type)}, ${sqlString(doc.title)}, ${dollarString(
				doc.body
			)}, ${sqlString(doc.status)})`
	)
	.join(',\n')}
) as v(type, title, body_md, status)
where not exists (
\tselect 1 from public.documents d where d.title = v.title
);

commit;

-- Verificación rápida:
-- select count(*) as documentos_elena from public.documents where title like 'ELENA%';
-- select code, type, title, status, updated_at
-- from public.documents where title like 'ELENA%' order by code;
`;

writeFileSync(outputFile, sql, 'utf8');

console.log(`Generado ${outputFile} con ${docs.length} documentos:`);
for (const doc of docs) {
	console.log(`- [${doc.type}] ${doc.title} (${doc.file})`);
}
