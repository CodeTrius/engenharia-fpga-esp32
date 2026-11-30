
'use strict';
const $=id=>document.getElementById(id);
if(window.isSecureContext && 'serviceWorker' in navigator){navigator.serviceWorker.register('/service-worker.js').catch(()=>{});}
const DEMO=(new URLSearchParams(location.search).get('demo')==='1'||location.protocol==='file:');
const names=[["Painel de entradas e saídas","Digital","bits","Dez LEDs, dez chaves, dois botões e diagnóstico local/remoto."],["Esteira e contagem","Indústria","peças","Esteira com classificação e contador industrial com meta."],["Tanque e fluidos","Indústria","%","Tanque, irrigação e dosagem simulados."],["Motor e mini-CLP","Controle","%","Partida, sentido e velocidade; lógica de mini-CLP."],["Controle PID térmico","Controle","°C","Modelo térmico e controlador PID simplificado de parâmetros fixos."],["Elevador de 3 andares","Automação","andar","Fila de chamadas e estados de deslocamento virtual."],["Semáforo e ferrovia","Automação","segundos","Semáforo e passagem ferroviária simulada."],["Sequenciador e lógica","Digital","etapa","Sequenciador de quatro etapas e LUT de duas entradas."],["Gerador de sinais","Instrumentação","divisor","Saída digital D3 ou PWM de LED, dependendo da função."],["Analisador lógico","Instrumentação","bordas","Amostragem de entrada digital D2 em 3,3 V."],["Alarmes e redundância","Diagnóstico","alarmes","Alarmes, reconhecimento e redundância simulada."],["Gerenciamento de energia","Energia","W / %","Carga elétrica, fotovoltaico e BMS simulados."]];
const variants=[[{"name":"Painel LED","description":"SW0–SW9 acionam LEDs; use as chaves virtuais do celular.","fields":[],"buttons":[]}],[{"name":"Esteira","description":"Contagem e classificação automática. KEY0 injeta detecção de peça.","fields":[["Passos por peça (100 ms)",16,5,1,100],["Travamento 0/1",17,0,0,1]],"buttons":[]},{"name":"Contador","description":"KEY0 simula sensor; defina meta e controle a contagem.","fields":[["Meta de peças",16,10,1,99]],"buttons":[]}],[{"name":"Tanque","description":"Nível com histerese e vazamento simulado.","fields":[["Nível alto (%)",16,80,30,99],["Vazamento (0/1)",17,0,0,1]],"buttons":[]},{"name":"Irrigação","description":"Umidade, setpoint e chuva simulados.","fields":[["Setpoint de umidade (%)",16,55,20,85],["Chuva (0/1)",17,0,0,1]],"buttons":[]},{"name":"Dosagem","description":"Meta e vazão de produto virtual.","fields":[["Meta de dosagem",16,50,1,100],["Vazão por segundo",17,5,1,20]],"buttons":[]}],[{"name":"Motor","description":"Rampa e inversão com intertravamento virtual.","fields":[["Velocidade alvo (%)",16,50,0,100],["Direção 0/1",17,0,0,1]],"buttons":[]},{"name":"Mini-CLP","description":"SW0 partida, SW1 parada, SW2 sensor; KEY0 zera a contagem.","fields":[],"buttons":[]}],[{"name":"PID térmico","description":"Temperatura simulada; coeficientes PID estão fixos no RTL desta versão.","fields":[["Setpoint (°C)",16,60,25,80],["Perturbação 0/1",17,0,0,1]],"buttons":[]}],[{"name":"Elevador","description":"Atenda chamadas sem interromper o trajeto atual.","fields":[],"buttons":[["Chamar 1º andar",16,1,"primary"],["Chamar 2º andar",16,2,"secondary"],["Chamar 3º andar",16,3,"secondary"]]}],[{"name":"Semáforo","description":"Temporização de sinais e alternância de fases.","fields":[["Tempo verde (s)",16,5,1,99],["Tempo vermelho (s)",17,5,1,99]],"buttons":[]},{"name":"Passagem ferroviária","description":"Detecção de trem e estados da cancela simulada.","fields":[["Simular detecção",16,1,1,1]],"buttons":[]}],[{"name":"Sequenciador","description":"Quatro etapas e máscaras de LED configuráveis.","fields":[["Selecionar etapa (0–3)",16,0,0,3],["Máscara dos LEDs (0–255)",17,1,0,255],["Duração (×100 ms)",20,3,1,100]],"buttons":[]},{"name":"Editor lógico","description":"Tabela verdade LUT2: SW0 e SW1 são entradas.","fields":[["Tabela LUT2 (AND=8, XOR=6, OR=14)",16,8,0,15]],"buttons":[]}],[{"name":"Gerador digital D3","description":"Saída 3,3 V; não conectar a cargas ou tensões externas.","fields":[["Divisor",16,48,0,255],["Duty digital (0–255)",17,128,0,255]],"buttons":[]},{"name":"PWM de LED","description":"Modulação do LEDR0 controlada pela FPGA.","fields":[["Duty (%)",16,50,0,100]],"buttons":[]}],[{"name":"Analisador D2","description":"Entrada digital somente 0–3,3 V. KEY0/KEY1 podem atuar conforme lógica existente.","fields":[["Divisor de amostragem (valor×32 ciclos)",16,1,1,255]],"buttons":[]}],[{"name":"Alarmes","description":"Ativação e limpeza individual de alarmes.","fields":[["Ativar alarme (0–7)",16,0,0,7],["Limpar alarme (0–7)",17,0,0,7]],"buttons":[["Reconhecer",18,1,"primary"]]},{"name":"Redundância","description":"Equipamento principal e reserva, com falhas simuladas.","fields":[["Falha principal 0/1",16,0,0,1],["Falha reserva 0/1",17,0,0,1]],"buttons":[]}],[{"name":"Energia elétrica","description":"Monitoramento de carga e limite de demanda.","fields":[["Carga (×10 W)",16,80,0,200],["Limite (×10 W)",17,150,20,250]],"buttons":[]},{"name":"Fotovoltaico","description":"Irradiância, temperatura e sombra simuladas.","fields":[["Irradiância (%)",16,80,0,100],["Temperatura (°C)",17,30,0,80]],"buttons":[["Aplicar sombra",18,1,"secondary"],["Retirar sombra",18,0,"secondary"]]},{"name":"Bateria / BMS","description":"Carga, descarga e alarmes simulados.","fields":[["Carga inicial (%)",16,65,0,100],["Direção 1 carrega / 0 descarrega",17,1,0,1]],"buttons":[]}]];
let variantToEdit=0;
let last=null,modeToEdit=0,filter='Todos',search='',recent=[],events=[],lastMode=-1,lastSource='',polling=false,toastTimer=0,chartData=[],chartMode=-1;
const views=['dashboard','aplicacoes','io','sistema'];
function go(tab){if(!views.includes(tab))return;document.querySelectorAll('.view').forEach(el=>el.classList.toggle('active',el.id===tab));document.querySelectorAll('[data-tab]').forEach(el=>{const yes=el.dataset.tab===tab;el.classList.toggle('active',yes);el.setAttribute('aria-current',yes?'page':'false');});window.scrollTo({top:0,behavior:'smooth'});}
for(const b of document.querySelectorAll('[data-tab]'))b.addEventListener('click',()=>go(b.dataset.tab));
for(const b of document.querySelectorAll('[data-goto]'))b.addEventListener('click',()=>{if(b.dataset.goto==='aplicacoes'&&last&&last.valid)selectEditor(last.mode,false);go(b.dataset.goto);});
function toast(msg,bad=false){const el=$('toast');el.textContent=msg;el.classList.toggle('error',bad);el.classList.add('show');clearTimeout(toastTimer);toastTimer=setTimeout(()=>el.classList.remove('show'),2900);}
function addEvent(msg){const t=new Date().toLocaleTimeString('pt-BR',{hour:'2-digit',minute:'2-digit',second:'2-digit'});events.unshift({t,msg});events=events.slice(0,8);$('events').replaceChildren(...events.map(e=>{let row=document.createElement('div');row.className='event';let n=document.createElement('b');n.textContent=e.msg;let time=document.createElement('span');time.textContent=e.t;row.append(n,time);return row;}));}
async function command(c,v,label='Comando'){if(!Number.isInteger(c)||!Number.isInteger(v)||v<0||v>255) return toast('Valor fora do intervalo',true);
 try{const r=await fetch(`/api/cmd?c=${c}&v=${v}`,{cache:'no-store'});if(!r.ok)throw Error(`HTTP ${r.status}`);const x=await r.json();if(!x.ok)throw Error('FPGA não confirmou o comando');addEvent(`${label} confirmado pela FPGA`);toast(`${label} confirmado pela FPGA`);setTimeout(poll,120);return true;}catch(e){toast(`Falha no envio: ${e.message}`,true);return false;}}
async function commandForMode(c,v,label){
 const newMode=!(last&&last.valid&&Number(last.mode)===modeToEdit);
 if(newMode){const ok=await command(1,modeToEdit,'Ativar '+names[modeToEdit][0]);if(!ok)return false;}
 if(c!==19 && (newMode || Number(last?.submode??0)!==variantToEdit)){
   const ok=await command(19,variantToEdit,'Selecionar função interna');if(!ok)return false;
 }
 return command(c,v,label);
}
// Receitas utilizam o modo ativo atual. A FPGA confirma aplicacao de cada parametro.
for(let i=0;i<4;i++) {
  const group=document.createElement('div');group.className='row';
  const save=document.createElement('button');save.className='btn secondary';save.textContent='Salvar '+(i+1);
  const load=document.createElement('button');load.className='btn primary';load.textContent='Aplicar '+(i+1);
  save.addEventListener('click',async()=>{try{const r=await fetch('/api/recipe?id='+i+'&save=1',{cache:'no-store'});if(!r.ok)throw Error('HTTP '+r.status);toast('Receita '+(i+1)+' salva');}catch(e){toast('Falha na receita: '+e.message,true);}});
  load.addEventListener('click',async()=>{try{const r=await fetch('/api/recipe?id='+i+'&apply=1',{cache:'no-store'});if(!r.ok)throw Error('HTTP '+r.status);toast('Receita '+(i+1)+' aplicada');setTimeout(poll,200);}catch(e){toast('Falha ao aplicar: '+e.message,true);}});
  group.append(save,load);$('recipeActions').append(group);
}
for(const b of document.querySelectorAll('[data-cmd]'))b.addEventListener('click',()=>command(Number(b.dataset.cmd),Number(b.dataset.value),b.textContent.trim()));
$('functionSwitch').addEventListener('change',async e=>{const v=e.target.checked?1:0;const ok=await commandForMode(3,v,v?'Ligar função':'Desligar função');if(!ok)e.target.checked=!e.target.checked;});
$('forceRefresh').addEventListener('click',poll);
$('segForm').addEventListener('submit',e=>{e.preventDefault();const v=Number($('segInput').value);if(!Number.isInteger(v)||v<0||v>255)return toast('Informe um valor de 0 a 255',true);command(33,v,'Definir contador');});
function makeLeds(target){const box=$(target);box.replaceChildren();for(let i=0;i<10;i++){const el=document.createElement('div');el.className='ledunit';const dot=document.createElement('span');dot.className='leddot';dot.id=target+'_l'+i;el.append(dot,document.createTextNode('L'+i));box.append(el);}}
makeLeds('ledBank');makeLeds('ledBankIO');
function makeSwitches(){const box=$('switchBank');for(let i=9;i>=0;i--){const sw=document.createElement('div');sw.className='switch';sw.id='sw'+i;sw.innerHTML=`<strong>SW${i}</strong><span class="switchrail"></span><small>OFF</small>`;box.append(sw);}}
makeSwitches();
const groups=['Todos','Digital','Indústria','Automação','Controle','Energia','Diagnóstico','Instrumentação'];
for(const g of groups){let b=document.createElement('button');b.className='filter'+(g===filter?' active':'');b.textContent=g;b.addEventListener('click',()=>{filter=g;document.querySelectorAll('.filter').forEach(v=>v.classList.toggle('active',v.textContent===g));renderCatalog();});$('filters').append(b);}
$('searchMode').addEventListener('input',e=>{search=e.target.value.trim().toLocaleLowerCase('pt-BR');renderCatalog();});
function renderCatalog(){const box=$('catalog');box.replaceChildren();let count=0;names.forEach((m,i)=>{if(filter!=='Todos'&&m[1]!==filter)return;if(!(`${i+1} ${m[0]} ${m[1]}`).toLocaleLowerCase('pt-BR').includes(search))return;count++;const b=document.createElement('button');b.className='modeitem'+(modeToEdit===i?' selected':'');b.innerHTML=`<span class="number">${String(i+1).padStart(2,'0')}</span><span><span class="name">${m[0]}</span><span class="sub">${m[1]}</span></span>`;b.addEventListener('click',()=>{selectEditor(i,true);});box.append(b);});$('noResults').classList.toggle('hide',count!==0);}
function addCommandBtn(container,label,c,v,style='secondary'){let b=document.createElement('button');b.className='btn '+style;b.textContent=label;b.addEventListener('click',()=>commandForMode(c,v,label));container.append(b);}
function addField(container,label,c,def,min,max){const form=document.createElement('form');form.className='fieldrow';const wrapper=document.createElement('div');const lbl=document.createElement('label');const input=document.createElement('input');let id='field_'+modeToEdit+'_'+c;lbl.htmlFor=id;lbl.className='label';lbl.textContent=label;input.id=id;input.className='input';input.type='number';input.min=String(min);input.max=String(max);input.value=String(def);input.required=true;wrapper.append(lbl,input);const submit=document.createElement('button');submit.type='submit';submit.className='btn secondary';submit.textContent='Aplicar';form.append(wrapper,submit);form.addEventListener('submit',e=>{e.preventDefault();let val=Number(input.value);if(!Number.isInteger(val)||val<min||val>max)return toast(`Use um valor entre ${min} e ${max}`,true);commandForMode(c,val,label);});container.append(form);}
function selectEditor(i,scroll){if(i<0||i>=12)return;modeToEdit=i;variantToEdit=(last&&last.valid&&last.mode===i)?Number(last.submode||0):0;$('controlNumber').textContent=`MODO ${String(i+1).padStart(2,'0')} / 12`;$('controlName').textContent=names[i][0];$('controlDescription').textContent=names[i][3];$('controlActive').textContent=(last&&last.valid&&last.mode===i)?'Ativo na FPGA':'Disponível';renderCatalog();renderControls();if(scroll)$('modeControls').scrollIntoView({behavior:'smooth',block:'start'});}
$('activateMode').addEventListener('click',async()=>{
 if(await command(1,modeToEdit,'Selecionar '+names[modeToEdit][0]) && variantToEdit!==0)
   await command(19,variantToEdit,'Selecionar função interna');
});
function renderControls(){
 const slot=$('controlSlot');slot.replaceChildren();
 const variant=variants[modeToEdit][Math.min(variantToEdit,variants[modeToEdit].length-1)];
 if(variants[modeToEdit].length>1){
   const label=document.createElement('label');label.className='label';label.textContent='Função interna deste módulo';
   const select=document.createElement('select');select.className='input';
   variants[modeToEdit].forEach((x,i)=>{const o=document.createElement('option');o.value=i;o.textContent=(i+1)+' · '+x.name;select.append(o);});
   select.value=String(variantToEdit);
   select.addEventListener('change',async()=>{variantToEdit=Number(select.value);renderControls();await commandForMode(19,variantToEdit,'Selecionar '+variants[modeToEdit][variantToEdit].name);});
   slot.append(label,select);
 }
 const desc=document.createElement('p');desc.className='helptxt';desc.textContent=variant.description;slot.append(desc);
 if(modeToEdit===0){
   const led=document.createElement('div');led.className='ledcontrols';let mask=(last&&last.mode===0?Number(last.value)||0:0);
   for(let j=0;j<10;j++){
     const b=document.createElement('button');b.className='toggleled';b.type='button';b.textContent='LEDR'+j;
     b.addEventListener('click',async()=>{
       if(last&&last.valid&&last.mode===0)mask=Number(last.value)||0;
       mask^=(1<<j);
       if(!await commandForMode(18,0,'LEDs fixos'))return;
       if(!await commandForMode(16,mask&255,'LEDs 0–7'))return;
       await commandForMode(17,(mask>>8)&3,'LEDs 8–9');
     });led.append(b);
   }
   slot.append(led);
   const eff=document.createElement('div');eff.className='actionrow';
   addCommandBtn(eff,'Fixo',18,0,'secondary');addCommandBtn(eff,'Correndo',18,1,'secondary');addCommandBtn(eff,'Piscar',18,2,'secondary');slot.append(eff);
   addField(slot,'Intervalo da animação (×100 ms)',20,3,1,100);
   return;
 }
 for(const f of (variant.fields||[]))addField(slot,...f);
 const buttons=document.createElement('div');buttons.className='actionrow';
 for(const [label,c,v,style] of (variant.buttons||[]))addCommandBtn(buttons,label,c,v,style);
 if(modeToEdit!==9){addCommandBtn(buttons,'Iniciar',18,1,'primary');addCommandBtn(buttons,'Pausar',18,0,'secondary');}
 addCommandBtn(buttons,'Reiniciar / limpar',18,2,'danger');slot.append(buttons);
 const note=document.createElement('p');note.className='helptxt';note.textContent='As variáveis e alarmes são gerados pela lógica da FPGA. Esta aplicação não aciona equipamentos reais.';slot.append(note);
}
function updateLeds(s){const n=Number(s.leds)||0;for(const target of ['ledBank','ledBankIO'])for(let i=0;i<10;i++)$(target+'_l'+i).classList.toggle('on',!!(n&(1<<i)));$('ledMask').textContent='0x'+n.toString(16).padStart(3,'0').toUpperCase();if(Number(s.mode)===0){const mask=Number(s.value)||0;document.querySelectorAll('#controlSlot .toggleled').forEach((b,i)=>{const on=!!(mask&(1<<i));b.classList.toggle('on',on);b.setAttribute('aria-pressed',on?'true':'false');});}}
function updateSwitches(s){const bits=Number(s.switches)||0;for(let i=0;i<10;i++){const el=$('sw'+i);let on=!!(bits&(1<<i));el.classList.toggle('on',on);el.querySelector('small').textContent=on?'ON':'OFF';}$('switchMode').textContent=Number(s.mode)===0?'LEDs':'Parâmetro';$('switchParam').textContent=String(s.local_parameter??'—');$('switchKey').textContent=String(s.key0_count??'—');}
function updateChart(v,mode){if(mode!==chartMode){chartMode=mode;chartData=[];}const now=Date.now();chartData.push([now,Number(v)]);if(chartData.length>70)chartData.shift();drawChart();}
function drawChart(){let canvas=$('trend');const rect=canvas.getBoundingClientRect();const dpr=Math.min(devicePixelRatio||1,2);let w=Math.max(200,rect.width),h=145;canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr);const c=canvas.getContext('2d');c.setTransform(dpr,0,0,dpr,0,0);c.clearRect(0,0,w,h);const L=12,R=w-12,T=15,B=h-12;c.strokeStyle='#304456';c.lineWidth=1;for(let i=0;i<4;i++){let y=T+i*(B-T)/3;c.beginPath();c.moveTo(L,y);c.lineTo(R,y);c.stroke();}if(!chartData.length){$('chartCount').textContent='Aguardando leituras';return;}const values=chartData.map(x=>x[1]),rawMin=Math.min(...values),rawMax=Math.max(...values),padding=Math.max(1,(rawMax-rawMin)*.2);const mn=rawMin-padding,mx=rawMax+padding;c.strokeStyle='#61dbc2';c.lineWidth=2.3;c.lineJoin='round';c.lineCap='round';c.beginPath();chartData.forEach((x,i)=>{const px=L+(R-L)*(chartData.length===1?.5:i/(chartData.length-1));const py=B-(B-T)*((x[1]-mn)/(mx-mn));if(i===0)c.moveTo(px,py);else c.lineTo(px,py);});c.stroke();let last=chartData.at(-1);let x=chartData.length===1?(L+R)/2:R;let y=B-(B-T)*(last[1]-mn)/(mx-mn);c.fillStyle='#61dbc2';c.beginPath();c.arc(x,y,4,0,2*Math.PI);c.fill();$('chartMin').textContent='Mín: '+rawMin;$('chartMax').textContent='Máx: '+rawMax;$('chartCount').textContent=chartData.length+' amostras';}
window.addEventListener('resize',()=>{if(chartData.length)drawChart();});
function setConnected(yes){$('linkDot').className='dot '+(yes?'ok':'err');$('linkText').textContent=yes?'FPGA online':'Sem retorno';$('linkPill').title=yes?'UART com resposta recente':'Verificar UART / alimentação';$('sysStatus').textContent=yes?'Online':'Offline';}
function renderStatus(s){last=s;$('rawStatus').textContent=JSON.stringify(s,null,2);setConnected(!!s.valid);$('statClients').textContent=String(s.clients??'—');if(!s.valid){$('heroAge').textContent='—';return;}
 let m=Number(s.mode)||0;if(m<0||m>11)return;const source=s.control_source==='celular'?'Celular':'Chaves / botões';$('sourcePill').textContent='Controle: '+source;$('statOwner').textContent=source;$('statMode').textContent=String(m+1).padStart(2,'0');$('statLocal').textContent='Ativas';$('statKey').textContent=String(s.key0_count);$('statHex').textContent=s.display_independente?'Ativo':'Inativo';$('heroNum').textContent=String(m+1).padStart(2,'0')+' / 12';$('heroName').textContent=(names[m][0]+' · '+(variants[m][Math.min(Number(s.submode||0),variants[m].length-1)]?.name||''));$('heroValue').textContent=String(s.value);$('heroUnit').textContent=names[m][2];$('heroOrigin').textContent='Origem: '+source;$('heroOrigin').className='chip '+(s.control_source==='celular'?'remote':'local');$('heroAge').textContent=String(s.age_ms)+' ms';$('controlActive').textContent=(m===modeToEdit)?(s.function_enabled?'Ativo na FPGA':'Função desligada'):'Disponível';$('functionSwitch').checked=!!s.function_enabled;$('functionSwitchLabel').textContent=s.function_enabled?'Função ligada':'Função desligada';$('segValue').textContent=String(s.sevenseg_value);$('segVisible').textContent='Visor independente: '+(s.display_independente?'ATIVO':'INATIVO');updateLeds(s);updateSwitches(s);updateChart(s.value,m);
 if(m!==lastMode){addEvent('FPGA selecionou modo '+String(m+1).padStart(2,'0')+' · '+names[m][0]);lastMode=m;if(!document.getElementById('aplicacoes').classList.contains('active'))selectEditor(m,false);}
 if(source!==lastSource){addEvent('Última ação: '+source);lastSource=source;}
}
let demoMode=0,demoSource='celular',demoCounter=4,demoCycle=0,demoEnabled=true;
function demoStatus(){demoCycle++;let mode=demoMode;return {valid:true,mode,flags:1,value:(mode===0?1:mode===2?Math.round(40+20*Math.sin(demoCycle/5)):mode===4?Math.round(62+10*Math.sin(demoCycle/10)):Math.round(15+7*Math.sin(demoCycle/4))),switches:21,local_mode:21,local_parameter:0,control_source:demoSource,function_enabled:demoEnabled,display_independente:false,local_mode_valid:true,key0_count:3,sevenseg_value:demoCounter,leds:1,age_ms:120,clients:1};}
async function poll(){if(polling)return;polling=true;try{if(DEMO){renderStatus(demoStatus());return;}const controller=new AbortController();const timeout=setTimeout(()=>controller.abort(),2400);let r;try{r=await fetch('/api/status',{cache:'no-store',signal:controller.signal});}finally{clearTimeout(timeout);}if(!r.ok)throw Error('HTTP '+r.status);const s=await r.json();renderStatus(s);}catch(e){setConnected(false);$('rawStatus').textContent='Não foi possível consultar /api/status: '+e.message;}finally{polling=false;}}
// A demo visual nunca envia comandos ao dispositivo. Só funciona em arquivo local ou ?demo=1.
const realCommand=command;command=async function(c,v,label){if(DEMO){if(c===1){demoMode=v;demoSource='celular';demoEnabled=true;}if(c===3)demoEnabled=!!v;if(c===33)demoCounter=v;if(c===35)demoCounter++;if(c===36)demoCounter=0;addEvent('[Prévia] '+label);toast('Prévia sem hardware — nenhum comando enviado');poll();return true;}return realCommand(c,v,label);};

// Extensoes HMI v3: alarme, sinoticos, modo AUTO, visualizacao HEX e historico.
const faultMap={1:[['Simular travamento',17,1],['Liberar esteira',17,0]],2:[['Aplicar vazamento',17,1],['Eliminar vazamento',17,0]],4:[['Perturbação térmica',17,1],['Remover perturbação',17,0]],10:[['Ativar falha',16,0],['Limpar falha',17,0]]};
const prevControls=renderControls;
renderControls=function(){
 prevControls();const f=$('faultSlot');f.replaceChildren();
 if(modeToEdit===1 && variantToEdit===0 || modeToEdit===2 && variantToEdit===0 || modeToEdit===4){
   for(const [name,c,v] of faultMap[modeToEdit]||[]){const b=document.createElement('button');b.className='btn secondary';b.textContent=name;b.addEventListener('click',()=>commandForMode(c,v,name));f.append(b);}
 } else {f.textContent='Utilize os controles específicos da função selecionada.';f.className='micro';}
};
$('autoModeSwitch').addEventListener('change',async e=>{
  const v=e.target.checked?1:0;
  const ok=await command(48,v,v?'Ativar simulação automática':'Congelar simulação (manual)');
  if(!ok)e.target.checked=!e.target.checked;
});
$('displaySource').addEventListener('change',async e=>{
  const n=Number(e.target.value);
  if(!await command(37,n,'Selecionar HEX0–HEX3'))e.target.value=String(last?.display_source??0);
});
$('ackAlarm').addEventListener('click',()=>command(49,1,'Reconhecer alarme didático'));
$('saveSettings').addEventListener('click',()=>saveRestore('save'));
$('restoreSettings').addEventListener('click',()=>{
 if(confirm('Restaurar os parâmetros salvos anteriormente no ESP32?'))saveRestore('restore');
});
async function saveRestore(op){
 try{
 const r=await fetch('/api/settings?'+op+'=1',{cache:'no-store'});
 if(!r.ok)throw Error('HTTP '+r.status);
 toast(op==='save'?'Configurações salvas no ESP32':'Configurações restauradas');
 await poll();
 }catch(e){toast('Erro ao salvar/restaurar: '+e.message,true);}
}
$('exportTrend').addEventListener('click',()=>{
  let csv='tempo_ms;valor;modo\n';
  for(const [t,v] of chartData)csv+=t+';'+v+';'+(chartMode+1)+'\n';
  const link=document.createElement('a');
  link.href=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));
  link.download='de10_tendencia.csv';link.click();setTimeout(()=>URL.revokeObjectURL(link.href),1000);
});

function svgProcess(s){
  const m=Number(s.mode),v=Number(s.value)||0,f=Number(s.flags)||0;
  const text=(t,x,y,size=15,color='#d5e5f3')=>`<text x="${x}" y="${y}" font-family="Arial" font-size="${size}" fill="${color}">${t}</text>`;
  const pct=Math.max(0,Math.min(100,v));
  const box=(x,y,w,h,fill='#20465c')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" rx="5"/>`;
  let svg='';
  if(m===2 || (m===11 && Number(s.submode)===2)){
    const label=m===2?'FLUIDOS SIMULADOS':'BATERIA SIMULADA';
    svg+=text(label,17,24,14);
    svg+=`<rect x="35" y="38" width="115" height="132" rx="10" fill="none" stroke="#80adff" stroke-width="4"/>`;
    svg+=box(41,164-pct*1.2,103,pct*1.2,m===11?'#86c39c':'#3cbed0');
    svg+=text(pct+'%',180,98,32,'#73dfc7');
    svg+=text(m===2?'Nível / vazão':'Estado de carga',180,130,14);
  }else if(m===1){
    svg+=text('ESTEIRA / CONTAGEM SIMULADAS',15,24,14);
    svg+=box(22,110,320,30,'#355168');
    for(let i=0;i<4;i++)svg+=box(39+i*78,81,43,28,i%2?'#dda85b':'#5babe6');
    svg+=text('Produzidas: '+v,20,168,19);svg+=text((f&2)?'FALHA / TRAVAMENTO':'Processo normal',175,60,14,(f&2)?'#ff9797':'#83dfb6');
  }else if(m===4){
    svg+=text('TEMPERATURA SIMULADA / PID',14,25,14);
    svg+=`<rect x="40" y="45" width="42" height="115" rx="20" fill="none" stroke="#80adff" stroke-width="3"/>`;
    svg+=box(48,150-Math.max(0,Math.min(v,100))*0.9,26,Math.max(0,Math.min(v,100))*0.9,'#e97864');
    svg+=text(v+' °C',110,101,32,'#ffb796');
    svg+=text((f&8)?'Perturbação ativa':'Sem perturbação',115,132,14);
  }else if(m===11){
    svg+=text('GERENCIAMENTO ENERGÉTICO',14,25,14);
    svg+=`<polygon points="45,70 245,70 275,155 70,155" fill="#204f89" stroke="#86b9ef" stroke-width="3"/>`;
    for(let i=0;i<4;i++)svg+=`<line x1="${70+i*48}" y1="72" x2="${93+i*48}" y2="153" stroke="#79a0c5"/>`;
    svg+=text(v+' W',300,104,26,'#7bdac6');
  }else{
    svg+=text('PROCESSO DIGITAL SIMULADO',15,24,14);
    svg+=box(30,74,300,32);svg+=box(30,74,Math.min(300,Math.max(0,v%101)*3),32,'#44bc9f');
    svg+=text('Variável atual: '+v,34,145,21);
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 390 185" role="img" aria-label="Sinótico do modo ${m+1}">${svg}</svg>`;
}
const alarmLabels={4:'Senha incorreta',8:'Tanque em nível crítico',9:'Vazamento no tanque',10:'Esteira travada',12:'Temperatura acima do limite',13:'Alarme industrial ativo',18:'Demanda acima do limite',20:'Falha na máquina',21:'Vibração elevada',22:'Umidade crítica',23:'Falha de redundância',24:'Bateria com carga baixa'};
const oldRenderStatus=renderStatus;
renderStatus=function(s){
  oldRenderStatus(s);
  if(!s.valid)return;
  $('autoModeSwitch').checked=!!s.auto_mode;
  $('displaySource').value=String(s.display_source??0);
  $('processAuto').textContent=(s.auto_mode?'Automático':'Manual')+' · '+(variants[Number(s.mode)]?.[Number(s.submode||0)]?.name||'');
  $('processValue').textContent=String(s.value)+' '+(names[Number(s.mode)]?.[2]||'');
  $('processSynoptic').innerHTML=svgProcess(s);
  if(false && (Number(s.flags)&128)) $('processSynoptic').innerHTML='<div class="statusbox">SEM ADC REAL: é necessário gerar e conectar o Intel Modular ADC IP. Não existem medições analógicas disponíveis.</div>'; 
  const a=Number(s.alarm_code)||0;
  $('alarmPanel').classList.toggle('safe',a===0);
  $('alarmName').textContent=a?(alarmLabels[a]||'Código de alarme '+a):'Sem alarme ativo';
  $('alarmDetail').textContent=a?(s.alarm_ack?'Alarme reconhecido; condição ainda presente.':'Condição anormal simulada pela FPGA; reconhecimento pendente.'):'Nenhum evento anormal ativo nos indicadores definidos.';
  $('alarmCount').textContent=String(s.alarm_events||0)+' eventos';
  $('ackAlarm').disabled=!a||s.alarm_ack;
  $('lastCommandSource').textContent=s.control_source||'—';
  $('key1Count').textContent=String(s.key1_count??0);
  $('switchRaw').textContent='0x'+Number(s.switches||0).toString(16).padStart(3,'0').toUpperCase();
  $('ledRaw').textContent='0x'+Number(s.leds||0).toString(16).padStart(3,'0').toUpperCase();
  $('perfTx').textContent=String(s.tx_commands||0)+' / '+String(s.acked_commands||0);
  $('perfCRC').textContent=String(s.rx_bad||0);
  $('perfLatency').textContent=String(s.latency_ms||0)+' ms (média '+String(s.avg_latency_ms||0)+' ms)';
  $('perfUptime').textContent=String(s.fpga_uptime_s||0)+'s / '+String(s.esp_uptime_s||0)+'s';
  $('perfTimeout').textContent=String(s.timeouts||0)+(s.uart_heartbeat===false?' · HEARTBEAT AUSENTE':'');
  $('perfFrames').textContent=String(s.rx_frames||0);
};
async function fetchEvents(){
  if(DEMO){$('industrialEvents').textContent='Prévia offline: eventos reais aparecem quando conectado ao ESP32.';return;}
  try{
   const r=await fetch('/api/events',{cache:'no-store'});if(!r.ok)throw Error('HTTP '+r.status);
   const e=await r.json();const box=$('industrialEvents');box.replaceChildren();
   for(const item of e.slice(-25).reverse()){
     const line=document.createElement('div');line.className='event';
     const name=document.createElement('b');name.textContent=item.event;
     const time=document.createElement('span');time.textContent=Math.floor(item.ms/1000)+' s';
     line.append(name,time);box.append(line);
   }
  }catch(e){$('industrialEvents').textContent='Histórico indisponível: '+e.message;}
}
fetchEvents();setInterval(fetchEvents,3500);

selectEditor(0,false);renderCatalog();poll();setInterval(poll,900);
