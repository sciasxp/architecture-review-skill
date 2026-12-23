// Checks a docsite: light, dark, theme toggle, 375 px, no JavaScript, and print.
// Usage: node verify.mjs <docsite.html> <captures-folder>
// Needs Playwright resolvable from the current folder (its node_modules or a parent's) or from this
// script's folder. A global install (npm i -g) is not found by Node: install it in a scratch folder.
// Exit codes: 0 all checks pass, 1 a check failed, 2 usage error or Playwright missing.
import { createRequire } from 'node:module';
import { existsSync, mkdirSync } from 'node:fs';
import { resolve, join } from 'node:path';
import { pathToFileURL } from 'node:url';

const [html, out] = process.argv.slice(2);
if (!html || !out) {
  console.error('Usage: node verify.mjs <docsite.html> <captures-folder>');
  process.exit(2);
}
if (!existsSync(html)) {
  console.error(`No such file: ${html}`);
  process.exit(2);
}
mkdirSync(out, { recursive: true });

function loadChromium() {
  for (const base of [join(process.cwd(), 'package.json'), import.meta.url]) {
    const req = createRequire(base);
    for (const name of ['@playwright/test', 'playwright']) {
      try { return req(name).chromium; } catch {}
    }
  }
  console.error('Playwright not found. In a scratch folder run: npm i playwright && npx playwright install chromium; then run this script from that folder.');
  process.exit(2);
}

const chromium = loadChromium();
const url = pathToFileURL(resolve(html)).href;
const browser = await chromium.launch();
const report = {};
let fail = false;

async function check(name, opts, act) {
  const ctx = await browser.newContext(opts);
  const page = await ctx.newPage();
  const problems = [];
  page.on('pageerror', (e) => problems.push('error: ' + e));
  page.on('request', (r) => { if (!r.url().startsWith('file:') && !r.url().startsWith('data:')) problems.push('external: ' + r.url()); });
  await page.goto(url);
  if (act) {
    try { await act(page); } catch (e) { problems.push(String(e.message || e).split('\n')[0]); }
  }
  const { scrollW, clientW, overflow } = await page.evaluate(() => {
    const w = document.documentElement.clientWidth;
    return {
      scrollW: document.documentElement.scrollWidth,
      clientW: w,
      overflow: [...document.querySelectorAll('body *')]
        .filter((el) => !el.closest('.scroll') && el.getBoundingClientRect().right > w + 1)
        .slice(0, 5).map((el) => el.tagName.toLowerCase() + (el.className ? '.' + el.className : '')),
    };
  });
  if (scrollW > clientW) problems.push(`horizontal scroll: ${scrollW} > ${clientW}`);
  if (overflow.length) problems.push('off screen: ' + overflow.join(', '));
  await page.screenshot({ path: join(out, `${name}.png`), fullPage: true });
  await ctx.close();
  report[name] = problems.length ? problems : 'ok';
  if (problems.length) fail = true;
}

await check('light', { viewport: { width: 1200, height: 900 }, colorScheme: 'light' });
await check('dark', { viewport: { width: 1200, height: 900 }, colorScheme: 'dark' });
await check('theme-toggled', { viewport: { width: 1200, height: 900 }, colorScheme: 'light' }, async (p) => {
  if (!(await p.$('#theme'))) throw new Error('no #theme toggle');
  await p.click('#theme');
});
await check('width-375', { viewport: { width: 375, height: 800 }, colorScheme: 'light' });
await check('no-js', { viewport: { width: 1200, height: 900 }, javaScriptEnabled: false });

// Print, from the dark theme: the page turns light, toolbar, nav and controls hide, details open on
// beforeprint, and nothing passes the right edge of A4 less the browser's default margins.
const ctx = await browser.newContext({ viewport: { width: 718, height: 1047 }, colorScheme: 'dark' });
const page = await ctx.newPage();
await page.goto(url);
await page.evaluate(() => { document.documentElement.dataset.theme = 'dark'; });
await page.emulateMedia({ media: 'print', colorScheme: 'dark' });
await page.evaluate(() => window.dispatchEvent(new Event('beforeprint')));
const print = await page.evaluate(() => ({
  dark: (([r, g, b, a = 1]) => a > 0 && (r + g + b) / 3 < 200)(getComputedStyle(document.body).backgroundColor.match(/[\d.]+/g).map(Number)),
  scrollW: document.documentElement.scrollWidth,
  clientW: document.documentElement.clientWidth,
  visible: ['nav', '.toolbar', '.tools', '.cmd-tabs', '.copy', '.controls']
    .filter((s) => [...document.querySelectorAll(s)].some((el) => el.getClientRects().length > 0)),
  closedDetails: [...document.querySelectorAll('details')].filter((d) => !d.open).length,
}));
await page.screenshot({ path: join(out, 'print.png'), fullPage: true });
const printProblems = [];
if (print.dark) printProblems.push('prints dark from the dark theme');
if (print.scrollW > print.clientW) printProblems.push(`cut off in print: ${print.scrollW} > ${print.clientW}`);
if (print.visible.length) printProblems.push('visible in print: ' + print.visible.join(', '));
if (print.closedDetails) printProblems.push(`${print.closedDetails} details closed`);
report.print = printProblems.length ? printProblems : 'ok';
if (printProblems.length) fail = true;

// Copy buttons: each .command holds a non-empty prompt, and its button puts exactly that text on the clipboard.
{
  const cctx = await browser.newContext({ permissions: ['clipboard-read', 'clipboard-write'] });
  const cpage = await cctx.newPage();
  await cpage.goto(url);
  const copyProblems = [];
  const n = await cpage.locator('.command').count();
  for (let i = 0; i < n; i++) {
    const cmd = cpage.locator('.command').nth(i);
    const text = ((await cmd.locator('pre').first().textContent().catch(() => '')) || '').trim();
    if (text.length < 40) { copyProblems.push(`command ${i + 1}: prompt is empty or too short`); continue; }
    if (!(await cmd.locator('button.copy').count())) { copyProblems.push(`command ${i + 1}: no copy button`); continue; }
    try {
      await cmd.locator('button.copy').click({ timeout: 3000 });
      const got = await cpage.evaluate(() => navigator.clipboard.readText());
      if (got.trim() !== text) copyProblems.push(`command ${i + 1}: clipboard differs from the prompt`);
    } catch (e) { copyProblems.push(`command ${i + 1}: copy failed: ` + String(e.message || e).split('\n')[0]); }
  }
  await cctx.close();
  report.copy = copyProblems.length ? copyProblems : (n ? 'ok' : 'none');
  if (copyProblems.length) fail = true;
}

// Every nav link reaches an id.
const statics = await page.evaluate(() => {
  const missing = [...document.querySelectorAll('nav a[href^="#"]')]
    .map((a) => a.getAttribute('href').slice(1)).filter((id) => !document.getElementById(id));
  return { missing };
});
report.nav = statics.missing.length ? ['anchor without id: ' + statics.missing.join(', ')] : 'ok';
if (statics.missing.length) fail = true;
await browser.close();

console.log(JSON.stringify(report, null, 1));
console.log(`Captures in ${resolve(out)}: check light, dark and width-375 for legibility.`);
process.exit(fail ? 1 : 0);
