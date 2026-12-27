// node tools/serve.mjs  -> http://localhost:8080  (no packages needed)
import http from 'node:http'; import { readFile } from 'node:fs/promises'; import path from 'node:path'; import { fileURLToPath, pathToFileURL } from 'node:url';
const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'web');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.mp3': 'audio/mpeg', '.wasm': 'application/wasm' };
export const serve = (port = 8080) => new Promise((ok) => { const s = http.createServer(async (q, r) => { const p = path.normalize(decodeURIComponent(new URL(q.url, 'http://x').pathname)), f = path.join(root, p === '/' ? 'index.html' : p); if (!f.startsWith(root)) { r.writeHead(403).end(); return; } try { const b = await readFile(f); r.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }).end(b); } catch { r.writeHead(404).end(); } }).listen(port, () => ok(s)); });
if (import.meta.url === pathToFileURL(process.argv[1]).href) { await serve(+process.argv[2] || 8080); console.log('http://localhost:' + (process.argv[2] || 8080)); }
