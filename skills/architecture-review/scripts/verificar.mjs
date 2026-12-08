// Verifica um docsite: claro, escuro, alternância de tema, 375 px, sem JavaScript e impressão.
// Uso: node verificar.mjs <docsite.html> <pasta-das-capturas>
// Precisa do Playwright: usa o do projeto atual (node_modules) ou um instalado globalmente.
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
import { resolve, join } from 'node:path';
import { pathToFileURL } from 'node:url';

const [html, out] = process.argv.slice(2);
if (!html || !out) {
  console.error('Uso: node verificar.mjs <docsite.html> <pasta-das-capturas>');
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
  console.error('Playwright não encontrado. Rode no diretório de um projeto que o tenha ou instale com: npm i -g playwright');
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
  page.on('pageerror', (e) => problems.push('erro: ' + e));
  page.on('request', (r) => { if (!r.url().startsWith('file:') && !r.url().startsWith('data:')) problems.push('externo: ' + r.url()); });
  await page.goto(url);
  if (act) await act(page);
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
  if (scrollW > clientW) problems.push(`rolagem horizontal: ${scrollW} > ${clientW}`);
  if (overflow.length) problems.push('fora da tela: ' + overflow.join(', '));
  await page.screenshot({ path: join(out, `${name}.png`), fullPage: true });
  await ctx.close();
  report[name] = problems.length ? problems : 'ok';
  if (problems.length) fail = true;
}

await check('claro', { viewport: { width: 1200, height: 900 }, colorScheme: 'light' });
await check('escuro', { viewport: { width: 1200, height: 900 }, colorScheme: 'dark' });
await check('tema-alternado', { viewport: { width: 1200, height: 900 }, colorScheme: 'light' }, (p) => p.click('#theme'));
await check('largura-375', { viewport: { width: 375, height: 800 }, colorScheme: 'light' });
await check('sem-js', { viewport: { width: 1200, height: 900 }, javaScriptEnabled: false });

// Impressão: toolbar, nav e controles somem; details abrem no beforeprint.
const ctx = await browser.newContext();
const page = await ctx.newPage();
await page.goto(url);
await page.emulateMedia({ media: 'print' });
await page.evaluate(() => window.dispatchEvent(new Event('beforeprint')));
const print = await page.evaluate(() => ({
  visiveis: ['nav', '.tools', '.cmd-tabs', '.copy', '.controls']
    .filter((s) => [...document.querySelectorAll(s)].some((el) => getComputedStyle(el).display !== 'none')),
  detailsFechados: [...document.querySelectorAll('details')].filter((d) => !d.open).length,
}));
await page.screenshot({ path: join(out, 'impressao.png'), fullPage: true });
const printProblems = [];
if (print.visiveis.length) printProblems.push('visível na impressão: ' + print.visiveis.join(', '));
if (print.detailsFechados) printProblems.push(`${print.detailsFechados} details fechados`);
report.impressao = printProblems.length ? printProblems : 'ok';
if (printProblems.length) fail = true;

// Todo link da nav chega a um id.
const statics = await page.evaluate(() => {
  const missing = [...document.querySelectorAll('nav a[href^="#"]')]
    .map((a) => a.getAttribute('href').slice(1)).filter((id) => !document.getElementById(id));
  return { missing };
});
report.nav = statics.missing.length ? ['âncora sem id: ' + statics.missing.join(', ')] : 'ok';
if (statics.missing.length) fail = true;
await browser.close();

console.log(JSON.stringify(report, null, 1));
console.log(`Capturas em ${resolve(out)}: olhe claro, escuro e largura-375 para legibilidade.`);
process.exit(fail ? 1 : 0);
