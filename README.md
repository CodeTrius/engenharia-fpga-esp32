# ProjetoFPGAESP — Sistema Multifuncional DE10-Lite + ESP32

Sistema multifuncional em Verilog para placa FPGA Intel MAX 10 (**Terasic DE10-Lite**) integrado a um **ESP32-WROOM-32** via UART (`115200 8N1`), com dashboard VGA (`640x480`), display de 7 segmentos, controle local e interface web embarcada.

## Estrutura do projeto

- **Núcleo Verilog e restrições de clock (`*.v`, `*.sdc`)**:
  - `sistema_multifuncional.v` — módulo principal de integração, decodificação de comandos UART e roteamento de processos
  - `modos.v`, `processos_adicionais.v`, `extensoes_25a36.v` — modos operacionais e processos industriais simulados
  - `vga_dashboard_12.v` — controlador e dashboard VGA
  - `uart_rx.v`, `uart_tx.v`, `uart_packet.v` — comunicação serial e empacotamento com CRC8
  - `display.v`, `display_independente.v`, `controle_local.v` — interface local (7 segmentos, chaves/botões e LEDs)
  - `sistema_multifuncional.sdc` — restrição de clock de 50 MHz
- **Projeto Intel Quartus**: `ProjectFPGAESP.qpf`, `ProjectFPGAESP.qsf`, `ProjectFPGAESP.cdf`
- **Firmware ESP32 (`esp32/de10_multifuncional/`)**:
  - `de10_multifuncional.ino` — servidor HTTP, ponto de acesso Wi-Fi, persistência e ponte UART com a FPGA
  - `index_html.h`, `interface_mobile.html` — interface web embarcada e versão HTML standalone
- **Auditoria técnica**: `AUDITORIA_20261119.md` e scripts/testbenches de verificação em `auditoria_20261119/`

## Segurança (rede e acesso HTTP)

No arquivo `esp32/de10_multifuncional/de10_multifuncional.ino`, as credenciais padrão do ponto de acesso (`DE10-V5`) são apenas de demonstração em bancada e a autenticação HTTP (`ENABLE_HTTP_AUTH`) está desativada por padrão (`0`). Antes de utilizar fora de ambiente isolado de laboratório, altere `AP_PASS`, habilite `ENABLE_HTTP_AUTH` e defina uma senha forte em `AUTH_PASS`.

## Estado atual

Consulte [AUDITORIA_20261119.md](AUDITORIA_20261119.md) para a lista de pendências identificadas na revisão técnica (incluindo análise de timing a 50 MHz e sincronização de comandos na interface web).
