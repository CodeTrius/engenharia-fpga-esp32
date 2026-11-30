const fs=require('fs'),vm=require('vm'),assert=require('assert');
const source=fs.readFileSync(__dirname+'/page.js','utf8');
const begin=source.indexOf('async function commandForMode('),end=source.indexOf('// Receitas',begin);
assert(begin>=0 && end>begin);
const pending=[],sent=[];
const ctx=vm.createContext({command:(c,v)=>{sent.push([c,v]);return new Promise(r=>pending.push(r));}});
vm.runInContext('let last={valid:true,mode:0,submode:0},modeToEdit=2,variantToEdit=1;const names=Array.from({length:12},()=>["Teste"]);'+source.slice(begin,end),ctx);
const flush=async()=>{await Promise.resolve();await Promise.resolve();};
(async()=>{
  const task=vm.runInContext('commandForMode(16,55,"Setpoint irrigacao")',ctx);
  assert.deepStrictEqual(sent,[[1,2]]);
  vm.runInContext('modeToEdit=3;variantToEdit=0',ctx); // operador troca editor enquanto aguarda ACK
  pending.shift()(true);await flush();
  assert.deepStrictEqual(sent[1],[19,0]);
  pending.shift()(true);await flush();
  assert.deepStrictEqual(sent[2],[16,55]);
  pending.shift()(true);await task;
  console.log('BUG REPRODUZIDO: comando da irrigacao muda submodo para tanque se editor mudar durante ACK:',JSON.stringify(sent));
  sent.length=0;vm.runInContext('last={valid:true,mode:0,submode:0};modeToEdit=2;variantToEdit=1',ctx);
  const a=vm.runInContext('commandForMode(16,55,"Irrigacao")',ctx);
  vm.runInContext('modeToEdit=3;variantToEdit=0',ctx);
  const b=vm.runInContext('commandForMode(16,75,"Motor")',ctx);
  assert.deepStrictEqual(sent,[[1,2],[1,3]]);
  while(pending.length){pending.shift()(true);await flush();}
  await Promise.all([a,b]);
  console.log('BUG REPRODUZIDO: operacoes simultaneas intercalam selecao/parametros:',JSON.stringify(sent));
  vm.runInContext('modeToEdit=0;variantToEdit=0;last={valid:true,mode:0,value:0}',ctx);
  const step=vm.runInContext('(()=>{let mask=0;return ()=>{if(last&&last.valid&&last.mode===0)mask=Number(last.value)||0;mask^=1;return mask;};})()',ctx);
  assert(step()===1 && step()===1);
  console.log('BUG REPRODUZIDO: dois cliques LED antes de atualizar status enviam ligar/ligar, em vez de ligar/apagar');
})().catch(e=>{console.error(e);process.exitCode=1;});
