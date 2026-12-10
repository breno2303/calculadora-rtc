// Executa config/casos-teste.json contra o aplicativo em execução. Uso: node testes/verificar.mjs [http://localhost:9000]
// Sai com código 1 se algum caso falhar (usado como "portão" na automação).
import { readFileSync } from 'node:fs';
const base = process.argv[2] || 'http://localhost:9000';
const ler = n => JSON.parse(readFileSync(new URL('../config/' + n, import.meta.url), 'utf8').replace(/^\uFEFF/, ''));
const J = ler('casos-teste.json'), S = ler('simples.json');
const pth = (o, p) => p.replace(/\[(\d+)\]/g, '.$1').split('.').reduce((a, k) => (a == null ? a : a[k]), o);
const igual = (v, e) => String(v) === String(e) || (v != null && v !== '' && isFinite(v) && isFinite(e) && Math.abs(+v - +e) < 0.005);
const efetiva = (a, rbt) => { const i = S.limites.findIndex(x => rbt <= x); if (i < 0) return null; const [n, d] = S.tabelas[a][i]; return (rbt * n / 100 - d) / rbt * 100; };
const rep = (a, d) => S.reparticao.find(x => x.anexo === a && d >= x.de && d <= x.ate);
let ok = 0, n = 0;
const reg = (nome, falhas) => { n++; if (!falhas.length) ok++; console.log(`${falhas.length ? 'FALHOU' : 'passou'}  ${nome}`); falhas.forEach(f => console.log('        ' + f)); };
for (const c of J.casos) {
  const f = [];
  try {
    const r = await fetch(base + c.url, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(c.corpo) });
    const t = await r.text(); let b; try { b = JSON.parse(t); } catch { b = t; }
    if (c.status && r.status !== c.status) f.push(`HTTP ${r.status} (esperado ${c.status})`);
    for (const e of c.esperado || []) { const v = pth(b, e.caminho); if (!igual(v, e.igual)) f.push(`${e.caminho}: obtido ${v}, esperado ${e.igual}`); }
  } catch (e) { f.push('sem resposta: ' + e.message); }
  reg(c.nome, f);
}
for (const c of J.locais) {
  const f = [], e = efetiva(c.anexo, c.rbt12);
  if (c.efetiva !== undefined) { if (e == null || Math.abs(e - c.efetiva) > 0.01) f.push(`obtido ${e}, esperado ${c.efetiva}`); }
  else { const r = rep(c.anexo, c.data), pc = +(e * r.cbs / 100).toFixed(4), pi = +(e * r.ibs / 100).toFixed(4); if (Math.abs(pc - c.pCBS) > 5e-5 || Math.abs(pi - c.pIBS) > 5e-5) f.push(`obtido CBS ${pc} / IBS ${pi}, esperado ${c.pCBS} / ${c.pIBS}`); }
  reg(c.nome, f);
}
console.log(`\n${ok} de ${n} casos passaram.`);
process.exitCode = ok === n ? 0 : 1;
