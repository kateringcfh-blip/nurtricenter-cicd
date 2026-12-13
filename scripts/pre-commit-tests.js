// Pre-commit: ejecuta los TESTS UNITARIOS de los microservicios que tienen cambios en stage.
// Si algun test falla, el commit se cancela (exit 1).
// Uso manual de todos los servicios: npm run test:unit
const { execSync, spawnSync } = require('child_process');
const path = require('path');
const servicios = require('./servicios.json');

const todos = process.argv.includes('--todos');
const staged = todos
	? []
	: execSync('git diff --cached --name-only --diff-filter=ACMR', { encoding: 'utf8' })
			.split('\n')
			.map((l) => l.trim())
			.filter(Boolean);

const tocado = (ruta) => todos || staged.some((f) => f.startsWith(ruta + '/'));

const correr = (cmd, args, cwd) => {
	console.log(`\n> (${cwd}) ${cmd} ${args.join(' ')}`);
	return spawnSync(cmd, args, { cwd, shell: true, stdio: 'inherit' }).status === 0;
};

let sdks = '';
try {
	sdks = execSync('dotnet --list-sdks', { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });
} catch {
	sdks = '';
}
const tieneUv = spawnSync('uv', ['--version'], { shell: true, stdio: 'ignore' }).status === 0;

let fallos = 0;
let ejecutados = 0;

for (const s of servicios.dotnet) {
	if (!tocado(s.ruta) || s.unitTests.length === 0) continue;
	if (!new RegExp(`^${s.sdk}\\.`, 'm').test(sdks)) {
		console.warn(`[pre-commit] ${s.nombre}: falta el SDK de .NET ${s.sdk}; se omiten sus tests (el CI los ejecuta).`);
		continue;
	}
	for (const proyecto of s.unitTests) {
		ejecutados++;
		if (!correr('dotnet', ['test', `"${proyecto}"`, '--nologo', '-v', 'q'], s.ruta)) fallos++;
	}
}

for (const s of servicios.python) {
	if (!tocado(s.ruta)) continue;
	if (!tieneUv) {
		console.warn(`[pre-commit] ${s.nombre}: uv no esta instalado; se omiten sus tests (el CI los ejecuta).`);
		continue;
	}
	ejecutados++;
	if (!correr('uv', ['run', 'pytest', 'tests/unit', '-q'], s.ruta)) fallos++;
}

if (ejecutados === 0) {
	console.log('[pre-commit] No hay cambios en microservicios con tests unitarios.');
} else if (fallos > 0) {
	console.error(`\n[pre-commit] ${fallos} suite(s) de tests unitarios fallaron: commit cancelado.`);
	process.exit(1);
} else {
	console.log(`\n[pre-commit] Tests unitarios OK (${ejecutados} suite(s)).`);
}
