// Plataforma didatica DE10-Lite + ESP32-WROOM-32 (Wi-Fi)
// P11 = oscilador 50 MHz. AB5=RX UART, AB6=TX UART. 115200 8N1.
// V5: 12 grupos de aplicacoes com subfuncoes selecionadas por comando 0x13.
// VGA reincorporado: 12 telas dedicadas, graficos e sinoticos independentes do Wi-Fi.
module sistema_multifuncional (
    input wire MAX10_CLK1_50,
    input wire ARDUINO_IO0,
    output wire ARDUINO_IO1,
    input wire ARDUINO_IO2, // D2 - analisador logico 3,3 V, opcional
    output wire ARDUINO_IO3, // D3 - gerador TTL 3,3 V, opcional
    output wire ARDUINO_IO4, // D4 - aviso de evento local (IRQ), opcional
    input wire [9:0] SW,
    input wire KEY0, KEY1,
    output reg [9:0] LEDR,
    output wire [6:0] HEX0,HEX1,HEX2,HEX3,HEX4,HEX5,
    output wire [3:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS
);
    reg function_enabled=1'b1;
    wire show_counter_sevenseg;
    wire clk=MAX10_CLK1_50;
    // Power-on reset por 65536 clocks (~1,31 ms).
    reg [16:0] por=0;
    always @(posedge clk) if(!por[16]) por<=por+1'b1;
    wire rst=!por[16];

    reg [18:0] div10=0;
    reg [6:0] hundredths=0;
    wire tick10ms=(div10==19'd499999);
    wire tick100ms=tick10ms && (hundredths%10==9);
    wire tick1s=tick10ms && (hundredths==99);
    always @(posedge clk) begin
        if(rst) begin div10<=0;hundredths<=0;end
        else if(tick10ms) begin
            div10<=0;
            if(hundredths==99) hundredths<=0;
            else hundredths<=hundredths+1'b1;
        end else div10<=div10+1'b1;
    end

    wire [7:0] rx_byte;
    wire rx_valid;
    uart_rx receive_uart(.clk(clk),.rst(rst),.rx_pin(ARDUINO_IO0),
        .data_out(rx_byte),.data_valid(rx_valid));

    wire pkt_valid;
    wire [7:0] pkt_cmd,pkt_val,pkt_seq;
    wire pkt_extended;
    wire [15:0] pkt_good_count,pkt_bad_count;
    uart_packet decode_packet(.clk(clk),.rst(rst),
        .byte_valid(rx_valid),.byte_in(rx_byte),
        .pkt_valid(pkt_valid),.pkt_cmd(pkt_cmd),.pkt_value(pkt_val),
        .pkt_seq(pkt_seq),.pkt_extended(pkt_extended),
        .good_count(pkt_good_count),.bad_count(pkt_bad_count));

    // Chaves digitais filtradas por 10 ms; modo selecionado pelo celular.
    wire [9:0] sw_stable;
    debounce_switches #(.WIDTH(10)) sw_filter (
        .clk(clk), .rst(rst), .raw(SW), .stable(sw_stable));

    // KEY0/KEY1 ativos em ZERO na DE10-Lite. Um pulso por pressionamento.
    wire key0_pulse, key1_pulse;
    debouncerise db_key0(.clk(clk),.rst(rst),.raw(~KEY0),.pulse(key0_pulse));
    debouncerise db_key1(.clk(clk),.rst(rst),.raw(~KEY1),.pulse(key1_pulse));

    // Selecao de modo e liga/desliga pela interface Web. Nao ha bloqueio local.
    // O celular tem prioridade quando eventos locais e remotos coincidem.
    // Operacao AUTO: simula passagem do tempo nos processos industriais (modos 9..24).
    // MANUAL: congela a dinamica simulada; comandos e sensores fisicos seguem ativos.
    reg auto_mode=1'b1;
    reg [2:0] display_source=0; // 0=modo,1=contador,2=LEDs,3=SW,4=alarme,5=uptime
    reg [15:0] uptime_s=0;
    reg [13:0] uptime_display=0; // 0000..9999, sem modulo combinacional caro
    always @(posedge clk) begin
        if(rst) begin uptime_s<=0;uptime_display<=0;end
        else if(tick1s) begin
            uptime_s<=uptime_s+1'b1;
            uptime_display<=(uptime_display==14'd9999) ? 14'd0 : uptime_display+1'b1;
        end
    end
    // Heartbeat da UART: o ESP32 consulta o estado a cada ~400 ms.
    // Nao desliga as saidas automaticamente: a politica de falha e por modo.
    reg [8:0] heartbeat_age=511;
    always @(posedge clk) begin
        if(rst) heartbeat_age<=511;
        else if(pkt_valid) heartbeat_age<=0;
        else if(tick10ms && heartbeat_age<511) heartbeat_age<=heartbeat_age+1'b1;
    end
    wire uart_online=(heartbeat_age<200); // 2 segundos sem quadro => offline
    reg [7:0] ack_seq=0,ack_result=0;
    reg [15:0] accepted_count=0;
    wire recognized_cmd=(pkt_cmd==8'h01 || pkt_cmd==8'h03 ||
                          (pkt_cmd>=8'h10 && pkt_cmd<=8'h14) ||
                          (pkt_cmd>=8'h21 && pkt_cmd<=8'h25) ||
                          pkt_cmd==8'h30 || pkt_cmd==8'h31 || pkt_cmd==8'hF0);
    wire valid_value=((pkt_cmd!=8'h01 || pkt_val<=11) &&
                      (pkt_cmd!=8'h03 || pkt_val<=1) &&
                      (pkt_cmd!=8'h25 || pkt_val<=5) &&
                      (pkt_cmd!=8'h30 || pkt_val<=1) &&
                      (pkt_cmd!=8'h31 || pkt_val<=1) &&
                      (pkt_cmd!=8'h13 || pkt_val<=2));
    wire cmd_accepted=recognized_cmd && valid_value &&
                       (function_enabled || pkt_cmd==8'h13 || !((pkt_cmd>=8'h10 && pkt_cmd<=8'h14)));
    always @(posedge clk) begin
        if(rst) begin auto_mode<=1;display_source<=0;ack_seq<=0;
            ack_result<=0;accepted_count<=0;end
        else if(pkt_valid) begin
            if(pkt_cmd==8'h30 && pkt_val<=1) auto_mode<=pkt_val[0];
            if(pkt_cmd==8'h25 && pkt_val<=5) display_source<=pkt_val[2:0];
            if(pkt_extended && pkt_cmd!=8'hF0) begin
                ack_seq<=pkt_seq;
                ack_result<=!recognized_cmd ? 8'd1 : (!valid_value ? 8'd2 :
                              (!function_enabled && pkt_cmd!=8'h13 && pkt_cmd>=8'h10 && pkt_cmd<=8'h14 ? 8'd3 : 8'd0));
                if(cmd_accepted) accepted_count<=accepted_count+1'b1;
            end
        end
    end

    reg [1:0] submode=0;
    always @(posedge clk) begin
        if(rst) submode<=0;
        else if(pkt_valid && pkt_cmd==8'h01 && pkt_val<=11) submode<=0;
        else if(pkt_valid && pkt_cmd==8'h13 && pkt_val<=2) submode<=pkt_val[1:0];
    end
    reg [5:0] mode=0;
    reg last_source_web=1'b0;
    reg [9:0] sw_previous=0;
    always @(posedge clk) begin
        if(rst) sw_previous<=0;
        else sw_previous<=sw_stable;
    end
    wire [9:0] sw_delta=sw_stable ^ sw_previous;
    reg [15:0] sw_events=0;
    always @(posedge clk) begin
        if(rst) sw_events<=0;
        else if(|sw_delta) sw_events<=sw_events+1'b1;
    end
    // Aviso opcional para o ESP32 detectar imediatamente um evento local.
    // Fica ativo ate a proxima consulta F0. A consulta periodica continua funcionando.
    reg event_irq=0;
    always @(posedge clk) begin
        if(rst) event_irq<=0;
        else if((|sw_delta) || key0_pulse || key1_pulse) event_irq<=1;
        else if(pkt_valid && pkt_cmd==8'hF0) event_irq<=0;
    end
    assign ARDUINO_IO4=event_irq;
    wire web_application_cmd=pkt_valid &&
        ((pkt_cmd>=8'h10 && pkt_cmd<=8'h14) ||
         (pkt_cmd>=8'h21 && pkt_cmd<=8'h24));
    always @(posedge clk) begin
        if(rst) begin
            mode<=0;
            function_enabled<=1'b1;
            last_source_web<=1'b0;
        end else begin
            if(pkt_valid && pkt_cmd==8'h01 && pkt_val<=11) begin
                mode<=pkt_val[5:0];
                function_enabled<=1'b1;
            end
            if(pkt_valid && pkt_cmd==8'h03 && pkt_val<=1)
                function_enabled<=pkt_val[0];
            if(pkt_valid && ((pkt_cmd==8'h01 && pkt_val<=11) ||
                             (pkt_cmd==8'h03 && pkt_val<=1) ||
                             web_application_cmd))
                last_source_web<=1'b1;
            else if((|sw_delta) || key0_pulse || key1_pulse)
                last_source_web<=1'b0;
        end
    end

    // SW[3:0] = parametro local (0..15), aplicado com KEY1.
    // KEY0 faz a acao principal (no contador/estacionamento simula o sensor).
    function [7:0] param_local;
        input [5:0] m;
        input [3:0] p;
        begin
            case(m)
              6'd0: param_local={4'd0,p};
              6'd1: param_local=8'd1+{4'd0,p};       // Esteira / contador
              6'd2: param_local=8'd30+({4'd0,p}<<2); // Tanque nivel alto
              6'd3: param_local={4'd0,p}*8'd6;       // Motor velocidade
              6'd4: param_local=8'd25+({4'd0,p}*8'd3); // Setpoint PID
              6'd5: param_local=8'd1+({4'd0,p}%8'd3); // Elevador 1..3
              6'd6: param_local=8'd1+{4'd0,p};       // Semaforo
              6'd7: param_local={4'd0,p};            // Sequenciador etapa
              6'd8: param_local={4'd0,p};            // Gerador divisor
              6'd9: param_local=8'd1+{4'd0,p};       // Analisador divisor
              6'd10: param_local={4'd0,p};           // Alarme
              6'd11: param_local={4'd0,p}*8'd10;     // Carga
              default: param_local={4'd0,p};
            endcase
        end
    endfunction

    // Nos modos 2..12, SW0..SW3 selecionam parametro e KEY1 aplica.
    // KEY0 executa acao; no modo 1, SW0..SW9 acionam LEDs diretamente.
    wire local_display=sw_stable[9];
    wire remote_app_cmd=pkt_valid && (pkt_cmd>=8'h10 && pkt_cmd<=8'h14) && pkt_cmd!=8'h13 && function_enabled;
    wire local_set=function_enabled && mode!=0 && !show_counter_sevenseg && key1_pulse && !remote_app_cmd;
    wire local_action=function_enabled && mode!=0 && !show_counter_sevenseg && key0_pulse &&
                      mode!=6'd1 && !remote_app_cmd;
    wire local_sensor=function_enabled && mode!=0 && !show_counter_sevenseg && key0_pulse &&
                      (mode==6'd1) && !remote_app_cmd;
    wire req=remote_app_cmd || local_set || local_action;
    wire [7:0] effective_cmd=remote_app_cmd ? pkt_cmd :
                             (local_set ? 8'h10 : 8'h12);
    wire [7:0] effective_val=remote_app_cmd ? pkt_val :
                             (local_set ? param_local(mode,sw_stable[3:0]) : 8'd1);
    wire sensor_pulse=local_sensor;

    // Programa independente para os 7 segmentos (HEX0..HEX3).
    // SW9=1 nos modos 2..12: KEY1 incrementa, KEY0 zera.
    // Pelo celular: 0x21 definir, 0x22 mostrar/ocultar, 0x23 +1, 0x24 zerar.
    wire [13:0] counter_sevenseg;
    contador_display_independente seg_indep(
        .clk(clk),.rst(rst),.local_show(local_display),
        .local_show_event(sw_delta[9] && mode!=0),.key0_pulse(key0_pulse && mode!=0),
        .key1_pulse(key1_pulse && mode!=0),.web_set(pkt_valid && pkt_cmd==8'h21),
        .web_value(pkt_val),.web_show_set(pkt_valid && pkt_cmd==8'h22),
        .web_show(pkt_val[0]),.web_inc(pkt_valid && pkt_cmd==8'h23),
        .web_clear(pkt_valid && pkt_cmd==8'h24),
        .count(counter_sevenseg),.overlay(show_counter_sevenseg));

    // Contador de acionamentos fisicos, para visualizar eventos na pagina web.
    reg [15:0] key0_events=0;
    always @(posedge clk) begin
        if(rst) key0_events<=0;
        else if(key0_pulse) key0_events<=key0_events+1'b1;
    end

    // A dinamica dos processos e pausavel no modo MANUAL.
    wire process_tick100ms=tick100ms && auto_mode;
    wire process_tick1s=tick1s && auto_mode;
    // 12 aplicativos de alto nivel; submode seleciona variantes relacionadas.
    wire [9:0] l0; wire [15:0] n0; wire [3:0] a0; wire [7:0] f0;
    modo_led u00_led(.clk(clk),.active((function_enabled && mode==6'd0 && submode==2'd0)),.tick100ms(tick100ms),.sw_local(sw_stable),.sw_changed(mode==0?sw_delta:10'd0),.key0_pulse(key0_pulse && function_enabled && mode==0),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l0),.num(n0),.aux(a0),.flags(f0));
    wire [9:0] l1; wire [15:0] n1; wire [3:0] a1; wire [7:0] f1;
    modo_processo #(.APP(9)) u01_esteira(.clk(clk),.active((function_enabled && mode==6'd1 && submode==2'd0)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l1),.num(n1),.aux(a1),.flags(f1));
    wire [9:0] l2; wire [15:0] n2; wire [3:0] a2; wire [7:0] f2;
    modo_contador u02_contador(.clk(clk),.active((function_enabled && mode==6'd1 && submode==2'd1)),.tick100ms(tick100ms),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l2),.num(n2),.aux(a2),.flags(f2));
    wire [9:0] l3; wire [15:0] n3; wire [3:0] a3; wire [7:0] f3;
    modo_processo #(.APP(8)) u03_tanque(.clk(clk),.active((function_enabled && mode==6'd2 && submode==2'd0)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l3),.num(n3),.aux(a3),.flags(f3));
    wire [9:0] l4; wire [15:0] n4; wire [3:0] a4; wire [7:0] f4;
    modo_processo #(.APP(21)) u04_irrigacao(.clk(clk),.active((function_enabled && mode==6'd2 && submode==2'd1)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l4),.num(n4),.aux(a4),.flags(f4));
    wire [9:0] l5; wire [15:0] n5; wire [3:0] a5; wire [7:0] f5;
    modo_processo #(.APP(15)) u05_dosagem(.clk(clk),.active((function_enabled && mode==6'd2 && submode==2'd2)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l5),.num(n5),.aux(a5),.flags(f5));
    wire [9:0] l6; wire [15:0] n6; wire [3:0] a6; wire [7:0] f6;
    modo_processo #(.APP(14)) u06_motor(.clk(clk),.active((function_enabled && mode==6'd3 && submode==2'd0)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l6),.num(n6),.aux(a6),.flags(f6));
    wire [9:0] l7; wire [15:0] n7; wire [3:0] a7; wire [7:0] f7;
    wire dig7;
    modulo_extensao #(.EXT(9)) u07_miniclp(.clk(clk),.rst(rst),.active((function_enabled && mode==6'd3 && submode==2'd1)),.tick10ms(tick10ms),.tick100ms(tick100ms),.tick1s(tick1s),.sw(sw_stable),.key0(key0_pulse),.key1(key1_pulse),.uart_online(uart_online),.rx_good(pkt_good_count),.rx_bad(pkt_bad_count),.digital_in(ARDUINO_IO2),.adc_sample(12'd0),.adc_valid(1'b0),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l7),.num(n7),.aux(a7),.flags(f7),.digital_out(dig7));
    wire [9:0] l8; wire [15:0] n8; wire [3:0] a8; wire [7:0] f8;
    modo_processo #(.APP(11)) u08_pid(.clk(clk),.active((function_enabled && mode==6'd4 && submode==2'd0)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l8),.num(n8),.aux(a8),.flags(f8));
    wire [9:0] l9; wire [15:0] n9; wire [3:0] a9; wire [7:0] f9;
    modo_elevador u09_elevador(.clk(clk),.active((function_enabled && mode==6'd5 && submode==2'd0)),.tick1s(tick1s),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l9),.num(n9),.aux(a9),.flags(f9));
    wire [9:0] l10; wire [15:0] n10; wire [3:0] a10; wire [7:0] f10;
    modo_semaforo u10_semaforo(.clk(clk),.active((function_enabled && mode==6'd6 && submode==2'd0)),.tick1s(tick1s),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l10),.num(n10),.aux(a10),.flags(f10));
    wire [9:0] l11; wire [15:0] n11; wire [3:0] a11; wire [7:0] f11;
    modo_processo #(.APP(18)) u11_ferrovia(.clk(clk),.active((function_enabled && mode==6'd6 && submode==2'd1)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l11),.num(n11),.aux(a11),.flags(f11));
    wire [9:0] l12; wire [15:0] n12; wire [3:0] a12; wire [7:0] f12;
    wire dig12;
    modulo_extensao #(.EXT(8)) u12_sequenciador(.clk(clk),.rst(rst),.active((function_enabled && mode==6'd7 && submode==2'd0)),.tick10ms(tick10ms),.tick100ms(tick100ms),.tick1s(tick1s),.sw(sw_stable),.key0(key0_pulse),.key1(key1_pulse),.uart_online(uart_online),.rx_good(pkt_good_count),.rx_bad(pkt_bad_count),.digital_in(ARDUINO_IO2),.adc_sample(12'd0),.adc_valid(1'b0),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l12),.num(n12),.aux(a12),.flags(f12),.digital_out(dig12));
    wire [9:0] l13; wire [15:0] n13; wire [3:0] a13; wire [7:0] f13;
    wire dig13;
    modulo_extensao #(.EXT(7)) u13_editorlut(.clk(clk),.rst(rst),.active((function_enabled && mode==6'd7 && submode==2'd1)),.tick10ms(tick10ms),.tick100ms(tick100ms),.tick1s(tick1s),.sw(sw_stable),.key0(key0_pulse),.key1(key1_pulse),.uart_online(uart_online),.rx_good(pkt_good_count),.rx_bad(pkt_bad_count),.digital_in(ARDUINO_IO2),.adc_sample(12'd0),.adc_valid(1'b0),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l13),.num(n13),.aux(a13),.flags(f13),.digital_out(dig13));
    wire [9:0] l14; wire [15:0] n14; wire [3:0] a14; wire [7:0] f14;
    wire dig14;
    modulo_extensao #(.EXT(4)) u14_gerador(.clk(clk),.rst(rst),.active((function_enabled && mode==6'd8 && submode==2'd0)),.tick10ms(tick10ms),.tick100ms(tick100ms),.tick1s(tick1s),.sw(sw_stable),.key0(key0_pulse),.key1(key1_pulse),.uart_online(uart_online),.rx_good(pkt_good_count),.rx_bad(pkt_bad_count),.digital_in(ARDUINO_IO2),.adc_sample(12'd0),.adc_valid(1'b0),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l14),.num(n14),.aux(a14),.flags(f14),.digital_out(dig14));
    wire [9:0] l15; wire [15:0] n15; wire [3:0] a15; wire [7:0] f15;
    modo_pwm u15_pwm(.clk(clk),.active((function_enabled && mode==6'd8 && submode==2'd1)),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l15),.num(n15),.aux(a15),.flags(f15));
    wire [9:0] l16; wire [15:0] n16; wire [3:0] a16; wire [7:0] f16;
    wire dig16;
    modulo_extensao #(.EXT(3)) u16_analisador(.clk(clk),.rst(rst),.active((function_enabled && mode==6'd9 && submode==2'd0)),.tick10ms(tick10ms),.tick100ms(tick100ms),.tick1s(tick1s),.sw(sw_stable),.key0(key0_pulse),.key1(key1_pulse),.uart_online(uart_online),.rx_good(pkt_good_count),.rx_bad(pkt_bad_count),.digital_in(ARDUINO_IO2),.adc_sample(12'd0),.adc_valid(1'b0),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l16),.num(n16),.aux(a16),.flags(f16),.digital_out(dig16));
    wire [9:0] l17; wire [15:0] n17; wire [3:0] a17; wire [7:0] f17;
    modo_processo #(.APP(12)) u17_alarmes(.clk(clk),.active((function_enabled && mode==6'd10 && submode==2'd0)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l17),.num(n17),.aux(a17),.flags(f17));
    wire [9:0] l18; wire [15:0] n18; wire [3:0] a18; wire [7:0] f18;
    modo_processo #(.APP(22)) u18_redundancia(.clk(clk),.active((function_enabled && mode==6'd10 && submode==2'd1)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l18),.num(n18),.aux(a18),.flags(f18));
    wire [9:0] l19; wire [15:0] n19; wire [3:0] a19; wire [7:0] f19;
    modo_processo #(.APP(17)) u19_energia(.clk(clk),.active((function_enabled && mode==6'd11 && submode==2'd0)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l19),.num(n19),.aux(a19),.flags(f19));
    wire [9:0] l20; wire [15:0] n20; wire [3:0] a20; wire [7:0] f20;
    modo_processo #(.APP(16)) u20_solar(.clk(clk),.active((function_enabled && mode==6'd11 && submode==2'd1)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l20),.num(n20),.aux(a20),.flags(f20));
    wire [9:0] l21; wire [15:0] n21; wire [3:0] a21; wire [7:0] f21;
    modo_processo #(.APP(23)) u21_bateria(.clk(clk),.active((function_enabled && mode==6'd11 && submode==2'd2)),.tick100ms(process_tick100ms),.tick1s(process_tick1s),.sensor_pulse(sensor_pulse),.cmd_valid(req),.cmd(effective_cmd),.val(effective_val),.leds(l21),.num(n21),.aux(a21),.flags(f21));
    assign ARDUINO_IO3=dig14;  // saida digital somente no gerador
    reg [15:0] display_value;
    reg [3:0] display_aux;
    reg [7:0] status_flags;
    always @(*) begin
        LEDR=10'b0;display_value=0;display_aux=0;status_flags=0;
        case(mode)
            6'd0: begin LEDR=l0; display_value=n0; display_aux=a0;status_flags=f0;end
            6'd1: begin
                case(submode)
                    2'd1: begin LEDR=l2;display_value=n2;display_aux=a2;status_flags=f2;end
                    default: begin LEDR=l1;display_value=n1;display_aux=a1;status_flags=f1;end
                endcase
            end
            6'd2: begin
                case(submode)
                    2'd1: begin LEDR=l4;display_value=n4;display_aux=a4;status_flags=f4;end
                    2'd2: begin LEDR=l5;display_value=n5;display_aux=a5;status_flags=f5;end
                    default: begin LEDR=l3;display_value=n3;display_aux=a3;status_flags=f3;end
                endcase
            end
            6'd3: begin
                case(submode)
                    2'd1: begin LEDR=l7;display_value=n7;display_aux=a7;status_flags=f7;end
                    default: begin LEDR=l6;display_value=n6;display_aux=a6;status_flags=f6;end
                endcase
            end
            6'd4: begin LEDR=l8; display_value=n8; display_aux=a8;status_flags=f8;end
            6'd5: begin LEDR=l9; display_value=n9; display_aux=a9;status_flags=f9;end
            6'd6: begin
                case(submode)
                    2'd1: begin LEDR=l11;display_value=n11;display_aux=a11;status_flags=f11;end
                    default: begin LEDR=l10;display_value=n10;display_aux=a10;status_flags=f10;end
                endcase
            end
            6'd7: begin
                case(submode)
                    2'd1: begin LEDR=l13;display_value=n13;display_aux=a13;status_flags=f13;end
                    default: begin LEDR=l12;display_value=n12;display_aux=a12;status_flags=f12;end
                endcase
            end
            6'd8: begin
                case(submode)
                    2'd1: begin LEDR=l15;display_value=n15;display_aux=a15;status_flags=f15;end
                    default: begin LEDR=l14;display_value=n14;display_aux=a14;status_flags=f14;end
                endcase
            end
            6'd9: begin LEDR=l16; display_value=n16; display_aux=a16;status_flags=f16;end
            6'd10: begin
                case(submode)
                    2'd1: begin LEDR=l18;display_value=n18;display_aux=a18;status_flags=f18;end
                    default: begin LEDR=l17;display_value=n17;display_aux=a17;status_flags=f17;end
                endcase
            end
            6'd11: begin
                case(submode)
                    2'd1: begin LEDR=l20;display_value=n20;display_aux=a20;status_flags=f20;end
                    2'd2: begin LEDR=l21;display_value=n21;display_aux=a21;status_flags=f21;end
                    default: begin LEDR=l19;display_value=n19;display_aux=a19;status_flags=f19;end
                endcase
            end
            default: begin LEDR=0;display_value=0;display_aux=0;status_flags=0;end
        endcase
        if(!function_enabled) begin LEDR=0;display_value=0;display_aux=0;status_flags=0;end
    end
    reg [7:0] alarm_code;
    always @(*) begin
        alarm_code=0;
        if(function_enabled) case(mode)
            6'd1: if(submode==0 && status_flags[1]) alarm_code=8'd10;
            6'd2: if(submode==0 && status_flags[3]) alarm_code=8'd8;
            6'd4: if(status_flags[2]) alarm_code=8'd12;
            6'd10: if((submode==0 && status_flags[0]) || (submode==1 && status_flags[3])) alarm_code=8'd13;
            6'd11: if(submode==0 && status_flags[2]) alarm_code=8'd18;
            default: alarm_code=0;
        endcase
    end
    reg [7:0] previous_alarm=0;
    reg alarm_ack=0;
    reg [15:0] alarm_events=0;
    always @(posedge clk) begin
        if(rst) begin previous_alarm<=0;alarm_ack<=0;alarm_events<=0;end
        else begin
            if(alarm_code!=previous_alarm) begin
                previous_alarm<=alarm_code;
                alarm_ack<=0;
                if(alarm_code!=0) alarm_events<=alarm_events+1'b1;
            end else if(pkt_valid && pkt_cmd==8'h31 && pkt_val==1)
                alarm_ack<=1;
        end
    end
    // Contador KEY1 para o diagnostico remoto.
    reg [15:0] key1_events=0;
    always @(posedge clk) begin
        if(rst) key1_events<=0;
        else if(key1_pulse) key1_events<=key1_events+1'b1;
    end
    wire [15:0] bcd;
    // HEX0..3 selecionaveis, sem afetar HEX4..5 (numero da aplicacao).
    reg [13:0] hex_value;
    always @(*) begin
        case(display_source)
            1: hex_value=counter_sevenseg;
            2: hex_value={4'd0,LEDR};
            3: hex_value={4'd0,sw_stable};
            4: hex_value={6'd0,alarm_code};
            5: hex_value=uptime_display;
            default: hex_value=show_counter_sevenseg ? counter_sevenseg : display_value[13:0];
        endcase
    end
    bin_to_bcd4 to_decimal(.binary(hex_value),.bcd(bcd));
    sevenseg h0(.val(bcd[3:0]),.hex(HEX0));
    sevenseg h1(.val(bcd[7:4]),.hex(HEX1));
    sevenseg h2(.val(bcd[11:8]),.hex(HEX2));
    sevenseg h3(.val(bcd[15:12]),.hex(HEX3));
    // HEX5:HEX4 mostram o numero decimal do modo (01..36).
    wire [15:0] mode_bcd;
    bin_to_bcd4 mode_decimal(.binary({9'd0,mode}+14'd1),.bcd(mode_bcd));
    sevenseg h4(.val(mode_bcd[3:0]),.hex(HEX4));
    sevenseg h5(.val(mode_bcd[7:4]),.hex(HEX5));

    // Status v3: 0x5B + 28 bytes + CRC8 (30 bytes). Comandos A6 geram status automatico.
    // 0..12: dados V2; 13 seq ACK;14 resultado;15..16 good;17..18 bad;
    // 19..20 uptime;21 visor;22 auto;23 codigo alarme;24 reconhecido;
    // 25..26 KEY1;27 contagem alarmes (low).
    reg status_pending=0, sending=0;
    reg [4:0] tx_index=0;
    reg [7:0] snap [0:27];
    reg [7:0] tx_data=0;
    reg tx_start=0;
    reg [7:0] crc_status=0;
    wire tx_busy;
    uart_tx send_uart(.clk(clk),.rst(rst),.start(tx_start),
        .data_in(tx_data),.tx_pin(ARDUINO_IO1),.busy(tx_busy));
    function [7:0] crc_step;
       input [7:0] crc,data;
       reg [7:0] c;
       integer k;
       begin
           c=crc ^ data;
           for(k=0;k<8;k=k+1) c=c[7] ? ((c<<1)^8'h07) : (c<<1);
           crc_step=c;
       end
    endfunction
    always @(posedge clk) begin
       tx_start<=0;
       if(rst) begin
           status_pending<=0;sending<=0;tx_index<=0;crc_status<=0;
       end else begin
           if(pkt_valid && (pkt_cmd==8'hF0 || pkt_extended)) status_pending<=1;
           if(!sending && status_pending) begin
               snap[0]<={2'd0,mode};snap[1]<=status_flags;
               snap[2]<=display_value[7:0];snap[3]<=display_value[15:8];
               snap[4]<=sw_stable[7:0];snap[5]<={sw_events[5:0],sw_stable[9:8]};
               snap[6]<={1'd0,submode,sw_events[0],uart_online,function_enabled,show_counter_sevenseg,last_source_web};
               snap[7]<=key0_events[7:0];snap[8]<=key0_events[15:8];
               snap[9]<=counter_sevenseg[7:0];snap[10]<={2'd0,counter_sevenseg[13:8]};
               snap[11]<=LEDR[7:0];snap[12]<={6'd0,LEDR[9:8]};
               snap[13]<=ack_seq;snap[14]<=ack_result;
               snap[15]<=pkt_good_count[7:0];snap[16]<=pkt_good_count[15:8];
               snap[17]<=pkt_bad_count[7:0];snap[18]<=pkt_bad_count[15:8];
               snap[19]<=uptime_s[7:0];snap[20]<=uptime_s[15:8];
               snap[21]<={5'd0,display_source};snap[22]<={7'd0,auto_mode};
               snap[23]<=alarm_code;snap[24]<={7'd0,alarm_ack};
               snap[25]<=key1_events[7:0];snap[26]<=key1_events[15:8];
               snap[27]<=alarm_events[7:0];
               tx_index<=0;crc_status<=crc_step(8'h00,8'h5B);
               status_pending<=0;sending<=1;
           end else if(sending && !tx_busy && !tx_start) begin
               if(tx_index==0) tx_data<=8'h5B;
               else if(tx_index<=28) begin
                   tx_data<=snap[tx_index-1'b1];
                   crc_status<=crc_step(crc_status,snap[tx_index-1'b1]);
               end else tx_data<=crc_status;
               tx_start<=1;
               if(tx_index==29) sending<=0;
               else tx_index<=tx_index+1'b1;
           end
       end
    end


    // Referencia visual: ultimo parametro A aceito pelo controle local/remoto.
    // E um valor comandado; pode ser limitado pelo modulo de aplicacao.
    reg [7:0] vga_target=0;
    always @(posedge clk) begin
        if(rst) vga_target<=0;
        else if(pkt_valid && pkt_cmd==8'h01 && pkt_val<=11) begin
            case(pkt_val)
               2:vga_target<=80;  // Nivel alto inicial
               3:vga_target<=50;  // Velocidade inicial
               4:vga_target<=60;  // Temperatura desejada inicial
               default:vga_target<=0;
            endcase
        end else if(req && effective_cmd==8'h10) vga_target<=effective_val;
    end
    // O monitor usa as MESMAS variaveis selecionadas para LEDs/HEX/status UART.
    vga_dashboard_12 display_vga (
        .clk50(clk),.rst(rst),.tick100ms(tick100ms),
        .mode(mode),.submode(submode),
        .enabled(function_enabled),.uart_online(uart_online),
        .auto_mode(auto_mode),.value(display_value),
        .flags(status_flags),.target(vga_target),
        .alarm_code(alarm_code),.aux(display_aux),
        .leds(LEDR),.switches(sw_stable),.digital_samples(l16),
        .VGA_R(VGA_R),.VGA_G(VGA_G),.VGA_B(VGA_B),
        .VGA_HS(VGA_HS),.VGA_VS(VGA_VS)
    );

endmodule
