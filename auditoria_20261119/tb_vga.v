`timescale 1ns/1ps
module tb_vga;
reg clk=0,rst=1;wire [3:0] r,g,b;wire hs,vs;
integer i,visible_count=0,hs_count=0,vs_count=0;
always #10 clk=~clk;
vga_dashboard_12 d(.clk50(clk),.rst(rst),.tick100ms(1'b0),.mode(6'd0),.submode(2'd0),.enabled(1'b1),.uart_online(1'b1),.auto_mode(1'b1),.value(16'd0),.flags(8'd0),.target(8'd0),.alarm_code(8'd13),.aux(4'd0),.leds(10'd0),.switches(10'd0),.digital_samples(10'd0),.VGA_R(r),.VGA_G(g),.VGA_B(b),.VGA_HS(hs),.VGA_VS(vs));
initial begin
 repeat(4)@(negedge clk);rst=0;
 for(i=0;i<840000;i=i+1) begin
  if(d.visible)visible_count=visible_count+1;
  else if({r,g,b}!==0)$fatal(1,"RGB fora area visivel");
  if(!hs)hs_count=hs_count+1;if(!vs)vs_count=vs_count+1;
  if((^{r,g,b,hs,vs})===1'bx)$fatal(1,"Saida indefinida");
  @(negedge clk);
 end
 if(visible_count!=614400 || hs_count!=100800 || vs_count!=3200)$fatal(1,"Contagem VGA");
 if(d.h!==0 || d.v!==0)$fatal(1,"Periodo VGA");
 $display("PASS: quadro 800x525, area 640x480, HS=96 pixels, VS=2 linhas; 25 MHz, 59.524 Hz, blanking preto");
 force d.h=168;force d.v=481;#1;
 $display("TEXTO REAL DO RODAPE: [%s]",d.line);
 if(d.line[287-8*28-:24]!==24'h304430)$fatal(1,"Nao reproduziu deslocamento alarme");
 $display("BUG: codigo de alarme 13 aparece como 0D0 (deslocamento e hexadecimal)");
 $finish;
end
endmodule
