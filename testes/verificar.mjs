// Executa config/casos-teste.json contra o aplicativo em execução. Uso: node testes/verificar.mjs [http://localhost:9000]
// Sai com código 1 se algum caso falhar (usado como "portão" na automação).
import { readFileSync } from 'node:fs';
const base = process.argv[2] || 'http://localhost:9000';
const ler = n => JSON.parse(readFileSync(new URL('../config/' + n, import.meta.url), 'utf8').replace(/^\uFEFF/, ''));
const lerOpc = n => { try { return ler(n); } catch { return null; } };
const J = ler('casos-teste.json'), S = ler('simples.json'), M = lerOpc('mei.json');
const dasMeiF=(c,ano,ativ,sm,pct)=>{const p=c.parcelasFixas.find(x=>ano>=x.de&&ano<=x.ate);if(!p)return null;const inss=sm*pct/100,icms=ativ==='servicos'?0:p.icms,iss=ativ==='comercio'?0:p.iss;return{p,inss,icms,iss,cbs:p.cbs,ibs:p.ibs,total:inss+icms+iss+p.cbs+p.ibs}};
const limiteMeiF=(c,ano,mes)=>{const l=[...c.limites].sort((a,b)=>a.ano-b.ano).filter(x=>ano>=x.ano).pop();if(!l)return null;const meses=mes?13-mes:12;return{l,anual:l.valor,meses,limite:l.valor/12*meses}};
const classeMeiF=(c,rec,lim)=>{const e=rec-lim;return e<=0?'dentro':e<=lim*c.toleranciaExcesso/100?'ate20':'acima20'};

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
  const f = [];
  try {
    if (c.mei) {
      if (!M) f.push('config/mei.json ausente: atualize os arquivos do projeto');
      else if (c.mei === 'das') { const d = dasMeiF(M, c.ano, c.atividade, c.sm, c.pct); if (!d || Math.abs(d.total - c.total) > 0.005) f.push(`obtido ${d ? d.total.toFixed(3) : '—'}, esperado ${c.total}`); }
      else if (c.mei === 'limite') { const l = limiteMeiF(M, c.ano, c.inicio); if (!l || Math.abs(l.limite - c.limite) > 0.005) f.push(`obtido ${l ? l.limite : '—'}, esperado ${c.limite}`); }
      else if (c.mei === 'classe') { const l = limiteMeiF(M, c.ano, c.inicio), k = classeMeiF(M, c.receita, l.limite); if (k !== c.classe) f.push(`obtido ${k}, esperado ${c.classe}`); }
      else f.push('tipo de caso desconhecido: ' + c.mei);
    } else if (c.efetiva !== undefined) {
      const e = efetiva(c.anexo, c.rbt12); if (e == null || Math.abs(e - c.efetiva) > 0.01) f.push(`obtido ${e}, esperado ${c.efetiva}`);
    } else if (c.pCBS !== undefined) {
      const e = efetiva(c.anexo, c.rbt12), r = rep(c.anexo, c.data);
      if (e == null || !r) f.push('sem tabela ou repartição para este caso');
      else { const pc = +(e * r.cbs / 100).toFixed(4), pi = +(e * r.ibs / 100).toFixed(4); if (Math.abs(pc - c.pCBS) > 5e-5 || Math.abs(pi - c.pIBS) > 5e-5) f.push(`obtido CBS ${pc} / IBS ${pi}, esperado ${c.pCBS} / ${c.pIBS}`); }
    } else f.push('tipo de caso desconhecido: atualize os arquivos do projeto (verificar.mjs e casos-teste.json devem ser da mesma versão)');
  } catch (e) { f.push('erro ao avaliar o caso: ' + e.message); }
  reg(c.nome, f);
}
console.log(`\n${ok} de ${n} casos passaram.`);
process.exitCode = ok === n ? 0 : 1;
