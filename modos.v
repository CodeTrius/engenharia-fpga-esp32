// Modulos reutilizados da V4. Outros modos removidos do projeto V5.

module modo_led(input wire clk, input wire active, input wire tick100ms,
    input wire [9:0] sw_local, sw_changed,
    input wire key0_pulse,
    input wire cmd_valid, input wire [7:0] cmd, val,
    output reg [9:0] leds, output wire [15:0] num,
    output wire [3:0] aux, output wire [7:0] flags);
    reg [9:0] mask=0;
    reg [1:0] effect=0;
    reg [7:0] speed=3, wait_count=0;
    reg [3:0] pos=0;
    reg flash=0;
    wire [9:0] merged_mask=(mask & ~sw_changed) | (sw_local & sw_changed);
    always @(posedge clk) begin
        if (!active) begin
            mask<=sw_local; effect<=0; speed<=3; wait_count<=0; pos<=0; flash<=0;
        end else begin
            if(key0_pulse) effect<=(effect==2) ? 0 : effect+1'b1;
            if(|sw_changed) begin
                mask<=merged_mask;
                effect<=0; // acao local apresenta estado fixo dos LEDs
            end
            if(cmd_valid) case(cmd)
                8'h10: mask <= {merged_mask[9:8],val};
                8'h11: mask <= {val[1:0],merged_mask[7:0]};
                8'h12: if(val<=2) effect<=val[1:0];
                8'h14: if(val>=1) speed<=val;
                default: ;
            endcase
            if(tick100ms) begin
                if(wait_count+8'd1>=speed) begin
                    wait_count<=0;
                    if(pos==9) pos<=0; else pos<=pos+1'b1;
                    flash<=~flash;
                end else wait_count<=wait_count+1'b1;
            end
        end
    end
    always @(*) begin
        case(effect)
            0: leds=mask;
            1: leds=(10'b1 << pos);
            2: leds=flash ? mask : 10'b0;
            default: leds=0;
        endcase
    end
    assign num={6'd0,mask};
    assign aux={2'b00,effect};
    assign flags={5'd0,effect,1'b1};
endmodule

// Botao deslizante SW0: requer estabilidade de 10 ms; gera um pulso na subida.

module debouncerise(input wire clk, input wire rst, input wire raw,
    output reg pulse);
    reg meta=0, sync=0, stable=0;
    reg [18:0] count=0;
    always @(posedge clk) begin
        meta<=raw; sync<=meta; pulse<=0;
        if(rst) begin stable<=0; count<=0; end
        else if(sync==stable) count<=0;
        else if(count==19'd499999) begin
            stable<=sync; count<=0;
            if(sync) pulse<=1;
        end else count<=count+1'b1;
    end
endmodule

module modo_contador(input wire clk, input wire active, input wire tick100ms,
    input wire sensor_pulse, input wire cmd_valid, input wire [7:0] cmd,val,
    output wire [9:0] leds, output wire [15:0] num,
    output wire [3:0] aux, output wire [7:0] flags);
    reg [13:0] count=0;
    reg [7:0] goal=10;
    reg running=1;
    reg [2:0] pulse_hold=0;
    always @(posedge clk) begin
        if(!active) begin count<=0; goal<=10; running<=1; pulse_hold<=0; end
        else begin
            if(tick100ms && pulse_hold!=0) pulse_hold<=pulse_hold-1'b1;
            if(sensor_pulse && running) begin
                if(count<9999) count<=count+1'b1;
                pulse_hold<=3;
            end
            if(cmd_valid) case(cmd)
                8'h10: if(val!=0) goal<=val;
                8'h12: case(val)
                    0: running<=0;
                    1: running<=1;
                    2: begin count<=0; pulse_hold<=0; end
                    default: ;
                endcase
                default: ;
            endcase
        end
    end
    assign leds={7'd0,(pulse_hold!=0),(count>=goal),running};
    assign num={2'b0,count};
    assign aux=4'd0;
    assign flags={6'd0,(count>=goal),running};
endmodule

module modo_semaforo(input wire clk, input wire active, input wire tick1s,
    input wire cmd_valid, input wire [7:0] cmd,val,
    output wire [9:0] leds, output wire [15:0] num,
    output wire [3:0] aux, output wire [7:0] flags);
    // fase: 0 vermelho, 1 verde, 2 amarelo
    reg [1:0] phase=0;
    reg [7:0] remain=5, red_time=5, green_time=5;
    reg running=1;
    always @(posedge clk) begin
        if(!active) begin phase<=0;remain<=5;red_time<=5;green_time<=5;running<=1;end
        else begin
            if(cmd_valid) case(cmd)
                8'h10: if(val>=1 && val<=99) green_time<=val;
                8'h11: if(val>=1 && val<=99) red_time<=val;
                8'h12: case(val)
                    0: running<=0;
                    1: running<=1;
                    2: begin phase<=0; remain<=red_time; running<=1; end
                    default: ;
                endcase
                default: ;
            endcase
            if(tick1s && running && !(cmd_valid && cmd==8'h12 && val==2)) begin
                if(remain>1) remain<=remain-1'b1;
                else case(phase)
                    0: begin phase<=1; remain<=green_time;end
                    1: begin phase<=2; remain<=2;end
                    default: begin phase<=0; remain<=red_time;end
                endcase
            end
        end
    end
    assign leds={7'd0,(phase==0),(phase==2),(phase==1)};
    assign num={8'd0,remain};
    assign aux={2'b00,phase};
    assign flags={5'd0,phase,running};
endmodule

module modo_pwm(input wire clk, input wire active,
    input wire cmd_valid, input wire [7:0] cmd,val,
    output wire [9:0] leds, output wire [15:0] num,
    output wire [3:0] aux, output wire [7:0] flags);
    reg [15:0] phase=0;
    reg [6:0] duty=50;
    reg running=1;
    wire [15:0] threshold={9'd0,duty} * 16'd500;
    always @(posedge clk) begin
        if(!active) begin phase<=0;duty<=50;running<=1; end
        else begin
            if(phase==49999) phase<=0;
            else phase<=phase+1'b1;
            if(cmd_valid) case(cmd)
                8'h10: if(val<=100) duty<=val[6:0];
                8'h12: case(val)
                    0: running<=0;
                    1: running<=1;
                    2: duty<=50;
                    default: ;
                endcase
                default: ;
            endcase
        end
    end
    assign leds={8'd0,running,(running && (phase<threshold))};
    assign num={9'd0,duty};
    assign aux=4'd0;
    assign flags={7'd0,running};
endmodule

// Fechadura SOMENTE simulada: senha fixa didatica 1234; nao aciona tranca real.

module modo_elevador(input wire clk, input wire active, input wire tick1s,
    input wire cmd_valid, input wire [7:0] cmd,val,
    output wire [9:0] leds, output wire [15:0] num,
    output wire [3:0] aux, output wire [7:0] flags);
    // Andar atual, destino e fila FIFO de ate 3 chamadas.
    // A chamada em andamento nunca e interrompida por outra chamada.
    localparam IDLE=0, MOVING=1, DWELL=2;
    reg [1:0] state=IDLE;
    reg [1:0] floor=1, target=1;
    reg [1:0] q0=0,q1=0,q2=0;
    reg [1:0] qlen=0;
    reg [2:0] queued=0;
    reg step_half=0;
    reg [1:0] dwell=0;
    reg moving_up=0, moving_down=0;
    always @(posedge clk) begin
        if(!active || (cmd_valid && cmd==8'h12 && val==2)) begin
            floor<=1;target<=1;state<=IDLE;
            q0<=0;q1<=0;q2<=0;qlen<=0;queued<=0;
            step_half<=0;dwell<=0;moving_up<=0;moving_down<=0;
        end else begin
            // Desenfileirar tem prioridade (1 ciclo), evitando duplo write em qlen.
            if(state==IDLE && qlen!=0) begin
                target<=q0;
                q0<=q1; q1<=q2; q2<=0;
                qlen<=qlen-1'b1;
                queued[q0-1'b1]<=0;
                step_half<=0;
                if(q0==floor) begin state<=DWELL;dwell<=1;moving_up<=0;moving_down<=0;end
                else begin
                    state<=MOVING;
                    moving_up<=(q0>floor);
                    moving_down<=(q0<floor);
                end
            end else if(cmd_valid && cmd==8'h10 && val>=1 && val<=3 && qlen<3) begin
                if(!queued[val-1'b1] && !(state==MOVING && target==val[1:0])) begin
                    case(qlen)
                        0:q0<=val[1:0];
                        1:q1<=val[1:0];
                        2:q2<=val[1:0];
                        default: ;
                    endcase
                    qlen<=qlen+1'b1;
                    queued[val-1'b1]<=1;
                end
            end
            if(tick1s) begin
                if(state==MOVING) begin
                    if(step_half) begin
                        step_half<=0;
                        if(floor<target) begin
                            floor<=floor+1'b1;
                            if(floor+1'b1==target) begin
                                state<=DWELL;dwell<=1;moving_up<=0;moving_down<=0;
                            end
                        end else if(floor>target) begin
                            floor<=floor-1'b1;
                            if(floor-1'b1==target) begin
                                state<=DWELL;dwell<=1;moving_up<=0;moving_down<=0;
                            end
                        end
                    end else step_half<=1;
                end else if(state==DWELL) begin
                    if(dwell!=0) dwell<=dwell-1'b1;
                    else state<=IDLE;
                end
            end
        end
    end
    assign leds={4'd0,(floor==3),(floor==2),(floor==1),(state==DWELL),moving_down,moving_up};
    assign num={14'd0,floor};
    assign aux={2'd0,target};
    assign flags={5'd0,(state==DWELL),moving_down,moving_up};
endmodule

