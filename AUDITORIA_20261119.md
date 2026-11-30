# Auditoria do ProjetoFPGAESP — 19/11/2026

## Resultado

Foram revisados os 11 fontes Verilog, o firmware ESP32, a página embarcada, sua cópia HTML, o QPF, o QSF, o SDC, o CDF e os relatórios de compilação. Há erros confirmados; o projeto ainda não pode ser considerado validado para funcionamento confiável a 50 MHz.

Os fontes de produção foram preservados. Os scripts, cópia de simulação, logs e binários de verificação estão na subpasta `auditoria_20261119`, dentro deste mesmo projeto. Nenhuma placa foi programada. A comparação SHA-256 dos arquivos revisados confirmou que não foram modificados durante a auditoria.

Durante a revisão ficou disponível a compilação completa de 19/11/2026 às 13:05. Portanto, o `.sof` agora é atualizado; a observação anterior sobre o arquivo de 17/11 foi superada. A compilação atual continua reprovada no timing.

## Erros e correções necessárias

### 1. Alta prioridade — timing interno reprovado

`ProjectFPGAESP.sta.summary`: setup mínimo de **−72,261 ns** no modelo lento a 85 °C, −64,162 ns a 0 °C e −17,627 ns no modelo rápido. O relatório detalhado localiza o pior caminho entre `u20_solar|solar.temp[1]` e `display_vga|history~659`: atraso de dados de **92,601 ns** para uma relação de clock de **20 ns**.

O cálculo combinacional em `processos_adicionais.v:235`, seguido da seleção/escala do histórico VGA, não fecha o timing. O PID também contém divisões combinacionais extensas e precisa entrar na revisão de temporização. É necessário dividir os cálculos em etapas e registrar resultados, verificando equivalência e repetindo a análise. A baixa frequência de amostragem do gráfico, por si só, não elimina os requisitos de setup dos registradores.

Evidência: `auditoria_20261119/caminhos_setup.txt` e `pior_caminho.txt`. Não basta a mensagem “Successful” do fluxo de compilação: o Timing Analyzer emite avisos críticos.

### 2. Alta prioridade — comandos web podem atingir a aplicação errada

Em `esp32/de10_multifuncional/index_html.h:116`, `commandForMode` consulta variáveis globais novamente após aguardar respostas; não existe fila que mantenha seleção, subfunção e parâmetro como uma operação indivisível.

Reprodução: iniciar ajuste da irrigação e trocar o editor enquanto o comando aguarda ACK. A sequência capturada foi `[[1,2],[19,0],[16,55]]`: seleciona fluidos, passa para tanque e aplica ali o setpoint destinado à irrigação. Duas operações simultâneas também intercalam seleções e parâmetros. Nos LEDs, dois cliques rápidos no mesmo botão podem enviar ligar duas vezes, pois a máscara é recalculada a partir do status antigo (`index_html.h:168`).

Correção: capturar modo/submodo/máscara no início da ação, serializar grupos completos de comandos e impedir que um status atrasado substitua o estado de uma ação em andamento. Evidência: `interface.log` e `test_interface.js`.

### 3. Alta prioridade — receitas e configurações perdem a subfunção

`de10_multifuncional.ino:346` e `:431`: salva-se o modo, mas não `submode`. Os parâmetros `rememberedA/B` são indexados apenas pelo modo. Ao recuperar, o comando 1 zera a subfunção no FPGA e os parâmetros seguintes são aplicados à função principal.

Reprodução em RTL da sequência emitida por `routeRecipe`: uma receita fotovoltaica com A=90/B=40 retorna como consumo de energia, submodo 0 e valor 900 W. O mesmo problema afeta contador, irrigação, dosagem, mini-CLP, PWM e outras variantes. Além disso, ajustes locais não atualizam `rememberedA/B`, e seus valores iniciais zero não representam necessariamente os padrões dos processos.

Correção: salvar/restaurar subfunção e parâmetros válidos por função; selecionar a subfunção antes de parametrizar. A restauração deve ter escopo explícito para parâmetros que não voltam pelo status. Evidência: código do firmware e `rtl.log`.

### 4. Média prioridade — restauração informa sucesso mesmo quando falha

`de10_multifuncional.ino:369`: `routeSettings` ignora o retorno das chamadas `execute` e termina com HTTP 200/`ok:true`. Com o FPGA desconectado, a interface pode anunciar restauração concluída. Se o estado salvo for desligado, a função é desligada antes do envio dos parâmetros, que são rejeitados pelo FPGA.

Correção: verificar cada ACK, interromper em erro, aplicar parâmetros na ordem adequada e só retornar sucesso após concluir a sequência. Identificado por inspeção do código; não foi usado hardware/NVS nesta auditoria.

### 5. Média prioridade — botões genéricos têm significado incorreto em algumas funções

`index_html.h:184` cria Iniciar/Pausar para quase todos os modos. Entretanto, `modos.v`, no elevador, não implementa pausa; o ACK do comando pode ser zero e o elevador continuar andando. No fotovoltaico, ação 1 significa aplicar sombra e ação 0 retirar sombra: “Iniciar” reduz a potência inicial de 380 para 95 W.

Correção: definir os botões por subfunção e apresentar apenas ações implementadas, com rótulos correspondentes. ACK de recepção não deve ser apresentado como comprovação de uma operação não implementada. Ambos os casos foram reproduzidos em `rtl.log`.

### 6. Média prioridade — reset pode ser sobrescrito pelo avanço periódico

`processos_adicionais.v:397` e `:400`: no BMS, o reset e o avanço de um segundo escrevem em `soc` no mesmo bloco. A atribuição posterior prevalece. Com SOC=20 e reset no mesmo ciclo do tick, o resultado observado foi 21, em vez de 65.

Há estrutura semelhante em tanque, esteira, PID, dosagem e irrigação; esses demais casos precisam de testes próprios ao corrigir. Usar prioridade explícita para reset/comando antes da evolução temporal. A reprodução do BMS consta em `rtl.log`.

### 7. Média prioridade — referência VGA pode divergir do processo

`sistema_multifuncional.v:468`: `vga_target` guarda o último parâmetro A e alguns padrões por grupo, mas não acompanha os parâmetros efetivos das subfunções. Selecionar fluidos e depois irrigação deixa **REF=80**, embora o setpoint real da irrigação seja **55**. Comandos fora da faixa também podem atualizar essa referência mesmo que o módulo ignore o parâmetro.

Correção: expor a referência efetivamente usada pelo módulo ativo e selecioná-la junto ao valor/status. Reprodução: `rtl.log`.

### 8. Média prioridade — subfunções inexistentes são aceitas

`sistema_multifuncional.v:99` e `:121`, e validação do ESP32: qualquer submodo 0..2 é aceito independentemente do grupo. Exemplo: enviar submodo 2 ao PID gera ACK=0, mas desativa sua instância, que só é ativa no submodo 0.

A interface normal limita as opções, porém a API e o protocolo aceitam a combinação inválida. Correção: validar o número de variantes por grupo antes de alterar o estado. Reprodução: `rtl.log`.

### 9. Média prioridade — fontes atuais não compilam diretamente no Questa

`sistema_multifuncional.v:101` usa `function_enabled` antes da declaração da linha 124. A linha 198 usa `show_counter_sevenseg` antes da declaração da linha 214. O Quartus aceitou, mas o Questa retornou quatro erros, tanto em Verilog quanto em SystemVerilog.

Para executar os testes, `prepare_sim.py` criou **somente na subpasta de auditoria** uma cópia que antecipa essas duas declarações, sem mudar expressões ou lógica. Os testes de integração usam essa cópia. Correção recomendada: antecipar as duas declarações no fonte principal. Evidências: `vlog.log`, `vlog_sv.log` e `vlog_adjusted.log`.

### 10. Baixa prioridade — código de alarme VGA deslocado

`vga_dashboard_12.v:275`: os dígitos são escritos nas posições 28/29, mas os dois zeros do texto estão nas posições 29/30. O código decimal 13 apareceu na simulação como `ALARME:0D0`. Há também conversão hexadecimal, enquanto a interface web usa códigos decimais.

Correção: usar as posições 29/30 e escolher uma representação numérica consistente. Evidência: `vga.log`.

## Verificações aprovadas e limites

| Verificação | Resultado |
|---|---|
| Arquivos do QSF | Os 11 fontes existem; entidade e dispositivo definidos |
| Pinagem | 84 sinais conferidos contra o `.pin` do Fitter; sem duplicidade de pinos no QSF |
| Quartus completo de 19/11 | Gerou `.sof`/`.pof`; timing reprovado conforme item 1 |
| ESP32 Dev Module | Compilação concluída; programa 1.001.960 bytes (76%), globais 49.696 bytes (15%) |
| JavaScript | Sintaxe aprovada com `node --check` |
| Página offline | Igual à página embarcada; IDs HTML sem duplicidade |
| VGA em simulação RTL | Quadro de 800×525, área visível 640×480, HS de 96 pixels e VS de 2 linhas, RGB preto fora da área visível; aproximadamente 59,524 Hz |
| UART em simulação RTL | 115200 8N1, rejeição de CRC inválido, status de 30 bytes, CRC8 e sequência de ACK conferidos |
| LEDs em simulação | Comandos UART ligaram e apagaram os dez bits corretamente |

O Arduino CLI emitiu um erro de inicialização referente à instalação `serial-discovery_backup`, mas a compilação terminou com código de saída zero e gerou o binário. É uma observação do ambiente de ferramentas.

O SDC contém apenas o clock de 50 MHz e sua incerteza. O relatório registra entradas/saídas externas sem restrições de atraso; a simulação funcional não prova timing elétrico do VGA. A variável de laço `k` também produz um aviso de latch no VGA; inicializá-la evita esse aviso, mas não resolve os caminhos críticos demonstrados acima.

As variantes não instanciadas de `processos_adicionais.v` e `extensoes_25a36.v` foram lidas, mas não receberam cobertura funcional exaustiva. Recursos opcionais RS485 e IRQ estão desabilitados e não foram testados fisicamente. Os testes não equivalem a uma prova formal de ausência de outros erros.

## Ordem sugerida para correção

1. Corrigir o timing dos cálculos e do histórico VGA; antecipar declarações para permitir simulação direta.
2. Serializar comandos da interface e corrigir persistência por subfunção.
3. Ajustar ações disponíveis, validação de submodos e prioridade de reset.
4. Corrigir referências/textos VGA e repetir os testes de regressão.
5. Gerar novos binários e validar nas placas antes da gravação persistente.
