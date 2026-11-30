// Extensoes 25..36 (EXT 0..11). FPGA MAX 10, 50 MHz.
// Os modos 27/30 (ADC) dependem de IP do fabricante; por padrao valid=0.
// Todos os modos com nomes de processos sao demonstracoes educativas.
module modulo_extensao #(parameter EXT=0) (
    input wire clk, rst, active, tick10ms, tick100ms, tick1s,
    input wire [9:0] sw,
    input wire key0,key1,uart_online,
    input wire [15:0] rx_good,rx_bad,
    input wire digital_in,
    input wire [11:0] adc_sample,
    input wire adc_valid,
    input wire cmd_valid,
    input wire [7:0] cmd,val,
    output wire [9:0] leds,
    output wire [15:0] num,
    output wire [3:0] aux,
    output wire [7:0] flags,
    output wire digital_out
);
    wire set_a=active && cmd_valid && cmd==8'h10;
    wire set_b=active && cmd_valid && cmd==8'h11;
    wire action=active && cmd_valid && cmd==8'h12;
    generate
    if(EXT==0) begin: selftest
        // Autoteste assistido: o operador observa os LEDs e testa KEY/SW.
        // Nao e um teste de LED fisico com realimentacao eletrica.
        reg [3:0] position=0;
        reg running=0;
        reg [15:0] presses=0;
        always @(posedge clk) begin
            if(rst || !active) begin position<=0;running<=0;presses<=0;end
            else begin
                if(key0 || (action&&val==1)) running<=1;
                if(key1 || (action&&val==0)) running<=0;
                if(action&&val==2) begin position<=0;presses<=0;end
                if(key0||key1) presses<=presses+1'b1;
                if(tick100ms&&running) position<=(position==9)?0:position+1'b1;
            end
        end
        assign leds=(10'b1 << position);
        assign num=presses;
        assign aux=position;
        assign flags={6'b0,running,(|sw)};
        assign digital_out=1'b0;
    end else if(EXT==1) begin: watchdog
        // Estado do enlace: 1 quando ha pulsos de consulta do ESP32.
        reg [15:0] interruptions=0;
        reg prev=0;
        always @(posedge clk) begin
            if(rst||!active) begin interruptions<=0;prev<=uart_online;end
            else begin
                prev<=uart_online;
                if(prev && !uart_online) interruptions<=interruptions+1'b1;
                if(action&&val==2) interruptions<=0;
            end
        end
        assign leds={8'd0,!uart_online,uart_online};
        assign num=interruptions;
        assign aux=4'b0;
        assign flags={6'b0,!uart_online,uart_online};
        assign digital_out=0;
    end else if(EXT==2) begin: oscilloscope_adc
        // Captura escalar ADC se um adaptador Intel real for acrescentado.
        // Sem o IP, flags[7]=1 e NAO sao geradas amostras ficticias.
        reg [11:0] latest=0, minv=12'hFFF, maxv=0;
        reg seen=0;
        always @(posedge clk) begin
            if(rst||!active) begin latest<=0;minv<=12'hFFF;maxv<=0;seen<=0;end
            else begin
                if(adc_valid) begin
                    latest<=adc_sample;seen<=1;
                    if(adc_sample<minv)minv<=adc_sample;
                    if(adc_sample>maxv)maxv<=adc_sample;
                end
                if(action&&val==2) begin minv<=12'hFFF;maxv<=0;seen<=0;end
            end
        end
        assign leds={2'b00,latest[11:4]};
        assign num={4'b0,latest};
        assign aux=seen ? 4'h1 : 4'h0;
        assign flags={(!seen),3'd0,seen,3'd0};
        assign digital_out=0;
    end else if(EXT==3) begin: logic_analyzer
        // Entrada digital Arduino D2, 3,3 V. Amostragem 1 MHz (prescaler 50)
        // Armazena ultimas 10 amostras e numero de bordas positivas (16 bits).
        reg [15:0] presc=0,edge_count=0;
        reg [15:0] divisor=50;
        reg sync1=0,sync2=0,last=0;
        reg [9:0] samples=0;
        always @(posedge clk) begin
            sync1<=digital_in;sync2<=sync1;
            if(rst||!active) begin presc<=0;divisor<=50;edge_count<=0;last<=0;samples<=0;end
            else begin
                if(set_a&&val!=0) divisor<={val,5'd0}; // 32 a 8160 ciclos
                if(action&&val==2) begin edge_count<=0;samples<=0;end
                if(presc>=divisor-1'b1) begin
                    presc<=0;
                    samples<={samples[8:0],sync2};
                    if(sync2&&!last) edge_count<=edge_count+1'b1;
                    last<=sync2;
                end else presc<=presc+1'b1;
            end
        end
        assign leds=samples;
        assign num=edge_count;
        assign aux={3'b0,sync2};
        assign flags={7'd0,sync2};
        assign digital_out=0;
    end else if(EXT==4) begin: digital_generator
        // Arduino D3: sinal TTL 3,3V. NUNCA conectar a tensao ou carga externa.
        // Freq aprox: 50MHz/(256*(div+1)), div de 0 a 255.
        reg [7:0] div=48,duty=128,cnt=0,phase=0;
        reg running=0;
        always @(posedge clk) begin
            if(rst||!active) begin div<=48;duty<=128;cnt<=0;phase<=0;running<=0;end
            else begin
                if(set_a) div<=val;
                if(set_b) duty<=val;
                if(action) begin
                    if(val==1) running<=1;
                    if(val==0) running<=0;
                    if(val==2) begin phase<=0;cnt<=0;end
                end
                if(cnt>=div) begin cnt<=0;phase<=phase+1'b1;end
                else cnt<=cnt+1'b1;
            end
        end
        wire pulse=running&&(phase<duty);
        assign digital_out=active&&pulse;
        assign leds={9'd0,pulse};
        assign num={8'd0,div};
        assign aux=phase[7:4];
        assign flags={6'd0,running,pulse};
    end else if(EXT==5) begin: sensor_monitor
        // Usa ADC externo ao RTL apenas quando adc_valid=1; senão mostra
        // o valor das chaves como exercicio de instrumentacao SIMULADA.
        reg [11:0] value=0;
        reg seen=0;
        always @(posedge clk) begin
            if(rst||!active) begin value<=0;seen<=0;end
            else if(adc_valid) begin value<=adc_sample;seen<=1;end
            else if(tick100ms&&!seen) value<={2'b00,sw};
        end
        assign leds=sw;
        assign num={4'd0,value};
        assign aux={3'd0,seen};
        assign flags={(!seen),6'd0,seen};
        assign digital_out=0;
    end else if(EXT==6) begin: trend_source
        // Variavel sintetica conhecida para exercitar trend/CSV no celular.
        reg [7:0] current=0,step=1;
        reg run=1;
        always @(posedge clk) begin
            if(rst||!active) begin current<=0;step<=1;run<=1;end
            else begin
                if(set_a&&val!=0) step<=val;
                if(action) begin
                    if(val==0)run<=0;
                    if(val==1)run<=1;
                    if(val==2)current<=0;
                end
                if(tick100ms&&run)current<=current+step;
            end
        end
        assign leds={2'd0,current};
        assign num={8'd0,current};
        assign aux=4'd0;
        assign flags={7'd0,run};
        assign digital_out=0;
    end else if(EXT==7) begin: logic_editor
        // Tabela verdade programavel (LUT2). Índice = {SW1,SW0}.
        // CMD 0x10 valor 0..15 grava as quatro saidas da tabela.
        reg [3:0] truth=4'b1000; // AND como exemplo
        wire [1:0] inputs=sw[1:0];
        wire result=truth[inputs];
        always @(posedge clk) begin
            if(rst||!active) truth<=4'b1000;
            else if(set_a) truth<=val[3:0];
        end
        assign leds={7'd0,result,sw[1:0]};
        assign num={12'd0,truth};
        assign aux={1'b0,result,inputs};
        assign flags={7'd0,result};
        assign digital_out=0;
    end else if(EXT==8) begin: sequencer
        // 4 etapas configuraveis com CMD10=indice, CMD11=mascara, CMD14=tempo.
        reg [7:0] step0=1,step1=2,step2=4,step3=8;
        reg [1:0] editing=0,position=0;
        reg [7:0] duration=3,elapsed=0;
        reg running=0;
        always @(posedge clk) begin
            if(rst||!active) begin
                step0<=1;step1<=2;step2<=4;step3<=8;editing<=0;position<=0;
                duration<=3;elapsed<=0;running<=0;
            end else begin
                if(set_a) editing<=val[1:0];
                if(set_b) case(editing)
                    0:step0<=val;1:step1<=val;2:step2<=val;3:step3<=val;
                endcase
                if(cmd_valid&&cmd==8'h14&&val!=0)duration<=val;
                if(action) begin
                    if(val==0)running<=0;
                    if(val==1)running<=1;
                    if(val==2)begin position<=0;elapsed<=0;end
                end
                if(tick100ms&&running) begin
                    if(elapsed>=duration-1'b1) begin elapsed<=0;position<=position+1'b1;end
                    else elapsed<=elapsed+1'b1;
                end
            end
        end
        wire [7:0] current=(position==0)?step0:(position==1)?step1:(position==2)?step2:step3;
        assign leds={2'd0,current};
        assign num={14'd0,position};
        assign aux={2'd0,editing};
        assign flags={7'd0,running};
        assign digital_out=0;
    end else if(EXT==9) begin: virtual_plc
        // Pequeno CLP educacional: SW0=liga, SW1=para, SW2=entrada de sensor.
        // Latch de marcha, intertravamento de parada, contagem de sensor.
        reg run=0, prev=0, prev_start=0;
        reg [15:0] parts=0;
        always @(posedge clk) begin
            if(rst||!active) begin run<=0;prev<=0;prev_start<=0;parts<=0;end
            else begin
                prev<=sw[2];prev_start<=sw[0];
                if(sw[1]||(action&&val==0))run<=0;
                else if((sw[0]&&!prev_start)||(action&&val==1))run<=1;
                if(run&&sw[2]&&!prev)parts<=parts+1'b1;
                if(key0||(action&&val==2))parts<=0;
            end
        end
        assign leds={7'd0,sw[2],sw[1],run};
        assign num=parts;
        assign aux=4'd0;
        assign flags={7'd0,run};
        assign digital_out=0;
    end else if(EXT==10) begin: modbus_display
        // Monitor de registrador Modbus opcional; ESP32 atua como gateway RS485.
        // Sem transceptor conectado, a interface informa "RS485 não habilitado".
        reg [7:0] register_value=0,slave_id=1;
        always @(posedge clk) begin
            if(rst||!active) begin register_value<=0;slave_id<=1;end
            else begin
                if(set_a) register_value<=val;
                if(set_b&&val!=0) slave_id<=val;
            end
        end
        assign leds={2'd0,register_value};
        assign num={8'd0,register_value};
        assign aux=slave_id[3:0];
        assign flags=8'h80; // alerta: meio fisico RS485 e opcional
        assign digital_out=0;
    end else begin: recipe_monitor
        // Identificador da receita ativa; persistencia ocorre na NVS do ESP32.
        reg [7:0] current=0,application=0;
        always @(posedge clk) begin
            if(rst||!active) begin current<=0;application<=0;end
            else begin
                if(set_a)current<=val;
                if(set_b)application<=val;
            end
        end
        assign leds={6'd0,current[3:0]};
        assign num={8'd0,current};
        assign aux=application[3:0];
        assign flags=8'h01;
        assign digital_out=0;
    end
    endgenerate
endmodule
