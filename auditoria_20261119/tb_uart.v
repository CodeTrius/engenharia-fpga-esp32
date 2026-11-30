`timescale 1ns/1ps
module tb_uart;
reg clk=0,rx=1;wire tx;always #10 clk=~clk;
sistema_multifuncional d(.MAX10_CLK1_50(clk),.ARDUINO_IO0(rx),.ARDUINO_IO1(tx),.ARDUINO_IO2(1'b0),.SW(10'd0),.KEY0(1'b1),.KEY1(1'b1));
wire [7:0] out;wire valid;
uart_rx monitor(.clk(clk),.rst(d.rst),.rx_pin(tx),.data_out(out),.data_valid(valid));
reg [7:0] packet[0:29];integer count=0;
always @(posedge clk)if(valid)begin if(count<30)packet[count]=out;count=count+1;end
function [7:0] crc(input [7:0] c0,b);
reg [7:0] c;integer k;begin c=c0^b;for(k=0;k<8;k=k+1)c=c[7]?((c<<1)^7):(c<<1);crc=c;end
endfunction
task byte_out(input [7:0] b);integer k;
begin rx=0;repeat(434)@(negedge clk);for(k=0;k<8;k=k+1)begin rx=b[k];repeat(434)@(negedge clk);end rx=1;repeat(434)@(negedge clk);end
endtask
task command(input [7:0] c,v,seq,input bad);reg [7:0] check;
begin count=0;check=crc(crc(crc(crc(0,8'hA6),c),v),seq);byte_out(8'hA6);byte_out(c);byte_out(v);byte_out(seq);byte_out(check^(bad?1:0));end
endtask
task response(input [7:0] seq,mode,lo,hi);integer k;reg [7:0] check;
begin wait(count==30);@(negedge clk);check=0;for(k=0;k<29;k=k+1)check=crc(check,packet[k]);
if(packet[0]!==8'h5B||packet[29]!==check||packet[14]!==seq||packet[15]!==0||packet[1]!==mode||packet[12]!==lo||packet[13]!==hi)$fatal(1,"Status/CRC/ACK incorreto");end
endtask
initial begin
 repeat(66000)@(negedge clk);
 command(16,255,1,1);repeat(100)@(negedge clk);if(d.pkt_bad_count!==1 || d.LEDR!==0)$fatal(1,"CRC ruim aceito");
 command(16,255,2,0);response(2,0,255,0);
 command(17,3,3,0);response(3,0,255,3);
 command(16,0,4,0);response(4,0,0,3);
 command(17,0,5,0);response(5,0,0,0);
 $display("PASS: UART serial 115200, CRC8 rejeita erro, status 30 bytes e ACK, liga/apaga 10 LEDs");$finish;
end
initial begin #100000000;$fatal(1,"Timeout UART");end
endmodule
