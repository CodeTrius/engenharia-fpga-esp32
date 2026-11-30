`timescale 1ns/1ps
module tb_review;
reg clk=0, drive_valid=0;reg [7:0] drive_cmd=0,drive_val=0;
wire [9:0] leds;wire tx;
always #10 clk=~clk;
sistema_multifuncional dut(.MAX10_CLK1_50(clk),.ARDUINO_IO0(1'b1),.ARDUINO_IO1(tx),.ARDUINO_IO2(1'b0),.SW(10'd0),.KEY0(1'b1),.KEY1(1'b1),.LEDR(leds));
task cmd(input [7:0] c,v);
begin @(negedge clk);drive_cmd=c;drive_val=v;drive_valid=1;@(negedge clk);drive_valid=0;repeat(4)@(negedge clk);end
endtask
reg [15:0] before_value;
initial begin
 force dut.rst=1;force dut.pkt_valid=drive_valid;force dut.pkt_cmd=drive_cmd;force dut.pkt_val=drive_val;
 force dut.pkt_extended=1;force dut.pkt_seq=8'd7;
 repeat(5)@(negedge clk);force dut.rst=0;repeat(3)@(negedge clk);
 cmd(1,0);cmd(16,255);cmd(17,3);if(leds!==1023)$fatal(1,"Mascara LED");
 cmd(16,0);cmd(17,0);if(leds!==0)$fatal(1,"Apagar LED");
 $display("PASS: FPGA aplica e apaga mascara dos dez LEDs");
 cmd(1,11);cmd(19,1);repeat(10)@(negedge clk);
 if(dut.display_value!==380)$fatal(1,"Potencia FV inicial");
 cmd(18,1);if(dut.display_value!==95)$fatal(1,"Sombra FV");
 $display("BUG INTERFACE/RTL: acao 1 (botao generico Iniciar) no FV aplica sombra e reduz 380 para 95 W");
 cmd(1,4);cmd(19,2);
 if(dut.ack_result!==0 || dut.submode!==2)$fatal(1,"Cenario submodo");
 if(dut.u08_pid.active!==0)$fatal(1,"Submodo deveria desativar modulo neste codigo");
 $display("BUG: submodo 2 aceito no PID embora apenas submodo 0 exista; ACK=0, modulo inativo");
 cmd(1,5);cmd(16,3);cmd(18,0);
 if(dut.u09_elevador.state!==1 || dut.ack_result!==0)$fatal(1,"Pausa elevador");
 force dut.tick1s=1;repeat(2)@(negedge clk);force dut.tick1s=0;
 if(dut.display_value!==2)$fatal(1,"Elevador nao avancou");
 $display("BUG: Pausar recebe ACK=0 mas elevador continua andando (andar 2)");
 cmd(1,11);cmd(19,2);cmd(16,20);
 @(negedge clk);drive_cmd=18;drive_val=2;drive_valid=1;force dut.tick1s=1;
 @(negedge clk);drive_valid=0;force dut.tick1s=0;repeat(3)@(negedge clk);
 if(dut.display_value!==21)$fatal(1,"Nao reproduziu colisao reset BMS");
 $display("BUG: reset BMS no mesmo clock do tick resulta SOC 21 em vez de 65");
 cmd(1,11);cmd(19,1);cmd(16,90);cmd(17,40);
 // Mesma sequencia emitida por routeRecipe ao aplicar receita salva: nao envia submodo.
 cmd(1,11);cmd(3,1);cmd(48,1);cmd(16,90);cmd(17,40);
 if(dut.submode!==0 || dut.display_value!==900)$fatal(1,"Receita FV nao reproduzida");
 $display("BUG: receita de FV aplicada como carga eletrica (submodo 0, 900 W)");
 cmd(1,2);cmd(19,1);
 if(dut.vga_target!==80 || dut.u04_irrigacao.irrigacao.setpoint!==55)$fatal(1,"Referencia VGA");
 $display("BUG: VGA REF=80 apos selecionar irrigacao; setpoint efetivo do processo=55");
 $display("REVISAO RTL CONCLUIDA: cenarios reproduzidos");$finish;
end
initial begin #1000000;$fatal(1,"Timeout");end
endmodule
