import { defineConfig, loadEnv } from 'vite';
import { pathToFileURL } from 'node:url';
import { resolve } from 'node:path';

// On Vercel, files in api/ run as server functions. This plugin runs the same
// files during `npm run dev` / `npm run preview`, so everything works locally too.
function localApi() {
  const handle = async (req, res, next) => {
    const m = req.url.match(/^\/api\/(places|photo)(\?|$)/);
    if (!m) return next();
    try {
      const file = pathToFileURL(resolve(process.cwd(), 'api', m[1] + '.js')).href;
      const mod = await import(/* @vite-ignore */ file);
      const fn = mod[req.method];
      if (!fn) { res.statusCode = 405; return res.end(); }
      const chunks = [];
      for await (const c of req) chunks.push(c);
      const request = new Request('http://localhost' + req.url, {
        method: req.method, headers: req.headers, body: ['GET', 'HEAD'].includes(req.method) ? undefined : Buffer.concat(chunks),
      });
      const out = await fn(request);
      res.statusCode = out.status;
      out.headers.forEach((v, k) => res.setHeader(k, v));
      res.end(Buffer.from(await out.arrayBuffer()));
    } catch (e) { console.error(e); res.statusCode = 500; res.end('error'); }
  };
  return { name: 'goosepick-local-api', configureServer: s => { s.middlewares.use(handle); }, configurePreviewServer: s => { s.middlewares.use(handle); } };
}

export default defineConfig(({ mode }) => {
  Object.assign(process.env, loadEnv(mode, process.cwd(), ''));
  return { plugins: [localApi()] };
});
