// Browser smoke test for the web export: the current build boots in Chromium, both players join
// with the keyboard, and START begins play. Uses node:test and the preinstalled Playwright library.
// Run after tools/export-builds.sh:  node --test tests/e2e/
'use strict';
const { test, before, after } = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '../../exports/web');
const HOST = '127.0.0.1';
const PORT = 8765;
const TYPES = {
  '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream', '.png': 'image/png', '.txt': 'text/plain',
};

let server;
let browser;

before(async () => {
  assert.ok(fs.existsSync(path.join(ROOT, 'index.html')), 'run tools/export-builds.sh first');
  server = http.createServer((req, res) => {
    let urlPath;
    try {
      urlPath = decodeURIComponent(new URL(req.url, `http://${HOST}`).pathname);
    } catch {
      res.writeHead(400).end();
      return;
    }
    const file = path.resolve(ROOT, '.' + (urlPath === '/' ? '/index.html' : urlPath));
    if (!file.startsWith(ROOT + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
      res.writeHead(404).end();
      return;
    }
    res.writeHead(200, { 'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream' });
    fs.createReadStream(file).on('error', () => res.destroy()).pipe(res);
  });
  // Fail loudly if the port is taken instead of drifting to another one.
  await new Promise((resolve, reject) => {
    server.once('error', (err) => reject(new Error(`port ${PORT} unavailable (${err.code}); find its owner with: ss -ltnp 'sport = :${PORT}'`)));
    server.listen(PORT, HOST, resolve);
  });
  browser = await chromium.launch({
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
  });
});

after(async () => {
  if (browser) await browser.close();
  if (server) await new Promise((resolve) => server.close(resolve));
});

test('web build boots, players join, and play starts', { timeout: 240000 }, async () => {
  const expectedBuild = fs.readFileSync(path.join(ROOT, 'build_id.txt'), 'utf8').trim();
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  const lines = [];
  const fatal = [];
  page.on('console', (msg) => {
    const text = msg.text();
    lines.push(text);
    // Godot's own error lines are always fatal; WebGL messages only when they're errors
    // (Godot logs the WebGL 2.0 device it uses at startup).
    const engineError = /^(SCRIPT ERROR|USER ERROR|ERROR):/.test(text);
    const graphicsError = msg.type() === 'error' && /WebGL|not supported/i.test(text);
    if (engineError || graphicsError) fatal.push(text);
  });
  page.on('pageerror', (err) => fatal.push(String(err)));

  const waitForLine = async (pattern, ms) => {
    const start = Date.now();
    while (Date.now() - start < ms) {
      if (fatal.length) throw new Error('browser error: ' + fatal.join(' | '));
      const hit = lines.find((l) => pattern.test(l));
      if (hit) return hit;
      await page.waitForTimeout(250);
    }
    throw new Error(`timed out waiting for ${pattern}; last lines: ${lines.slice(-8).join(' | ')}`);
  };

  await page.goto(`http://${HOST}:${PORT}/`);
  const ready = await waitForLine(/^MARGINS_READY build=/, 150000);
  assert.strictEqual(ready, `MARGINS_READY build=${expectedBuild}`, 'the page runs the build that was just exported');
  await waitForLine(/^MARGINS_STATE title$/, 10000);

  await page.mouse.click(640, 360); // focus the canvas
  const tap = async (key) => {
    await page.keyboard.down(key);
    await page.waitForTimeout(150);
    await page.keyboard.up(key);
    await page.waitForTimeout(150);
  };
  await tap('Enter');
  await waitForLine(/^MARGINS_STATE select$/, 10000);
  await tap('Enter'); // Chapter 1 is selected by default
  await waitForLine(/^MARGINS_STATE join$/, 10000);
  await tap('Space');      // Wren joins
  await tap('ShiftRight'); // Ollie joins
  await tap('Enter');
  await waitForLine(/^MARGINS_STATE playing$/, 10000);
  await page.screenshot({ path: path.resolve(__dirname, '../../exports/web-smoke.png') });
  await page.close();
});
