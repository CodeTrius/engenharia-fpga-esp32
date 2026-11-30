// Modos 9 a 24 (indices internos 8..23). Todos sao simulacoes didaticas
// SEM acionamento de carga, rede eletrica, barreira ou equipamentos reais.
// Interface de comandos comum: 0x10 parametro A; 0x11 parametro B;
// 0x12 acao (0 parar, 1 iniciar, 2 reiniciar; excecoes documentadas).
module modo_processo #(parameter APP=8) (
    input wire clk, active, tick100ms, tick1s, sensor_pulse,
    input wire cmd_valid, input wire [7:0] cmd, val,
    output wire [9:0] leds, output wire [15:0] num,
    output wire [3:0] aux, output wire [7:0] flags
);
    wire set_a=cmd_valid && cmd==8'h10;
    wire set_b=cmd_valid && cmd==8'h11;
    wire action=cmd_valid && cmd==8'h12;
    generate
    if(APP==8) begin: tanque
        reg [7:0] level=40, high=80, low=20;
        reg run=1, filling=1, leak=0;
        always @(posedge clk) begin
            if(!active) begin level<=40;high<=80;low<=20;run<=1;filling<=1;leak<=0;end
            else begin
                if(set_a && val>=30 && val<=99) begin high<=val;low<=val-8'd30;end
                if(set_b) leak<=val[0];
                if(action) case(val)
                    0:run<=0;1:run<=1;
                    2:begin level<=40;filling<=1;run<=1;leak<=0;end
                    default:;
                endcase
                if(tick1s && run) begin
                    if(filling) begin
                        if(level>=high) filling<=0;
                        else if(level<99) level<=level+(leak ? 8'd1 : 8'd2);
                    end else if(level<=low) filling<=1;
                    else if(level>=2) level<=level-(leak?8'd2:8'd1);
                end
            end
        end
        assign leds={6'd0,(level>=95),leak,!filling,filling};
        assign num={8'd0,level};assign aux=4'd0;
        assign flags={4'd0,(level>=95),leak,filling,run};
    end else if(APP==9) begin: esteira
        reg [13:0] produced=0;
        reg [7:0] speed=5, elapsed=0;
        reg run=1, jam=0;
        reg [1:0] class_id=0;
        always @(posedge clk) begin
            if(!active) begin produced<=0;speed<=5;elapsed<=0;run<=1;jam<=0;class_id<=0;end
            else begin
                if(set_a && val>=1) speed<=val;
                if(set_b) jam<=val[0];
                if(action) case(val)
                    0:run<=0;1:run<=1;
                    2:begin produced<=0;elapsed<=0;jam<=0;class_id<=0;end
                    default:;
                endcase
                // KEY0 simula sensor fisico, mesmo em esteira automatica.
                if(sensor_pulse && run && !jam && produced<9999) begin
                    produced<=produced+1'b1;
                    if(class_id==2) class_id<=0; else class_id<=class_id+1'b1;
                end
                if(tick100ms && run && !jam) begin
                    if(elapsed>=speed-1'b1) begin
                        elapsed<=0;if(produced<9999) produced<=produced+1'b1;
                        if(class_id==2) class_id<=0;else class_id<=class_id+1'b1;
                    end else elapsed<=elapsed+1'b1;
                end
            end
        end
        assign leds={5'd0,jam,run,(class_id==2),(class_id==1),(class_id==0)};
        assign num={2'd0,produced};assign aux={2'd0,class_id};
        assign flags={6'd0,jam,run};
    end else if(APP==10) begin: estacionamento
        reg [7:0] cars=0, capacity=20;
        reg auto_mode=0;
        reg [2:0] timer=0;
        always @(posedge clk) begin
            if(!active) begin cars<=0;capacity<=20;auto_mode<=0;timer<=0;end
            else begin
                if(set_a) begin
                    if(val==1 && cars<capacity) cars<=cars+1'b1;
                    else if(val==2 && cars>0) cars<=cars-1'b1;
                end
                if(sensor_pulse && cars<capacity) cars<=cars+1'b1;
                if(set_b && val>=1 && val<=99) capacity<=val;
                if(action) case(val)
                    0:auto_mode<=0;1:auto_mode<=1;
                    2:begin cars<=0;auto_mode<=0;timer<=0;end
                    default:;
                endcase
                if(tick1s && auto_mode) begin
                    timer<=timer+1'b1;
                    if(timer==3 && cars<capacity) cars<=cars+1'b1;
                    if(timer==7 && cars>0) cars<=cars-1'b1;
                end
            end
        end
        assign leds={7'd0,(cars>=capacity),auto_mode,(cars<capacity)};
        assign num={8'd0,cars};assign aux=4'd0;
        assign flags={5'd0,(cars>=capacity),(cars==0),auto_mode};
    end else if(APP==11) begin: temperatura_pid
        // Modelo termico + controlador PID inteiro simplificado.
        // temp10 = graus Celsius x10; ambiente 25 C; potencia 0..100%.
        reg signed [15:0] temp10=250, integral=0, prior_err=0;
        reg [7:0] sp=60, heater=0;
        reg run=1, disturb=0;
        wire signed [15:0] error_now=$signed({8'd0,sp})*16'sd10-temp10;
        wire signed [17:0] control_out=(error_now * 18'sd2)/18'sd10+
            (integral/18'sd24)+(error_now-prior_err)/18'sd5;
        wire signed [17:0] plant_delta=($signed({8'd0,heater})*18'sd10-
             (temp10-16'sd250)*18'sd2-(disturb?18'sd170:18'sd0))/18'sd60;
        always @(posedge clk) begin
            if(!active) begin temp10<=250;integral<=0;prior_err<=0;
                sp<=60;heater<=0;run<=1;disturb<=0;end
            else begin
                if(set_a && val>=25 && val<=80) sp<=val;
                if(set_b) disturb<=val[0];
                if(action) case(val)
                    0:run<=0;1:run<=1;
                    2:begin temp10<=250;integral<=0;prior_err<=0;heater<=0;end
                    default:;
                endcase
                if(tick1s && run) begin
                    if(integral+error_now>16'sd600) integral<=600;
                    else if(integral+error_now< -16'sd600) integral<=-600;
                    else integral<=integral+error_now;
                    prior_err<=error_now;
                    if(control_out<=0) heater<=0;
                    else if(control_out>=100) heater<=100;
                    else heater<=control_out[7:0];
                    if(temp10+plant_delta<16'sd0) temp10<=0;
                    else if(temp10+plant_delta>16'sd1000) temp10<=1000;
                    else temp10<=temp10+plant_delta;
                end
            end
        end
        assign leds={6'd0,disturb,(temp10 > ($signed({8'd0,sp})*16'sd10+16'sd50)),(heater>0),run};
        assign num=(temp10[15] ? 16'd0 : temp10/16'sd10);
        assign aux=heater/10;
        assign flags={4'd0,disturb,(temp10 > ($signed({8'd0,sp})*16'sd10+16'sd50)),(heater>0),run};
    end else if(APP==12) begin: alarmes
        reg [7:0] alarm_mask=0;
        reg acknowledged=0;
        wire [3:0] count_alarms=alarm_mask[0]+alarm_mask[1]+alarm_mask[2]+alarm_mask[3]+
                    alarm_mask[4]+alarm_mask[5]+alarm_mask[6]+alarm_mask[7];
        always @(posedge clk) begin
            if(!active) begin alarm_mask<=0;acknowledged<=0;end
            else begin
                if(set_a && val<8) begin alarm_mask[val[2:0]]<=1;acknowledged<=0;end
                if(set_b && val<8) alarm_mask[val[2:0]]<=0;
                if(action) case(val)
                    1:acknowledged<=1;
                    2:begin alarm_mask<=0;acknowledged<=0;end
                    default:;
                endcase
            end
        end
        assign leds={2'd0,alarm_mask};assign num={12'd0,count_alarms};assign aux=4'd0;
        assign flags={6'd0,acknowledged,(alarm_mask!=0)};
    end else if(APP==13) begin: vending
        reg [7:0] credit=0, selected=1, stock=10;
        reg [13:0] sold=0;
        reg dispensed=0, insufficient=0;
        wire [7:0] price=selected+1'b1;
        always @(posedge clk) begin
            if(!active) begin credit<=0;selected<=1;stock<=10;sold<=0;dispensed<=0;insufficient<=0;end
            else begin
                if(set_a && val>=1 && val<=4) selected<=val;
                if(set_b && val>=1 && credit<=250-val) credit<=credit+val;
                if(action) case(val)
                    2:begin credit<=0;selected<=1;stock<=10;sold<=0;dispensed<=0;insufficient<=0;end
                    3:begin
                        dispensed<=0;insufficient<=0;
                        if(stock>0 && credit>=price) begin
                            credit<=credit-price;stock<=stock-1'b1;
                            if(sold<9999) sold<=sold+1'b1;dispensed<=1;
                        end else insufficient<=1;
                    end
                    default:;
                endcase
            end
        end
        assign leds={6'd0,(stock==0),insufficient,dispensed,(credit>=price)};
        assign num={2'd0,sold};assign aux=selected[3:0];
        assign flags={4'd0,(stock==0),insufficient,dispensed,(credit>=price)};
    end else if(APP==14) begin: motor
        reg [7:0] target=50, actual=0;
        reg requested_dir=0, current_dir=0, running=0;
        always @(posedge clk) begin
            if(!active) begin target<=50;actual<=0;requested_dir<=0;current_dir<=0;running<=0;end
            else begin
                if(set_a && val<=100) target<=val;
                if(set_b) requested_dir<=val[0];
                if(action) case(val)
                    0:running<=0;1:running<=1;
                    2:begin actual<=0;target<=50;running<=0;requested_dir<=0;current_dir<=0;end
                    default:;
                endcase
                if(tick100ms && !(action && val==2)) begin
                    if(!running || requested_dir!=current_dir) begin
                        if(actual>0) actual<=actual-1'b1;
                        else current_dir<=requested_dir;
                    end else if(actual<target) actual<=actual+1'b1;
                    else if(actual>target) actual<=actual-1'b1;
                end
            end
        end
        assign leds={6'd0,(actual!=0),current_dir,(requested_dir!=current_dir),running};
        assign num={8'd0,actual};assign aux=4'd0;
        assign flags={4'd0,(actual!=0),current_dir,(requested_dir!=current_dir),running};
    end else if(APP==15) begin: dosagem
        reg [7:0] quantity=0, target=50, flow=5;
        reg running=0, completed=0;
        always @(posedge clk) begin
            if(!active) begin quantity<=0;target<=50;flow<=5;running<=0;completed<=0;end
            else begin
                if(set_a && val>0 && val<=100) target<=val;
                if(set_b && val>0 && val<=20) flow<=val;
                if(action) case(val)
                    0:running<=0;1:begin running<=1;completed<=0;end
                    2:begin quantity<=0;running<=0;completed<=0;end
                    default:;
                endcase
                if(tick1s && running) begin
                    if(quantity+{1'b0,flow}>=target) begin quantity<=target;running<=0;completed<=1;end
                    else quantity<=quantity+flow;
                end
            end
        end
        assign leds={7'd0,completed,running,(quantity>=target)};
        assign num={8'd0,quantity};assign aux=4'd0;
        assign flags={5'd0,completed,(quantity>=target),running};
    end else if(APP==16) begin: solar
        reg [7:0] irradiance=80, temp=30;
        reg shade=0;
        reg [15:0] energy=0;
        wire [15:0] power_w=(irradiance*(temp>25?(8'd100-(temp-25)):8'd100))/20;
        always @(posedge clk) begin
            if(!active) begin irradiance<=80;temp<=30;shade<=0;energy<=0;end
            else begin
                if(set_a && val<=100) irradiance<=val;
                if(set_b && val>=0 && val<=80) temp<=val;
                if(action) case(val)
                    0:shade<=0;1:shade<=1;
                    2:energy<=0;
                    default:;
                endcase
                if(tick1s && !shade && energy<60000) energy<=energy+(power_w/100);
            end
        end
        assign leds={7'd0,shade,(irradiance>=60),(irradiance>0)};
        assign num=shade?(power_w>>2):power_w;
        assign aux=4'd0;
        assign flags={5'd0,shade,(irradiance>=60),(irradiance>0)};
    end else if(APP==17) begin: energia
        reg [7:0] load=80, limit=150;
        reg [13:0] units=0;
        reg on=1;
        wire [15:0] watts={8'd0,load}*16'd10;
        always @(posedge clk) begin
            if(!active) begin load<=80;limit<=150;units<=0;on<=1;end
            else begin
                if(set_a && val<=200) load<=val;
                if(set_b && val>=20 && val<=250) limit<=val;
                if(action) case(val)
                    0:on<=0;1:on<=1;
                    2:begin units<=0;on<=1;end
                    default:;
                endcase
                if(tick1s && on && units<9999) units<=units+1'b1;
            end
        end
        assign leds={7'd0,(on && load>limit),(load>0),on};
        assign num=on?watts:16'd0;assign aux=4'd0;
        assign flags={5'd0,(on && load>limit),(load>0),on};
    end else if(APP==18) begin: ferrovia
        reg [2:0] state=0, timer=0;
        // state: 0 livre, 1 aproximacao, 2 fechando, 3 bloqueada, 4 abrindo.
        always @(posedge clk) begin
            if(!active) begin state<=0;timer<=0;end
            else begin
                if((set_a && val==1) || sensor_pulse) begin
                    if(state==0) begin state<=1;timer<=0;end
                end
                if(action && val==2) begin state<=0;timer<=0;end
                else if(tick1s) begin
                    if(state!=0) begin
                        timer<=timer+1'b1;
                        if(timer>=2) begin
                            timer<=0;
                            if(state==4) state<=0; else state<=state+1'b1;
                        end
                    end
                end
            end
        end
        assign leds={6'd0,(state==4),(state==3),(state==2),(state==1)};
        assign num={13'd0,state};assign aux={1'd0,state};
        assign flags={5'd0,(state==3),(state!=0),(state==2 || state==3)};
    end else if(APP==19) begin: maquina
        reg [2:0] state=0;
        reg [7:0] duration=3,timer=0;
        reg [13:0] completed=0;
        reg run=0,fault=0;
        always @(posedge clk) begin
            if(!active) begin state<=0;duration<=3;timer<=0;completed<=0;run<=0;fault<=0;end
            else begin
                if(set_a && val>=1 && val<=30) duration<=val;
                if(set_b) fault<=val[0];
                if(action) case(val)
                    0:run<=0;1:run<=1;
                    2:begin state<=0;timer<=0;completed<=0;fault<=0;run<=0;end
                    default:;
                endcase
                if(tick1s && run && !fault) begin
                    if(timer>=duration-1'b1) begin
                        timer<=0;
                        if(state==3) begin state<=1;if(completed<9999) completed<=completed+1'b1;end
                        else if(state==0) state<=1;
                        else state<=state+1'b1;
                    end else timer<=timer+1'b1;
                end
            end
        end
        assign leds={5'd0,fault,(state==3),(state==2),(state==1),run};
        assign num={2'd0,completed};assign aux={1'd0,state};
        assign flags={4'd0,fault,(state==3),(state!=0),run};
    end else if(APP==20) begin: vibracao
        reg [7:0] severity=25,limit=70;
        reg [7:0] lfsr=8'hA7;
        wire [7:0] estimate=(severity+(lfsr[3:0]>>1));
        always @(posedge clk) begin
            if(!active) begin severity<=25;limit<=70;lfsr<=8'hA7;end
            else begin
                if(set_a && val<=100) severity<=val;
                if(set_b && val>=10 && val<=100) limit<=val;
                if(tick100ms) lfsr<={lfsr[6:0],lfsr[7]^lfsr[5]^lfsr[4]^lfsr[3]};
            end
        end
        assign leds={7'd0,(estimate>=limit),(estimate>=limit/2),(severity>0)};
        assign num={8'd0,estimate};assign aux=4'd0;
        assign flags={5'd0,(estimate>=limit),(estimate>=limit/2),(severity>0)};
    end else if(APP==21) begin: irrigacao
        reg [7:0] moisture=40,setpoint=55;
        reg rain=0,enable=1,pump=0;
        always @(posedge clk) begin
            if(!active) begin moisture<=40;setpoint<=55;rain<=0;enable<=1;pump<=0;end
            else begin
                if(set_a && val>=20 && val<=85) setpoint<=val;
                if(set_b) rain<=val[0];
                if(action) case(val)
                    0:enable<=0;1:enable<=1;
                    2:begin moisture<=40;pump<=0;enable<=1;rain<=0;end
                    default:;
                endcase
                if(tick1s) begin
                    if(enable && !rain && moisture<setpoint) pump<=1;
                    else if(moisture>=setpoint+5 || rain || !enable) pump<=0;
                    if(rain && moisture<99) moisture<=moisture+2;
                    else if(pump && moisture<99) moisture<=moisture+1'b1;
                    else if(!pump && moisture>0) moisture<=moisture-1'b1;
                end
            end
        end
        assign leds={6'd0,(moisture<20),rain,pump,enable};
        assign num={8'd0,moisture};assign aux=4'd0;
        assign flags={4'd0,(moisture<20),rain,pump,enable};
    end else if(APP==22) begin: redundancia
        reg fail_primary=0,fail_backup=0;
        reg [13:0] transitions=0;
        reg backup_active=0;
        wire need_backup=fail_primary && !fail_backup;
        always @(posedge clk) begin
            if(!active) begin fail_primary<=0;fail_backup<=0;transitions<=0;backup_active<=0;end
            else begin
                if(set_a) fail_primary<=val[0];
                if(set_b) fail_backup<=val[0];
                if(action && val==2) begin fail_primary<=0;fail_backup<=0;transitions<=0;backup_active<=0;end
                else if(tick100ms && backup_active!=need_backup) begin
                    backup_active<=need_backup;
                    if(transitions<9999) transitions<=transitions+1'b1;
                end
            end
        end
        assign leds={5'd0,(fail_primary&&fail_backup),fail_backup,fail_primary,backup_active,(!fail_primary)};
        assign num={2'd0,transitions};assign aux=4'd0;
        assign flags={4'd0,(fail_primary&&fail_backup),fail_backup,fail_primary,backup_active};
    end else if(APP==23) begin: bms
        reg [7:0] soc=65;
        reg charging=1,running=1;
        reg [7:0] current=5;
        always @(posedge clk) begin
            if(!active) begin soc<=65;charging<=1;running<=1;current<=5;end
            else begin
                if(set_a && val<=100) soc<=val;
                if(set_b) charging<=val[0];
                if(action) case(val)
                    0:running<=0;1:running<=1;
                    2:begin soc<=65;running<=1;charging<=1;end
                    default:;
                endcase
                if(tick1s && running) begin
                    if(charging && soc<100) soc<=soc+1'b1;
                    if(!charging && soc>0) soc<=soc-1'b1;
                end
            end
        end
        assign leds={5'd0,(soc<=15),(soc>=95),charging,running,(soc>15)};
        assign num={8'd0,soc};assign aux=4'd0;
        assign flags={4'd0,(soc<=15),(soc>=95),charging,running};
    end
    endgenerate
endmodule
