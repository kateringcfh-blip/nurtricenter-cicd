// lint-staged: formatea SOLO los archivos que estan en stage antes de cada commit.
//  - C#  (.NET 8 y .NET 10): dotnet format whitespace, segun el .editorconfig de cada microservicio.
//  - Python (servicios de uv): ruff format.
// Los archivos corregidos se vuelven a agregar al commit automaticamente.
const path = require('path');

const rel = (files) => files.map((f) => `"${path.relative(process.cwd(), f).replace(/\\/g, '/')}"`).join(' ');

module.exports = {
	'**/*.cs': (files) => `dotnet format whitespace . --folder --include ${rel(files)}`,
	'**/*.py': (files) => `node scripts/format-python.js ${rel(files)}`,
};
