import { createReadStream, readFileSync, writeFileSync, mkdirSync, readdirSync, statSync } from 'node:fs';
import { createZstdDecompress } from 'node:zlib';
import { createInterface } from 'node:readline';
import { join, basename } from 'node:path';

const OUT = 'C:/Users/armen/Desktop/SISTEMA BEA/KanBea/.tmp-elena-chats/out';
mkdirSync(OUT, { recursive: true });

function textFromContent(content) {
	if (typeof content === 'string') return content;
	if (!Array.isArray(content)) return '';
	const parts = [];
	for (const item of content) {
		if (!item) continue;
		if (item.type === 'text' && typeof item.text === 'string') parts.push(item.text);
	}
	return parts.join('\n');
}

function cleanUserText(t) {
	// Quita recordatorios de sistema inyectados al final o al inicio.
	t = t.replace(/<system-reminder>[\s\S]*?<\/system-reminder>/g, '').trim();
	t = t.replace(/<system-reminder>[\s\S]*$/g, '').trim();
	return t;
}

async function dshFile(file, label) {
	const lines = [];
	const rl = createInterface({ input: createReadStream(file).pipe(createZstdDecompress()), crlfDelay: Infinity });
	for await (const line of rl) {
		if (!line.trim()) continue;
		let o;
		try { o = JSON.parse(line); } catch { continue; }
		lines.push(o);
	}
	const out = [];
	let title = '';
	const userKinds = {};
	const delim = new Set();
	const start = Date.now();
	for (const o of lines) {
		const t = o.type;
		if (t === 'session/title' && o.data?.title) title = o.data.title;
		if (t === 'user/message') {
			const kind = o.data?.source?.kind ?? '?';
			userKinds[kind] = (userKinds[kind] || 0) + 1;
			if (kind !== 'user') continue;
			const txt = cleanUserText(textFromContent(o.data.content));
			if (!txt || delim.has(o.data.id)) continue;
			delim.add(o.data.id);
			out.push(`\n## USUARIO ${new Date(o.time).toISOString()}\n${txt}`);
		}
		if (t === 'agent/inbox/spliced') {
			for (const it of o.data?.inserted ?? []) {
				if (it?.role === 'user' && it?.source?.kind === 'user') {
					const txt = cleanUserText(textFromContent(it.content));
					if (txt && !delim.has(it.id)) { delim.add(it.id); out.push(`\n## USUARIO ${new Date(o.time).toISOString()}\n${txt}`); }
				}
			}
		}
		if (t === 'assistant/message') {
			const msg = o.data?.message;
			const content = msg?.content ?? [];
			const hasTool = content.some((c) => c.type === 'tool-call');
			const txt = textFromContent(content).trim();
			if (txt && (txt.length > 120 || !hasTool)) out.push(`\n## ASISTENTE ${new Date(o.time).toISOString()}${hasTool ? ' (con herramientas)' : ''}\n${txt}`);
		}
		if (t === 'compaction/summary') {
			const txt = textFromContent(o.data?.summary).trim();
			if (txt) out.push(`\n## RESUMEN DE COMPACTACION ${new Date(o.time).toISOString()}\n${txt}`);
		}
	}
	const head = `# SESION DSH: ${title}\nArchivo: ${basename(file)}\nRegistros: ${lines.length} | Tipos de usuario: ${JSON.stringify(userKinds)}\n`;
	const body = head + out.join('\n');
	writeFileSync(join(OUT, label + '.md'), body, 'utf8');
	console.log(label, 'registros', lines.length, 'chars', body.length, 'tiposUsuario', JSON.stringify(userKinds));
}

function claudeFile(file, label) {
	let text = readFileSync(file, 'utf8');
	if (text.charCodeAt(0) === 0xfeff) text = text.slice(1);
	const lines = text.split('\n').filter(Boolean);
	const out = [];
	let title = '';
	const seen = new Set();
	for (const line of lines) {
		let o; try { o = JSON.parse(line); } catch { continue; }
		if (o.type === 'custom-title' && o.customTitle) title = o.customTitle;
		if (o.type === 'queue-operation' && o.operation === 'enqueue' && typeof o.content === 'string') {
			out.push(`\n## USUARIO (en cola) ${o.timestamp ?? ''}\n${o.content}`);
		}
		if (o.type === 'user' && o.message?.role === 'user') {
			const c = o.message.content;
			let txt = '';
			if (typeof c === 'string') txt = c;
			else if (Array.isArray(c)) {
				// tool_result no es texto del usuario
				if (c.some((x) => x?.type === 'tool_result')) continue;
				txt = textFromContent(c);
			}
			txt = cleanUserText(txt);
			if (!txt) continue;
			// descartar notas de sistema que no son del humano
			if (/^Conversation compacted/.test(txt)) {
				// el resumen real viene en el siguiente mensaje user (continued)
				continue;
			}
			const key = 'u:' + txt.slice(0, 200);
			if (seen.has(key)) continue; seen.add(key);
			out.push(`\n## USUARIO ${o.timestamp ?? ''}\n${txt}`);
		}
		if (o.type === 'assistant' && o.message?.role === 'assistant') {
			const c = o.message.content;
			const txt = textFromContent(c).trim();
			if (txt) out.push(`\n## ASISTENTE ${o.timestamp ?? ''}\n${txt}`);
		}
	}
	const body = `# SESION CLAUDE: ${title}\nArchivo: ${basename(file)}\n` + out.join('\n');
	writeFileSync(join(OUT, label + '.md'), body, 'utf8');
	console.log(label, 'lineas', lines.length, 'chars', body.length);
}

const dshDirs = [
	['pipeline', 'C:/Users/armen/.dsh/sessions/--C-Users-armen-Desktop-SISTEMA~0020BEA-Proyecto~0020ELENA-elena-pipeline--'],
	['elena', 'C:/Users/armen/.dsh/sessions/--C-Users-armen-Desktop-SISTEMA~0020BEA-Proyecto~0020ELENA-fuel-dashboard-svelte-elena--']
];
for (const [proj, dir] of dshDirs) {
	for (const sub of readdirSync(dir)) {
		const f = join(dir, sub, 'session.v4.jsonl.zstd');
		try {
			if (!statSync(f).isFile()) continue;
			await dshFile(f, `dsh-${proj}-${sub}`);
		} catch (e) { console.error('skip', f, e.message); }
	}
}

const claudeProjects = [
	['pipeline', 'C:/Users/armen/.claude/projects/C--Users-armen-Desktop-SISTEMA-BEA-Proyecto-ELENA-elena-pipeline'],
	['elena', 'C:/Users/armen/.claude/projects/C--Users-armen-Desktop-SISTEMA-BEA-Proyecto-ELENA-fuel-dashboard-svelte-elena']
];
for (const [proj, dir] of claudeProjects) {
	for (const f of readdirSync(dir)) {
		if (!f.endsWith('.jsonl')) continue;
		try { claudeFile(join(dir, f), `claude-${proj}-${f.replace(/\.jsonl$/, '')}`); }
		catch (e) { console.error('skip', f, e.message); }
	}
}
