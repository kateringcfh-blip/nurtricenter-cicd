// Formatea los .py recibidos con ruff (via uvx). Si uv no esta instalado, avisa y no bloquea.
const { spawnSync } = require('child_process');

const archivos = process.argv.slice(2);
if (archivos.length === 0) process.exit(0);

const uv = spawnSync('uv', ['--version'], { shell: true, stdio: 'ignore' });
if (uv.status !== 0) {
	console.warn('[format-python] uv no esta instalado: se omite el formateo de Python.');
	process.exit(0);
}

const r = spawnSync('uvx', ['ruff', 'format', ...archivos], { shell: true, stdio: 'inherit' });
process.exit(r.status ?? 1);
