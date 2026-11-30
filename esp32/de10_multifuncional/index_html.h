#pragma once
// Interface responsiva e local; sem bibliotecas externas.
const char PAGE_HTML[] PROGMEM = R"PAGE(
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="theme-color" content="#0b121c">
<link rel="manifest" href="/manifest.webmanifest">
<title>DE10-Lite | Supervisório V4</title>
<style>
.modepower{display:inline-flex;align-items:center;gap:10px;min-height:44px;padding:8px 13px;border:1px solid #3e786f;border-radius:12px;background:#183a39;color:#e5fff8;font-weight:750;font-size:13px}.modepower input{appearance:none;width:41px;height:23px;border-radius:22px;background:#5e6e7f;position:relative;cursor:pointer;transition:background .2s}.modepower input:after{content:"";position:absolute;width:17px;height:17px;border-radius:50%;background:white;top:3px;left:3px;transition:transform .2s}.modepower input:checked{background:#12c6a5}.modepower input:checked:after{transform:translateX(18px)}

:root{--bg:#0b121c;--panel:#152130;--panel2:#1b2939;--line:#293b50;--text:#f2f7fc;--muted:#a1b2c5;--soft:#71869d;--accent:#61dbc2;--blue:#80adff;--warn:#f2b970;--danger:#ff8b8b;--shadow:0 12px 12px #02070f32;font-family:system-ui,-apple-system,"Segoe UI",Roboto,Arial,sans-serif;color-scheme:dark}
*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;background:radial-gradient(900px 500px at 95% -10%,#163453 0%,transparent 75%),var(--bg);color:var(--text)}button,input,select{font:inherit}button{cursor:pointer}button:disabled{opacity:.55;cursor:wait}a{color:inherit}button:focus-visible,input:focus-visible,select:focus-visible{outline:2px solid var(--accent);outline-offset:3px}
.container{width:min(1160px,100%);padding:0 18px;margin:auto}.top{border-bottom:1px solid #27384b;background:#0f1925dd;backdrop-filter:blur(12px);position:sticky;top:0;z-index:20}.topin{height:74px;display:flex;align-items:center;justify-content:space-between;gap:12px}.brand{display:flex;align-items:center;gap:12px;min-width:0}.mark{display:grid;grid-template-columns:repeat(2,10px);grid-template-rows:repeat(2,10px);gap:4px;transform:rotate(-8deg);flex-shrink:0}.mark i{background:var(--accent);border-radius:3px}.mark i:nth-child(2){opacity:.5}.mark i:nth-child(3){opacity:.7}.brand strong{font-size:17px;letter-spacing:.2px;white-space:nowrap}.brand small{display:block;color:var(--muted);font-size:11px;letter-spacing:1.4px;text-transform:uppercase;margin-top:2px}.headright{display:flex;align-items:center;gap:10px}.pill{display:inline-flex;gap:8px;align-items:center;border:1px solid var(--line);border-radius:99px;background:#1b2b3a;padding:8px 11px;color:var(--muted);font-size:12px;font-weight:700;white-space:nowrap}.dot{width:8px;height:8px;background:var(--warn);border-radius:50%;flex-shrink:0}.dot.ok{background:var(--accent);box-shadow:0 0 0 4px #61dbc21b}.dot.err{background:var(--danger)}.topdetail{color:var(--muted);font-size:12px}
.desktopnav{display:flex;gap:5px;padding:0 0 10px}.navbtn{padding:11px 16px;border:0;background:transparent;color:var(--muted);border-radius:10px;font-size:13px;font-weight:700}.navbtn.active{background:#254138;color:#98f4df}.navbtn:hover{background:#263b4d}
main{padding-top:23px;padding-bottom:110px}.view{display:none}.view.active{display:block}.sectiontop{display:flex;align-items:flex-start;justify-content:space-between;gap:12px;margin:0 0 17px}.sectiontop h1{font-size:clamp(22px,4vw,29px);letter-spacing:-.7px;margin:0}.sectiontop p{margin:5px 0 0;color:var(--muted);line-height:1.5;font-size:13px}
.grid{display:grid;grid-template-columns:repeat(12,minmax(0,1fr));gap:15px}.span8{grid-column:span 8}.span7{grid-column:span 7}.span6{grid-column:span 6}.span5{grid-column:span 5}.span4{grid-column:span 4}.span12{grid-column:span 12}
.card{background:linear-gradient(155deg,#192739,#121e2b);border:1px solid var(--line);border-radius:18px;padding:19px;box-shadow:var(--shadow);min-width:0}.card h2{font-size:16px;margin:0 0 6px;letter-spacing:-.2px}.card p{font-size:13px;line-height:1.55;color:var(--muted);margin:7px 0 12px}.cardhead{display:flex;justify-content:space-between;align-items:center;gap:12px;margin-bottom:13px}.tag{font-size:11px;text-transform:uppercase;letter-spacing:1.5px;color:var(--accent);font-weight:800}.muted{color:var(--muted)}.small{font-size:12px}.micro{font-size:11px;color:var(--soft);line-height:1.4}.hero{background:linear-gradient(115deg,#1b3944,#16304b 56%,#17263a);border-color:#125563;overflow:hidden;position:relative}.hero:after{content:"";width:225px;height:225px;border:35px solid #ffffff09;border-radius:50%;position:absolute;right:-55px;top:-100px;pointer-events:none}.hero .tag{position:relative;z-index:1}.hero h2{font-size:clamp(23px,4vw,33px);letter-spacing:-.8px;margin:10px 0 13px;max-width:530px;position:relative;z-index:1}.hero .metric{display:flex;align-items:baseline;gap:9px;margin:5px 0 14px;position:relative;z-index:1}.metric b{font-size:clamp(38px,7vw,60px);font-weight:760;line-height:1;font-variant-numeric:tabular-nums;letter-spacing:-2.5px}.metric span{font-size:14px;color:#b9d8e4}.herofoot{display:flex;flex-wrap:wrap;gap:8px;align-items:center;position:relative;z-index:1}
.chip{display:inline-flex;align-items:center;gap:6px;padding:7px 10px;border:1px solid #4c6c76;border-radius:9px;background:#0d263066;font-size:12px;color:#d8f2ed}.chip em{font-style:normal;color:var(--accent);font-weight:800}.chip.remote{border-color:#62bcd088;background:#1e475344}.chip.local{border-color:#a9b9cd88;background:#44512c33}
.btn{border:1px solid #3f6b68;border-radius:11px;padding:11px 14px;min-height:44px;background:#254e4d;color:#e9fff7;font-size:13px;font-weight:800;transition:filter .16s,transform .12s;text-align:center}.btn:hover{filter:brightness(1.12)}.btn:active{transform:translateY(1px)}.btn.primary{background:var(--accent);color:#082b28;border-color:var(--accent)}.btn.secondary{background:#24124a;border-color:#3c526a;color:#edf5ff}.btn.danger{background:#443038;border-color:#825561;color:#ffd6d6}.btn.ghost{background:transparent;border-color:#47617b;color:#d0e1f4}.row{display:flex;gap:9px;align-items:center;flex-wrap:wrap}.grow{flex:1}.label{display:block;font-size:12px;color:#bed1e1;font-weight:700;margin:0 0 7px}.input{width:100%;background:#0d1825;color:#edf6ff;border:1px solid #3b5067;border-radius:10px;padding:12px;min-height:44px}.input::placeholder{color:#8295aa}.input[type=range]{min-height:25px;accent-color:var(--accent);padding:0}.fieldrow{display:flex;align-items:flex-end;gap:9px;flex-wrap:wrap;margin:12px 0}.fieldrow>div{flex:1;min-width:135px}.actionrow{display:flex;flex-wrap:wrap;gap:9px;margin-top:15px}.actionrow .btn{margin:0}.hr{height:1px;background:var(--line);margin:15px 0}
.statgrid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:9px}.statbox{padding:12px 10px;border:1px solid #344a5f;background:#101c29;border-radius:11px;min-width:0}.statbox span{font-size:10px;letter-spacing:.4px;color:var(--muted);display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.statbox b{display:block;font-variant-numeric:tabular-nums;font-size:18px;margin-top:5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.ledbank{display:grid;grid-template-columns:repeat(10,minmax(0,1fr));gap:7px;margin-top:13px}.ledunit{text-align:center;font-size:10px;color:var(--muted);min-width:0}.leddot{width:min(100%,30px);aspect-ratio:1;border-radius:50%;background:#442f38;border:1px solid #6c4c53;box-shadow:inset 0 2px 5px #0007;margin:0 auto 8px;display:block}.leddot.on{background:#ff595d;border-color:#ff8183;box-shadow:0 0 12px #ff4c5f79,inset 0 1px 3px #fff6}.ledunit label{font-size:10px}
canvas{display:block;width:100%;height:145px}.chartlegend{display:flex;justify-content:space-between;gap:10px;color:var(--muted);font-size:11px;margin-top:7px}.statusline{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}.statusbox{padding:13px;border-radius:12px;background:#111d2a;border:1px solid #324357;line-height:1.5;font-size:12px;color:var(--muted)}.statusbox strong{color:var(--text)}
.catalogtoolbar{display:flex;gap:10px;margin:0 0 13px}.search{flex:1}.filterbar{display:flex;gap:8px;overflow:auto;padding:0 0 13px;scrollbar-width:thin}.filter{background:#1d2b3a;color:var(--muted);border:1px solid var(--line);border-radius:30px;padding:9px 14px;white-space:nowrap;font-size:12px;font-weight:700}.filter.active{background:#225044;border-color:#4caa91;color:#aeffe6}.catalog{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}.modeitem{text-align:left;display:flex;gap:12px;align-items:center;background:#162331;border:1px solid #2c3d50;border-radius:13px;padding:12px;color:var(--text);min-width:0}.modeitem:hover{border-color:#78c6b6}.modeitem.selected{border-color:var(--accent);background:#1d3c3a}.modeitem .number{display:grid;place-items:center;flex:0 0 35px;height:35px;border-radius:10px;background:#2c3c50;color:#cbddf0;font-weight:800;font-size:12px}.modeitem.selected .number{background:#2c7462;color:#e1fff7}.modeitem .name{font-size:12px;font-weight:750;line-height:1.3}.modeitem .sub{font-size:10px;color:var(--muted);display:block;margin-top:4px}.modeitem .picked{margin-left:auto;font-size:10px;color:var(--accent)}
.controltitle{font-size:20px;font-weight:800;letter-spacing:-.4px}.controlcopy{font-size:13px;color:var(--muted);line-height:1.6;margin:8px 0 16px}.controlslot .btn{min-width:94px}.ledcontrols{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:8px}.toggleled{border:1px solid #425669;background:#0e1a27;display:flex;flex-direction:column;align-items:center;gap:9px;padding:11px 4px;border-radius:11px;color:var(--muted);font-size:12px;font-weight:800;min-height:70px}.toggleled:before{content:"";border-radius:50%;width:21px;height:21px;border:1px solid #765861;background:#56323b}.toggleled.on{border-color:#d26d70;color:#ffdddd}.toggleled.on:before{background:#ff616b;box-shadow:0 0 12px #ff5a6b80}.pad{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:8px}.pad .btn{min-width:0;padding:13px 5px}.fieldtitle{font-size:12px;color:var(--muted);margin-top:12px}.split{display:grid;grid-template-columns:1fr 1fr;gap:12px}
.switchgrid{display:grid;grid-template-columns:repeat(5,1fr);gap:8px}.switch{background:#101d29;border:1px solid #34495e;border-radius:11px;text-align:center;padding:10px 4px}.switch .switchrail{display:block;width:23px;height:37px;background:#273748;border-radius:8px;border:1px solid #486076;position:relative;margin:7px auto 9px}.switchrail:after{content:"";position:absolute;left:3px;right:3px;bottom:3px;height:14px;background:#8299af;border-radius:5px;transition:transform .14s}.switch.on .switchrail:after{transform:translateY(-15px);background:var(--accent)}.switch strong{font-size:11px}.switch small{display:block;font-size:10px;color:var(--muted)}.events{display:flex;flex-direction:column;gap:8px}.event{display:flex;gap:10px;align-items:baseline;justify-content:space-between;border-bottom:1px solid #2a3b4c;padding:9px 0;font-size:12px}.event:last-child{border:0}.event span{color:var(--muted)}.event b{font-weight:650}.empty{padding:14px;text-align:center;color:var(--muted);font-size:12px}
.toast{position:fixed;bottom:96px;left:50%;transform:translateX(-50%) translateY(20px);background:#d4fff2;color:#07342c;border-radius:12px;z-index:40;padding:12px 18px;font-size:13px;font-weight:750;box-shadow:0 18px 35px #0008;opacity:0;pointer-events:none;transition:opacity .25s,transform .25s;max-width:90vw;text-align:center}.toast.show{opacity:1;transform:translateX(-50%) translateY(0)}.toast.error{background:#ffd9d9;color:#592222}.bottomnav{display:none}.helptxt{color:var(--soft);font-size:11px;margin:10px 0 0;line-height:1.6}.mono{font-family:ui-monospace,SFMono-Regular,Consolas,monospace;word-break:break-word}.hide{display:none!important}
@media(max-width:890px){.span8,.span7,.span6,.span5,.span4{grid-column:span 12}.catalog{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:600px){.container{padding:0 13px}.topin{height:68px}.brand strong{font-size:15px}.brand small{font-size:10px}.topdetail{display:none}.desktopnav{display:none}main{padding-top:16px;padding-bottom:111px}.card{padding:15px;border-radius:15px}.grid{gap:11px}.sectiontop{margin-bottom:14px}.sectiontop h1{font-size:23px}.statgrid{gap:7px}.statbox b{font-size:15px}.ledbank{gap:4px}.ledunit{font-size:9px}.leddot{margin-bottom:6px}.catalog{grid-template-columns:1fr 1fr;gap:8px}.modeitem{padding:10px;gap:8px}.modeitem .number{flex-basis:29px;height:29px;font-size:11px}.modeitem .name{font-size:11px}.modeitem .sub{font-size:9px}.split{grid-template-columns:1fr}.bottomnav{display:grid;position:fixed;left:0;right:0;bottom:0;z-index:25;grid-template-columns:repeat(4,1fr);background:#101c29f4;border-top:1px solid #314258;padding:6px 6px calc(7px + env(safe-area-inset-bottom));backdrop-filter:blur(12px)}.bottomnav .navbtn{display:flex;flex-direction:column;align-items:center;gap:4px;border-radius:10px;padding:7px 3px;font-size:10px;min-height:52px}.bottomnav .navbtn .ico{font-size:19px;line-height:1}.toast{bottom:87px}.hero h2{font-size:26px}.metric b{font-size:47px}}
@media(prefers-reduced-motion:reduce){*{scroll-behavior:auto!important;transition:none!important}}

/* Extensoes da HMI - v3 */
.simview{min-height:155px;position:relative;border:1px solid #32506b;background:linear-gradient(#122538,#0b1826);border-radius:14px;padding:14px;overflow:hidden}
.simview svg{display:block;width:100%;height:185px}
.alarmcard{border-color:#912c4a;background:linear-gradient(145deg,#2a2626,#1d202a)}
.alarmcard.safe{border-color:#376459;background:linear-gradient(145deg,#142d29,#132231)}
.alarmlead{font-size:18px;font-weight:800;color:#ffe2b0}
.alarmcard.safe .alarmlead{color:#9ce8d1}
.supercontrols{display:flex;gap:9px;flex-wrap:wrap;align-items:center}
.supercontrols label{font-size:12px;color:var(--muted)}
.simplekv{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:12px}
.simplekv>div{padding:10px;background:#122234;border:1px solid #30435c;border-radius:10px}
.simplekv b{font-size:16px;display:block;margin-top:3px}
.simplekv small{font-size:11px;color:var(--muted)}
#industrialEvents{max-height:280px;overflow:auto}
#faultSlot{display:flex;gap:8px;flex-wrap:wrap;margin-top:10px}
@media (max-width:650px){.supercontrols>*{flex:1 1 125px}.simplekv{grid-template-columns:repeat(2,minmax(0,1fr))}}
</style>
</head>
<body>
<header class="top"><div class="container">
 <div class="topin"><div class="brand"><span class="mark" aria-hidden="true"><i></i><i></i><i></i><i></i></span><div><strong>DE10 Control</strong><small>Supervisório digital</small></div></div><div class="headright"><span class="topdetail">MAX 10 · ESP32 · Wi-Fi</span><span class="pill" id="linkPill"><span class="dot" id="linkDot"></span><span id="linkText">Conectando</span></span></div></div>
 <nav class="desktopnav" aria-label="Seções"><button class="navbtn active" data-tab="dashboard">Visão geral</button><button class="navbtn" data-tab="aplicacoes">Aplicações</button><button class="navbtn" data-tab="io">Entradas e saídas</button><button class="navbtn" data-tab="sistema">Sistema</button></nav>
</div></header>
<main class="container">
<section class="view active" id="dashboard">
 <div class="sectiontop"><div><h1>Visão geral</h1><p>Monitoramento da FPGA e controle remoto em tempo real.</p></div><span class="pill" id="sourcePill">Origem: —</span></div>
 <div class="grid">
  <article class="card hero span7"><div class="tag">Aplicação em execução <span id="heroNum">01 / 12</span></div><h2 id="heroName">Aguardando dados da FPGA</h2><div class="metric"><b id="heroValue">—</b><span id="heroUnit">—</span></div><div class="herofoot"><span class="chip" id="heroOrigin">Controle: —</span><span class="chip">Atualização <em id="heroAge">—</em></span></div><div class="actionrow"><button class="btn primary" data-goto="aplicacoes">Abrir controles</button></div></article>
  <article class="card span5"><div class="cardhead"><h2>Estado do sistema</h2><span class="tag">UART 115200</span></div><div class="statgrid"><div class="statbox"><span>Modo atual</span><b id="statMode">—</b></div><div class="statbox"><span>Origem</span><b id="statOwner">—</b></div><div class="statbox"><span>Celulares</span><b id="statClients">—</b></div><div class="statbox"><span>SW local</span><b id="statLocal">—</b></div><div class="statbox"><span>KEY0</span><b id="statKey">—</b></div><div class="statbox"><span>HEX auxiliar</span><b id="statHex">—</b></div></div><p class="helptxt" id="priorityHint">Chaves e botões funcionam sem desbloqueio. Em comandos simultâneos, o celular tem prioridade.</p></article>
  <article class="card span7"><div class="cardhead"><h2>Histórico da variável</h2><span class="micro">Últimas amostras recebidas</span></div><canvas id="trend" height="145" aria-label="Gráfico recente do valor informado pela FPGA" role="img"></canvas><div class="chartlegend"><span id="chartMin">Mín: —</span><span id="chartCount">Aguardando dados</span><span id="chartMax">Máx: —</span></div><p class="helptxt">O gráfico mostra o valor disponibilizado pelo modo atual. Ele não representa uma medição analógica real quando o modo é simulado.</p></article>
  <article class="card alarmcard safe span5" id="alarmPanel"><div class="cardhead"><h2>Alarmes da simulação</h2><span class="tag" id="alarmCount">0 eventos</span></div><div class="alarmlead" id="alarmName">Sem alarme ativo</div><p id="alarmDetail">Os alarmes são gerados pela lógica da FPGA, não por sensores de segurança reais.</p><div class="actionrow"><button class="btn secondary" id="ackAlarm">Reconhecer alarme</button><button class="btn ghost" data-goto="sistema">Ver eventos</button></div></article>
  <article class="card span7"><div class="cardhead"><h2>Sinótico do processo</h2><span class="tag">Dados recebidos da FPGA</span></div><div class="simview" id="processSynoptic" aria-label="Representação do processo selecionado">Aguardando status...</div><div class="simplekv"><div><small>Valor do processo</small><b id="processValue">—</b></div><div><small>Modo de operação</small><b id="processAuto">—</b></div></div></article>
  <article class="card span5"><div class="cardhead"><h2>LEDR0–LEDR9</h2><span class="tag">Estados de saída informados pela FPGA</span></div><div class="ledbank" id="ledBank"></div><div class="hr"></div><div class="statusline"><span class="small muted">Máscara de LEDs</span><strong class="mono" id="ledMask">—</strong></div><button class="btn secondary" style="margin-top:14px;width:100%" data-goto="io">Ver entradas e saídas</button></article>
 </div>
</section>
<section class="view" id="aplicacoes">
 <div class="sectiontop"><div><h1>Aplicações</h1><p>Selecione um dos 12 módulos e envie comandos à FPGA.</p></div><span class="pill">12 módulos</span></div>
 <div class="card" style="margin-bottom:13px"><div class="catalogtoolbar"><input id="searchMode" class="input search" type="search" placeholder="Buscar aplicação..." aria-label="Buscar aplicação"></div><div class="filterbar" id="filters" role="group" aria-label="Filtrar aplicações"></div><div class="catalog" id="catalog"></div><p class="empty hide" id="noResults">Nenhuma aplicação encontrada.</p></div>
 <article class="card" id="modeControls"><div class="cardhead"><div><span class="tag" id="controlNumber">MODO 01</span><h2 class="controltitle" id="controlName">Painel de LEDs</h2></div><span class="chip" id="controlActive">Selecione um modo</span></div><p class="controlcopy" id="controlDescription"></p><div class="row"><button class="btn primary" id="activateMode">Selecionar aplicação</button><label class="modepower"><input type="checkbox" id="functionSwitch" checked><span id="functionSwitchLabel">Função ligada</span></label></div><div class="hr"></div><div class="supercontrols" style="margin:8px 0 18px"><label><input type="checkbox" id="autoModeSwitch" checked> Temporização automática (processos simulados)</label><span class="micro">Manual: congela a dinâmica temporal; comandos continuam disponíveis.</span></div><div id="controlSlot" class="controlslot"></div>
<div class="hr"></div><h2>Simular sensores e falhas</h2><p class="helptxt">As alterações abaixo atuam nos modelos didáticos, não em equipamentos físicos.</p><div id="faultSlot"></div><p class="helptxt">Controle local e remoto funcionam juntos. A última alteração é aplicada; em coincidências, o celular prevalece.</p></article>
</section>
<section class="view" id="io">
 <div class="sectiontop"><div><h1>Entradas e saídas</h1><p>Espelho dos sinais físicos e controle dos displays de sete segmentos.</p></div></div>
 <div class="grid">
  <article class="card span6"><div class="cardhead"><h2>Chaves da DE10-Lite</h2><span class="tag">SW9–SW0</span></div><div class="switchgrid" id="switchBank"></div><p class="helptxt">No Modo 1, SW0–SW9 controlam diretamente LEDR0–LEDR9. Nos outros modos, SW0–SW3 configuram um parâmetro, KEY1 aplica e KEY0 executa a ação. SW9 comanda o visor auxiliar nos modos 2–12.</p><div class="statgrid"><div class="statbox"><span>Chaves no modo atual</span><b id="switchMode">—</b></div><div class="statbox"><span>Parâmetro</span><b id="switchParam">—</b></div><div class="statbox"><span>KEY0 acionamentos</span><b id="switchKey">—</b></div></div></article>
  <article class="card span6"><div class="cardhead"><h2>Displays HEX0–HEX3</h2><span class="tag">Contador independente</span></div><div class="statbox" style="margin-bottom:12px"><span>Valor do contador</span><b style="font-size:34px" id="segValue">—</b><span id="segVisible">Visor: —</span></div><div class="actionrow"><button class="btn secondary" data-cmd="34" data-value="1">Mostrar contador</button><button class="btn ghost" data-cmd="34" data-value="0">Voltar ao modo</button></div><form id="segForm" class="fieldrow"><div><label class="label" for="segInput">Definir valor (0 a 255)</label><input class="input" id="segInput" type="number" min="0" max="255" value="0" required></div><button class="btn primary" type="submit">Aplicar valor</button></form><div class="actionrow"><button class="btn secondary" data-cmd="35" data-value="0">Incrementar +1</button><button class="btn danger" data-cmd="36" data-value="0">Zerar</button></div><p class="helptxt">SW9 também pode mostrar o contador, KEY1 incrementa e KEY0 zera nos modos 2–12. HEX4–HEX5 continuam exibindo o número do modo.</p></article>
  <article class="card span6"><div class="cardhead"><h2>Conteúdo dos displays HEX0–HEX3</h2><span class="tag">Visualização selecionável</span></div><label class="label" for="displaySource">Informação exibida</label><select id="displaySource" class="input"><option value="0">Valor da aplicação / SW9</option><option value="1">Contador independente</option><option value="2">Máscara dos LEDs</option><option value="3">Posição das chaves</option><option value="4">Código de alarme</option><option value="5">Tempo de execução da FPGA</option></select><p class="helptxt">HEX4–HEX5 continuam indicando o número do modo. A seleção remota não altera as chaves físicas.</p></article>
  <article class="card span6"><h2>Origem do comando</h2><div class="simplekv"><div><small>Última ação aplicada</small><b id="lastCommandSource">—</b></div><div><small>Botão KEY1</small><b id="key1Count">—</b></div><div><small>Estado físico das chaves</small><b id="switchRaw">—</b></div><div><small>LEDR comandados pela lógica</small><b id="ledRaw">—</b></div></div></article>
  <article class="card span12"><div class="cardhead"><h2>Estado lógico dos LEDs</h2><span class="tag">LEDR0–LEDR9</span></div><div class="ledbank" id="ledBankIO"></div><p class="helptxt">Indicadores somente leitura: as cores refletem os bits recebidos da FPGA, não comandos estimados pelo navegador.</p></article>
 </div>
</section>
<section class="view" id="sistema">
 <div class="sectiontop"><div><h1>Sistema</h1><p>Diagnóstico da comunicação e estado de controle.</p></div></div>
 <div class="grid"><article class="card span6"><div class="cardhead"><h2>Comunicação</h2><span class="tag">ESP32 ↔ MAX 10</span></div><div class="statgrid"><div class="statbox"><span>UART</span><b>115200</b></div><div class="statbox"><span>Wi-Fi</span><b>2,4 GHz</b></div><div class="statbox"><span>Status</span><b id="sysStatus">—</b></div></div><p>Firmware do ESP32 hospeda a interface localmente. Não há necessidade de conexão com a internet.</p><div class="actionrow"><button class="btn secondary" id="forceRefresh">Atualizar agora</button></div></article>
 <article class="card span6"><h2>Conexões físicas</h2><div class="events"><div class="event"><b>ESP32 P17 (TX2)</b><span>DE10 Arduino IO0 · AB5</span></div><div class="event"><b>DE10 Arduino IO1 · AB6</b><span>ESP32 P16 (RX2)</span></div><div class="event"><b>GND ESP32</b><span>GND DE10-Lite</span></div><div class="event"><b>Clock FPGA</b><span>PIN_P11 · 50 MHz</span></div></div><p class="helptxt">Comunicação em 3,3 V. Não conecte 5 V aos pinos UART.</p></article>
 <article class="card span12"><div class="cardhead"><h2>Diagnóstico e desempenho</h2><span class="tag">Contadores reais</span></div><div class="simplekv"><div><small>Comandos transmitidos / confirmados</small><b id="perfTx">—</b></div><div><small>Pacotes com CRC incorreto na FPGA</small><b id="perfCRC">—</b></div><div><small>Latência de confirmação UART</small><b id="perfLatency">—</b></div><div><small>FPGA / ESP32 ligados há</small><b id="perfUptime">—</b></div><div><small>Timeouts de confirmação</small><b id="perfTimeout">—</b></div><div><small>Tramas de status recebidas</small><b id="perfFrames">—</b></div></div><p class="helptxt">Estes contadores não são indicadores do uso de elementos lógicos da FPGA. Para essa informação, consulte o relatório Fitter do Quartus.</p></article>
 <article class="card span12"><div class="cardhead"><h2>Registro de eventos do ESP32</h2><span class="tag">Últimos 48 eventos · RAM</span></div><div id="industrialEvents" class="events">Aguardando eventos...</div><div class="actionrow"><a class="btn secondary" href="/api/events.csv">Exportar eventos CSV</a><button class="btn secondary" id="saveSettings">Salvar configuração no ESP32</button><button class="btn ghost" id="restoreSettings">Restaurar configuração salva</button><button class="btn secondary" id="exportTrend">Exportar gráfico CSV</button></div><p class="helptxt">O histórico de eventos fica na RAM e é perdido ao desligar o ESP32. Configurações são salvas somente quando solicitadas. O arquivo CSV do gráfico contém amostras recebidas nesta sessão.</p></article>
 <article class="card span12"><div class="cardhead"><h2>Receitas salvas</h2><span class="tag">Flash do ESP32</span></div><p>Escolha um modo e ajuste seus parâmetros. Em seguida, salve uma das quatro receitas. Para recuperar uma receita, pressione Aplicar. Não há gravação automática na Flash.</p><div class="actionrow" id="recipeActions"></div></article>
 <article class="card span12"><div class="cardhead"><h2>Eventos da sessão</h2><span class="micro">Eventos locais do navegador</span></div><div class="events" id="events"><div class="empty">Nenhum evento registrado.</div></div></article>
 <article class="card span12"><div class="cardhead"><h2>Status bruto da FPGA</h2><span class="tag">/api/status</span></div><pre id="rawStatus" class="statusbox mono" style="overflow:auto;white-space:pre-wrap">Aguardando...</pre><p class="helptxt">O retorno HTTP confirma a comunicação com o ESP32; a propriedade valid indica se um pacote recente da FPGA foi recebido.</p></article>
 </div>
</section>
</main>
<nav class="bottomnav" aria-label="Navegação principal"><button class="navbtn active" data-tab="dashboard"><span class="ico">▦</span>Visão geral</button><button class="navbtn" data-tab="aplicacoes"><span class="ico">▤</span>Modos</button><button class="navbtn" data-tab="io"><span class="ico">◉</span>Entradas/I-O</button><button class="navbtn" data-tab="sistema"><span class="ico">⚙</span>Sistema</button></nav>
<div class="toast" id="toast" role="status" aria-live="polite"></div>
<script>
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
</script>
</body>
</html>

)PAGE";
