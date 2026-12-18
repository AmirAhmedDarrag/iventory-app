// Renders promo.html frame by frame with the installed Chrome and ffmpeg. No packages to install.
// node brand/promo/render.mjs out.mp4 [fps=60] | node brand/promo/render.mjs --stills dir 1.5,3,...
import {spawn} from 'node:child_process';
import {mkdtempSync, writeFileSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join, resolve} from 'node:path';
const page = new URL('promo.html#render', import.meta.url).href;
const open = [];
// One browser per worker: pages in the background of a shared one do not draw.
async function browser() {
  const profile = mkdtempSync(join(tmpdir(), 'khazanti-promo-'));
  const chrome = spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', ['--headless', '--hide-scrollbars', '--allow-file-access-from-files', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', 'about:blank']);
  open.push({chrome, profile});
  return new Promise((ok, no) => { let s = ''; chrome.stderr.on('data', d => { s += d; const m = s.match(/ws:\/\/([^/]+)\//); if (m) ok('http://' + m[1]); }); chrome.on('exit', no); });
}
async function tab() {
  const base = await browser();
  const {webSocketDebuggerUrl} = await (await fetch(`${base}/json/new?about:blank`, {method: 'PUT'})).json();
  const ws = new WebSocket(webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
  let id = 0; const wait = new Map();
  ws.onmessage = e => { const m = JSON.parse(e.data); if (wait.has(m.id)) { wait.get(m.id)(m); wait.delete(m.id); } };
  const send = (method, params = {}) => new Promise((ok, no) => { wait.set(++id, m => m.error ? no(new Error(m.error.message)) : ok(m.result)); ws.send(JSON.stringify({id, method, params})); });
  const js = async expression => { const r = await send('Runtime.evaluate', {expression, awaitPromise: true, returnByValue: true}); if (r.exceptionDetails) throw new Error(JSON.stringify(r.exceptionDetails)); return r.result.value; };
  await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', {width: 1920, height: 1080, deviceScaleFactor: 1, mobile: false});
  await send('Page.navigate', {url: page});
  for (let i = 0; !(await js('!!window.ready').catch(() => false)); i++) { if (i > 200) throw new Error('page did not load'); await new Promise(r => setTimeout(r, 50)); }
  await js('ready');
  return {length: await js('DURATION'), shot: async (t, format) => { await js(`seek(${t});new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r(1))))`); return Buffer.from((await send('Page.captureScreenshot', {format, ...(format === 'jpeg' && {quality: 97})})).data, 'base64'); }};
}
try {
  const [out, arg] = process.argv.slice(2);
  if (out === '--stills') {
    const t = await tab();
    for (const s of process.argv[4].split(',')) writeFileSync(join(arg, `t${s.padStart(5, '0')}.png`), await t.shot(+s, 'png'));
  } else {
    const fps = +(arg ?? 60), tabs = await Promise.all(Array.from({length: 6}, () => tab())), total = Math.round(tabs[0].length * fps);
    const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-c:v', 'mjpeg', '-framerate', fps, '-i', '-', '-an', '-vf', 'scale=out_color_matrix=bt709:out_range=tv', '-c:v', 'libx264', '-preset', 'slow', '-crf', '17', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-movflags', '+faststart', resolve(out)], {stdio: ['pipe', 'inherit', 'inherit']});
    for (let f = 0; f < total; f += tabs.length) {
      const set = await Promise.all(tabs.map((t, i) => f + i < total ? t.shot((f + i) / fps, 'jpeg') : null));
      for (const b of set) if (b && !ff.stdin.write(b)) await new Promise(r => ff.stdin.once('drain', r));
      if (f % 600 === 0) console.log(`${f}/${total}`);
    }
    ff.stdin.end(); const code = await new Promise(r => ff.on('exit', r)); if (code) throw new Error('ffmpeg ' + code);
  }
} finally {
  for (const {chrome, profile} of open) { chrome.kill(); if (chrome.exitCode === null) await new Promise(r => chrome.on('exit', r)); rmSync(profile, {recursive: true, force: true, maxRetries: 5}); }
}
process.exit();
