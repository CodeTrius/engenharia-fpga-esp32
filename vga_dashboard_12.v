// Supervisao VGA 640x480 @ 25 MHz (pixel enable derivado de 50 MHz).
// DE10-Lite MAX 10. Somente video: nao altera a logica das 12 aplicacoes.
// Graficos: registros de valores fornecidos pelos modulos da FPGA;
// aplicacoes didaticas simuladas NAO sao sensores reais.
// RGB 4:4:4 + HS/VS ativos em baixo. VGA sem framebuffer externo.
module vga_dashboard_12 (
    input wire clk50, rst, tick100ms,
    input wire [5:0] mode,
    input wire [1:0] submode,
    input wire enabled, uart_online, auto_mode,
    input wire [15:0] value,
    input wire [7:0] flags, target, alarm_code,
    input wire [3:0] aux,
    input wire [9:0] leds, switches, digital_samples,
    output wire [3:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS
);
    // 800 x 525: H 96/48/640/16, V 2/33/480/10.
    // 50 MHz / 2 => 25 MHz; ~59.524 quadros/s.
    reg pixel_div=0;
    reg [9:0] h=0, v=0;
    always @(posedge clk50) begin
        if (rst) begin h<=0; v<=0; pixel_div<=0; end
        else begin
            pixel_div<=~pixel_div;
            if (pixel_div) begin
                if (h==10'd799) begin
                    h<=0;
                    if (v==10'd524) v<=0;
                    else v<=v+1'b1;
                end else h<=h+1'b1;
            end
        end
    end
    assign VGA_HS=!(h<10'd96);
    assign VGA_VS=!(v<10'd2);
    wire visible=(h>=144 && h<784 && v>=35 && v<515);
    wire [9:0] x=h-10'd144;
    wire [9:0] y=v-10'd35;

    // Valores reais dos modulos internos. Historico com 128 amostras.
    // Reescalas apenas graficas; o VALOR numerico mostra a medida original.
    function [6:0] clamp100;
        input [15:0] val;
        begin clamp100=(val>16'd100)?7'd100:val[6:0]; end
    endfunction
    function [3:0] count10;
        input [9:0] bits;
        integer n;
        begin
            count10=0;
            for(n=0;n<10;n=n+1) count10=count10+bits[n];
        end
    endfunction
    reg [15:0] scaled_raw;
    always @(*) begin
        scaled_raw=value;
        case(mode)
           6'd0: scaled_raw=count10(leds)*16'd10;
           6'd1: scaled_raw=value;                 // Pecas (0..100 no grafico)
           6'd2: scaled_raw=value;                 // Nivel / umidade / dosagem
           6'd3: scaled_raw=value;                 // Velocidade do motor
           6'd4: scaled_raw=value;                 // Temperatura do PID em C
           6'd5: scaled_raw=value*16'd33;         // Andar (1 a 3)
           6'd6: scaled_raw=value;                 // Contagem regressiva
           6'd7: scaled_raw=value*16'd10;         // Etapa atual
           6'd8: scaled_raw=value;                 // Duty / parametro gerador
           6'd9: scaled_raw=count10(digital_samples)*16'd10;
           6'd10: scaled_raw=value*16'd12;        // Quantidade de alarmes
           6'd11: begin
               if(submode==0) scaled_raw=value>>4; // Carga energetica
               else if(submode==1) scaled_raw=value>>3; // Potencia FV estimada
               else scaled_raw=value;             // BMS virtual
           end
           default:scaled_raw=value;
        endcase
    end
    wire [6:0] metric=clamp100(scaled_raw);
    wire [6:0] secondary=(mode==6'd4) ? ((aux>=10)?7'd100:({3'd0,aux}*7'd10)) : 7'd0;
    wire [6:0] reference=clamp100({8'd0,target});
    reg [6:0] history [0:127];
    reg [6:0] history2[0:127];
    reg [6:0] write_ptr=0;
    reg [7:0] samples_count=0;
    reg [5:0] previous_mode=63;
    reg [1:0] previous_submode=3;
    always @(posedge clk50) begin
        if (rst) begin
            write_ptr<=0;
            samples_count<=0;
            previous_mode<=63;
            previous_submode<=3;
        end else if (mode!=previous_mode || submode!=previous_submode) begin
            previous_mode<=mode;
            previous_submode<=submode;
            write_ptr<=0;
            samples_count<=0;
        end else if (tick100ms) begin
            history[write_ptr]<=metric;
            history2[write_ptr]<=secondary;
            write_ptr<=write_ptr+1'b1;
            if(samples_count<128) samples_count<=samples_count+1'b1;
        end
    end
    // Grafico de 128 pontos, 2 pixels/mostra; memoria circular.
    wire graph_col=(x>=337 && x<593);
    wire [6:0] col=(x-10'd337)>>1;
    wire [6:0] read_ptr=(samples_count<128)?col:(write_ptr+col);
    wire trace_valid=graph_col && (samples_count==128 || ({1'b0,col}<samples_count));
    wire [6:0] sample1=history[read_ptr];
    wire [6:0] sample2=history2[read_ptr];
    wire trace1=trace_valid && (y>= (10'd300-{3'd0,sample1})) && (y<= (10'd302-{3'd0,sample1}));
    wire trace2=trace_valid && (mode==6'd4) &&
        (y>= (10'd300-{3'd0,sample2})) && (y<= (10'd302-{3'd0,sample2}));
    wire ref_line=(mode==6'd2 || mode==6'd3 || mode==6'd4) &&
        (target<=100) && (x>=337 && x<604) &&
        (y==(10'd301-{3'd0,reference})) && x[2];

    // Texto via fonte bitmap 5x7 ampliada para 10x14.
    function [34:0] font5x7;
        input [7:0] ch;
        begin
            case(ch)
                8'd32:font5x7=35'b00000000000000000000000000000000000;
                8'd48:font5x7=35'b01110100011001110101110011000101110;
                8'd49:font5x7=35'b00100011000010000100001000010001110;
                8'd50:font5x7=35'b01110100010000100010001000100011111;
                8'd51:font5x7=35'b11110000010000101110000010000111110;
                8'd52:font5x7=35'b00010001100101010010111110001000010;
                8'd53:font5x7=35'b11111100001000011110000010000111110;
                8'd54:font5x7=35'b01110100001000011110100011000101110;
                8'd55:font5x7=35'b11111000010001000100010000100001000;
                8'd56:font5x7=35'b01110100011000101110100011000101110;
                8'd57:font5x7=35'b01110100011000101111000010000101110;
                8'd65:font5x7=35'b01110100011000111111100011000110001;
                8'd66:font5x7=35'b11110100011000111110100011000111110;
                8'd67:font5x7=35'b01111100001000010000100001000001111;
                8'd68:font5x7=35'b11110100011000110001100011000111110;
                8'd69:font5x7=35'b11111100001000011110100001000011111;
                8'd70:font5x7=35'b11111100001000011110100001000010000;
                8'd71:font5x7=35'b01111100001000010111100011000101111;
                8'd72:font5x7=35'b10001100011000111111100011000110001;
                8'd73:font5x7=35'b01110001000010000100001000010001110;
                8'd74:font5x7=35'b00001000010000100001100011000101110;
                8'd75:font5x7=35'b10001100101010011000101001001010001;
                8'd76:font5x7=35'b10000100001000010000100001000011111;
                8'd77:font5x7=35'b10001110111010110101100011000110001;
                8'd78:font5x7=35'b10001110011010110011100011000110001;
                8'd79:font5x7=35'b01110100011000110001100011000101110;
                8'd80:font5x7=35'b11110100011000111110100001000010000;
                8'd81:font5x7=35'b01110100011000110001101011001001101;
                8'd82:font5x7=35'b11110100011000111110101001001010001;
                8'd83:font5x7=35'b01111100001000001110000010000111110;
                8'd84:font5x7=35'b11111001000010000100001000010000100;
                8'd85:font5x7=35'b10001100011000110001100011000101110;
                8'd86:font5x7=35'b10001100011000110001100010101000100;
                8'd87:font5x7=35'b10001100011000110101101011010101010;
                8'd88:font5x7=35'b10001100010101000100010101000110001;
                8'd89:font5x7=35'b10001100010101000100001000010000100;
                8'd90:font5x7=35'b11111000010001000100010001000011111;
                8'd58:font5x7=35'b00000001000010000000001000010000000;
                8'd45:font5x7=35'b00000000000000011111000000000000000;
                8'd46:font5x7=35'b00000000000000000000000000110001100;
                8'd47:font5x7=35'b00001000010001000100010001000010000;
                8'd37:font5x7=35'b11001110100010001000101100011000000;
                8'd61:font5x7=35'b00000111110000011111000000000000000;
                8'd43:font5x7=35'b00000001000010011111001000010000000;
                default:font5x7=35'd0;
            endcase
        end
    endfunction

    function [7:0] digit;
        input [3:0] d;
        begin digit=(d<10)?(8'd48+{4'b0,d}):(8'd55+{4'b0,d}); end
    endfunction
    function [7:0] bit_char;
        input b;
        begin bit_char=b?8'd49:8'd48; end
    endfunction
    wire [15:0] value_bcd, mode_bcd;
    bin_to_bcd4 bcd_value(.binary(value[13:0]),.bcd(value_bcd));
    bin_to_bcd4 bcd_mode(.binary({8'd0,mode}+14'd1),.bcd(mode_bcd));
    reg [287:0] title;
    reg [287:0] sub_title;
    always @(*) begin
        title="12 APLICACOES                       ";
        sub_title="SUPERVISAO DO PROCESSO              ";
        case(mode)
          0:begin title="01 ENTRADAS E SAIDAS                "; sub_title="SWITCHES E LEDS                     "; end
          1:begin title="02 ESTEIRA INDUSTRIAL               "; sub_title=(submode==0)?"TRANSPORTE DE PECAS                 ":"CONTADOR DE PECAS                   "; end
          2:begin title="03 CONTROLE DE FLUIDOS              ";
              case(submode)
                0:sub_title="NIVEL DO TANQUE                     ";
                1:sub_title="IRRIGACAO AUTOMATICA                ";
                default:sub_title="DOSAGEM VIRTUAL                     ";
              endcase end
          3:begin title="04 ACIONAMENTO DE MOTOR             "; sub_title=(submode==0)?"VELOCIDADE E SENTIDO                ":"MINI CLP                            "; end
          4:begin title="05 CONTROLE PID                     ";sub_title="TEMPERATURA E AQUECIMENTO           ";end
          5:begin title="06 ELEVADOR                         ";sub_title="TRES ANDARES                        ";end
          6:begin title="07 SINALIZACAO                      ";sub_title=(submode==0)?"SEMAFORO                            ":"PASSAGEM FERROVIARIA                ";end
          7:begin title="08 SEQUENCIADOR                     ";sub_title=(submode==0)?"ETAPAS PROGRAMAVEIS                 ":"EDITOR LOGICO                       ";end
          8:begin title="09 GERADOR DIGITAL                  ";sub_title=(submode==0)?"PULSOS DIGITAIS                     ":"CONTROLE PWM                        ";end
          9:begin title="10 ANALISADOR LOGICO                ";sub_title="AMOSTRAS DIGITAIS D2                ";end
         10:begin title="11 ALARMES E REDUNDANCIA            ";sub_title=(submode==0)?"ALARMES DE PROCESSO                 ":"EQUIPAMENTO RESERVA                 ";end
         11:begin title="12 SISTEMA DE ENERGIA               ";
             case(submode)
                0:sub_title="CONSUMO E DEMANDA                   ";
                1:sub_title="GERACAO FOTOVOLTAICA                ";
                default:sub_title="BATERIA VIRTUAL                     ";
             endcase end
          default:begin title="MODO DESCONHECIDO                   ";sub_title="SEM PROCESSO                        ";end
        endcase
    end
    reg [287:0] line;
    reg [7:0] ch;
    reg [34:0] glyph;
    reg text_pixel;
    integer row, text_y, pos, font_x, font_y;
    always @(*) begin
        line=0;ch=8'd32;glyph=0;text_pixel=0;
        row=-1;text_y=0;pos=0;font_x=0;font_y=0;
        if(y>=22 && y<36) begin row=0;text_y=22;end
        else if(y>=58 && y<72) begin row=1;text_y=58;end
        else if(y>=100 && y<114) begin row=2;text_y=100;end
        else if(y>=150 && y<164) begin row=3;text_y=150;end
        else if(y>=342 && y<356) begin row=4;text_y=342;end
        else if(y>=366 && y<380) begin row=5;text_y=366;end
        else if(y>=446 && y<460) begin row=6;text_y=446;end
        case(row)
          0:line="DE10-LITE  VGA  FPGA + ESP32        ";
          1:line=title;
          2:begin
              line="VALOR: 0000  REF: 000  FLAG: 00     ";
              line[287-8*7  -:8]=digit(value_bcd[15:12]);
              line[287-8*8  -:8]=digit(value_bcd[11:8]);
              line[287-8*9  -:8]=digit(value_bcd[7:4]);
              line[287-8*10 -:8]=digit(value_bcd[3:0]);
              line[287-8*18 -:8]=digit(target/100);
              line[287-8*19 -:8]=digit((target/10)%10);
              line[287-8*20 -:8]=digit(target%10);
              line[287-8*29 -:8]=digit(flags[7:4]);
              line[287-8*30 -:8]=digit(flags[3:0]);
            end
          3:begin line="SINOTICO             TENDENCIA 12S  ";end
          4:begin
               line="SW: 0000000000  LED: 0000000000     ";
               line[287-8*4  -:8]=bit_char(switches[9]);
               line[287-8*5  -:8]=bit_char(switches[8]);
               line[287-8*6  -:8]=bit_char(switches[7]);
               line[287-8*7  -:8]=bit_char(switches[6]);
               line[287-8*8  -:8]=bit_char(switches[5]);
               line[287-8*9  -:8]=bit_char(switches[4]);
               line[287-8*10 -:8]=bit_char(switches[3]);
               line[287-8*11 -:8]=bit_char(switches[2]);
               line[287-8*12 -:8]=bit_char(switches[1]);
               line[287-8*13 -:8]=bit_char(switches[0]);
               line[287-8*21 -:8]=bit_char(leds[9]);
               line[287-8*22 -:8]=bit_char(leds[8]);
               line[287-8*23 -:8]=bit_char(leds[7]);
               line[287-8*24 -:8]=bit_char(leds[6]);
               line[287-8*25 -:8]=bit_char(leds[5]);
               line[287-8*26 -:8]=bit_char(leds[4]);
               line[287-8*27 -:8]=bit_char(leds[3]);
               line[287-8*28 -:8]=bit_char(leds[2]);
               line[287-8*29 -:8]=bit_char(leds[1]);
               line[287-8*30 -:8]=bit_char(leds[0]);
             end
          5:line=sub_title;
          6:begin
              line="UART: OK   AUTO: 1   ALARME: 00     ";
              line[287-8*6-:8]=uart_online?8'd79:8'd78;
              line[287-8*7-:8]=uart_online?8'd75:8'd79;
              line[287-8*17-:8]=bit_char(auto_mode);
              line[287-8*28-:8]=digit(alarm_code[7:4]);
              line[287-8*29-:8]=digit(alarm_code[3:0]);
            end
          default:line=0;
        endcase
        if(row>=0 && x>=24 && x<600) begin
            pos=(x-24)>>4;
            font_x=((x-24)>>1)&7;
            font_y=(y-text_y)>>1;
            if(pos>=0 && pos<36 && font_x<5 && font_y<7) begin
                ch=line[287-pos*8 -:8];
                glyph=font5x7(ch);
                text_pixel=glyph[(6-font_y)*5 + (4-font_x)];
            end
        end
    end

    reg [7:0] animation=0;
    always @(posedge clk50) begin
        if(rst) animation<=0;
        else if(tick100ms && enabled &&
                ((mode!=6'd1 && mode!=6'd3) || flags[0]))
            animation<=animation+1'b1;
    end
    reg [3:0] rr,gg,bb;
    integer k, seg_x, step_level, tank_top, current_level, wave_w;
    always @(*) begin
        rr=0;gg=0;bb=0;
        seg_x=0;step_level=0;tank_top=0;current_level=0;wave_w=0;
        if(visible) begin
            // Fundo e quadros.
            rr=4'h0;gg=4'h1;bb=4'h2;
            if(y<82) begin rr=4'h0;gg=4'h3;bb=4'h5;end
            if(y>=87 && y<132 && x>=17 && x<624) begin rr=4'h1;gg=4'h2;bb=4'h4;end
            if(y>=173 && y<325 && x>=18 && x<309) begin rr=4'h1;gg=4'h2;bb=4'h3;end
            if(y>=173 && y<325 && x>=319 && x<624) begin rr=4'h1;gg=4'h2;bb=4'h4;end
            if(y>=386 && y<435 && x>=18 && x<624) begin rr=4'h1;gg=4'h3;bb=4'h4;end
            if(!enabled && (y>=173 && y<325)) begin rr=4'h1;gg=4'h1;bb=4'h2;end

            // Grafico: escala vertical 0..100, 128 amostras (12,8s / 100ms).
            if(x>=337 && x<605 && y>=198 && y<=302) begin
                if(y==200 || y==225 || y==250 || y==275 || y==300 ||
                   (x>=337 && x<594 && ((x-337)%32)==0)) begin
                    rr=4'h2;gg=4'h3;bb=4'h5;
                end
                if(ref_line) begin rr=4'hC;gg=4'hA;bb=4'h3;end
                if(trace2) begin rr=4'h5;gg=4'h8;bb=4'hF;end
                if(trace1) begin rr=4'h3;gg=4'hF;bb=4'hB;end
            end

            // Desenho especifico por aplicacao (sinoticos sobre dados reais dos modulos).
            if(enabled && x>=30 && x<298 && y>=181 && y<316) begin
                case(mode)
                0: begin // Switches e LEDs espelhados
                    for(k=0;k<10;k=k+1) begin
                        seg_x=42+k*25;
                        if(x>=seg_x && x<seg_x+19 && y>=201 && y<227) begin
                            if(switches[k]) begin rr=4'h2;gg=4'h9;bb=4'hE;end
                            else begin rr=4'h3;gg=4'h4;bb=4'h5;end
                        end
                        if(x>=seg_x && x<seg_x+19 && y>=262 && y<289) begin
                            if(leds[k]) begin rr=4'h2;gg=4'hF;bb=4'h8;end
                            else begin rr=4'h3;gg=4'h4;bb=4'h5;end
                        end
                    end
                end
                1:begin // Esteira e pecas
                    if(x>=41 && x<291 && y>=271 && y<291) begin rr=4'h3;gg=4'h6;bb=4'h8;end
                    for(k=0;k<3;k=k+1) begin
                        seg_x=43+((animation[5:0]<<2)+k*85);
                        if(x>=seg_x && x<seg_x+24 && y>=246 && y<269) begin
                            rr=4'hF;gg=(k==1)?4'hA:4'h7;bb=4'h2;
                        end
                    end
                    if(x>=45 && x<292 && y>=295 && y<300 && x[3]) begin rr=4'h4;gg=4'hB;bb=4'hF;end
                end
                2:begin // Tanque, irrigacao e dosagem
                    if(x>=120 && x<215 && y>=189 && y<306 && (x<125 || x>210 || y>301)) begin
                        rr=4'h8;gg=4'hC;bb=4'hD;
                    end
                    if(x>=126 && x<210 && y>=301-{3'd0,metric} && y<=301) begin
                        rr=4'h1;gg=4'hB;bb=4'hD;
                    end
                    if(x>=73 && x<121 && y>=207 && y<217) begin rr=4'h6;gg=4'h9;bb=4'hC;end
                    if(x>=65 && x<94 && y>=215 && y<246) begin
                        rr=flags[1]?4'h1:4'h5;gg=flags[1]?4'hD:4'h5;bb=4'h8;
                    end
                    if(x>=210 && x<253 && y>=273 && y<283) begin rr=4'h7;gg=4'hB;bb=4'hC;end
                end
                3:begin // Motor + eixo e setas de rotacao
                    if(x>=93 && x<221 && y>=204 && y<282) begin rr=4'h2;gg=4'h7;bb=4'h9;end
                    if(x>=111 && x<205 && y>=215 && y<272) begin rr=4'h1;gg=4'h3;bb=4'h5;end
                    if((animation[2] && x>=151 && x<163 && y>=220 && y<269) ||
                       (!animation[2] && x>=123 && x<190 && y>=239 && y<252)) begin
                        rr=4'h4;gg=4'hF;bb=4'hA;
                    end
                    if(x>=222 && x<279 && y>=238 && y<249) begin rr=4'hA;gg=4'hA;bb=4'h4;end
                end
                4:begin // Termometro e aquecimento PID
                    if(x>=126 && x<159 && y>=194 && y<299) begin rr=4'h5;gg=4'h8;bb=4'hB;end
                    if(x>=132 && x<153 && y>=292-{3'd0,metric} && y<292) begin rr=4'hF;gg=4'h5;bb=4'h3;end
                    if(x>=170 && x<196 && y>=293-{3'd0,secondary} && y<293) begin rr=4'hA;gg=4'h8;bb=4'hF;end
                    if(x>=118 && x<206 && y==(10'd292-{3'd0,reference})) begin rr=4'hF;gg=4'hC;bb=4'h4;end
                end
                5:begin // Cabine do elevador + tres pavimentos
                    for(k=0;k<3;k=k+1) begin
                        step_level=202+k*43;
                        if(x>=77 && x<250 && y>=step_level && y<step_level+3) begin rr=4'h5;gg=4'h8;bb=4'hB;end
                    end
                    step_level= 282 - (value>=1 && value<=3 ? (value-1)*43 : 0);
                    if(x>=129 && x<199 && y>=step_level-29 && y<step_level) begin
                        rr=4'h1;gg=4'hC;bb=4'hB;
                    end
                end
                6:begin // Semaforo / passagem ferroviaria
                    if(x>=133 && x<178 && y>=195 && y<296) begin rr=4'h3;gg=4'h4;bb=4'h5;end
                    if(x>=141 && x<171 && y>=201 && y<228) begin
                       rr=leds[2]?4'hF:4'h4;gg=4'h1;bb=4'h1;
                    end
                    if(x>=141 && x<171 && y>=232 && y<259) begin
                       rr=leds[1]?4'hF:4'h4;gg=leds[1]?4'hB:4'h2;bb=4'h1;
                    end
                    if(x>=141 && x<171 && y>=264 && y<290) begin
                       rr=4'h1;gg=leds[0]?4'hF:4'h4;bb=4'h2;
                    end
                    if(submode!=0 && x>=194 && x<289 && y>=283 && y<290) begin
                       rr=4'hE;gg=4'h4;bb=4'h2;
                    end
                end
                7:begin // Sequenciador: 4 etapas
                    for(k=0;k<4;k=k+1) begin
                        seg_x=43+k*60;
                        if(x>=seg_x && x<seg_x+47 && y>=225 && y<285) begin
                            if(value[1:0]==k) begin rr=4'h1;gg=4'hD;bb=4'h9;end
                            else begin rr=4'h3;gg=4'h5;bb=4'h7;end
                        end
                    end
                end
                8:begin // Gerador: representacao quadrada / duty grafico
                    wave_w=metric>>1;
                    for(k=0;k<4;k=k+1) begin
                        seg_x=36+k*62;
                        if(x>=seg_x && x<seg_x+wave_w && y>=218 && y<223) begin rr=4'h2;gg=4'hE;bb=4'hC;end
                        if(x>=seg_x+wave_w && x<seg_x+58 && y>=272 && y<277) begin rr=4'h2;gg=4'hE;bb=4'hC;end
                        if((x==seg_x || x==seg_x+wave_w) && y>=221 && y<276) begin rr=4'h2;gg=4'hE;bb=4'hC;end
                    end
                end
                9:begin // Ultimas 10 amostras reais de D2, capturadas pelo analisador
                    for(k=0;k<10;k=k+1) begin
                        seg_x=43+k*25;
                        step_level=digital_samples[9-k]?220:273;
                        if(x>=seg_x && x<seg_x+25 && y>=step_level && y<step_level+4) begin
                            rr=4'h1;gg=4'hF;bb=4'h9;
                        end
                        if(x>=seg_x && x<seg_x+2 && y>=220 && y<277) begin rr=4'h3;gg=4'h8;bb=4'h8;end
                    end
                end
                10:begin // Alarmes e redundancia
                    if(x>=105 && x<211 && y>=211 && y<298 &&
                        ((x-105)+(y-211)>72) && ((211-x)+(y-211)>72)) begin
                        rr=alarm_code!=0?4'hF:4'h6;gg=alarm_code!=0?4'h7:4'h9;bb=4'h2;
                    end
                    if(x>=148 && x<168 && y>=247 && y<273) begin rr=4'h1;gg=4'h1;bb=4'h2;end
                end
                11:begin // Potencia / fotovoltaico / bateria
                    if(x>=73 && x<239 && y>=211 && y<286) begin rr=4'h5;gg=4'h8;bb=4'hB;end
                    if(x>=239 && x<250 && y>=232 && y<266) begin rr=4'h5;gg=4'h8;bb=4'hB;end
                    if(x>=80 && x<231 && y>=218 && y<279 &&
                        x<80+({3'd0,metric}+({3'd0,metric}>>1))) begin
                        rr=4'h2;gg=4'hE;bb=4'h8;
                    end
                    if(submode==1 && x>=80 && x<232 && y[3:0]==4'd0) begin
                        rr=4'h1;gg=4'h5;bb=4'hF;
                    end
                end
                default:begin end
                endcase
            end
            // 10 LEDs de estado na parte inferior (sempre coerentes com a FPGA).
            for(k=0;k<10;k=k+1) begin
                seg_x=40+k*55;
                if(x>=seg_x && x<seg_x+36 && y>=396 && y<420) begin
                    if(leds[k]) begin rr=4'h2;gg=4'hF;bb=4'h7;end
                    else begin rr=4'h3;gg=4'h4;bb=4'h5;end
                end
            end
            // Texto em primeiro plano.
            if(text_pixel) begin rr=4'hF;gg=4'hF;bb=4'hF;end
        end
    end
    assign VGA_R=visible?rr:4'd0;
    assign VGA_G=visible?gg:4'd0;
    assign VGA_B=visible?bb:4'd0;
endmodule
