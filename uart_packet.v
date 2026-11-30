// Parser retrocompativel: legado A5 CMD VAL XOR e V3 A6 CMD VAL SEQ CRC8.
// CRC-8 polinomio x^8+x^2+x+1 (0x07), init 0, sobre [A6,CMD,VAL,SEQ].
module uart_packet (
 input wire clk, input wire rst, input wire byte_valid, input wire [7:0] byte_in,
 output reg pkt_valid, output reg [7:0] pkt_cmd, output reg [7:0] pkt_value,
 output reg [7:0] pkt_seq, output reg pkt_extended,
 output reg [15:0] good_count=0, output reg [15:0] bad_count=0
);
 reg [2:0] phase=0;
 reg enhanced=0;
 reg [7:0] cmd_buf=0,value_buf=0,seq_buf=0;
 function [7:0] crc_step;
  input [7:0] crc, data;
  reg [7:0] c;
  integer k;
  begin
   c=crc ^ data;
   for(k=0;k<8;k=k+1) c = c[7] ? ((c<<1)^8'h07) : (c<<1);
   crc_step=c;
  end
 endfunction
 wire [7:0] expected_crc=crc_step(crc_step(crc_step(crc_step(8'd0,8'hA6),cmd_buf),value_buf),seq_buf);
 always @(posedge clk) begin
   pkt_valid<=0;
   if(rst) begin
    phase<=0;enhanced<=0;cmd_buf<=0;value_buf<=0;seq_buf<=0;
    pkt_cmd<=0;pkt_value<=0;pkt_seq<=0;pkt_extended<=0;
    good_count<=0;bad_count<=0;
   end else if(byte_valid) begin
     case(phase)
      0: if(byte_in==8'hA5 || byte_in==8'hA6) begin enhanced<=(byte_in==8'hA6);phase<=1;end
      1: begin cmd_buf<=byte_in;phase<=2;end
      2: begin value_buf<=byte_in;phase<=3;end
      3: if(enhanced) begin seq_buf<=byte_in;phase<=4;end
         else begin
          if(byte_in==(cmd_buf^value_buf^8'h5A)) begin
            pkt_cmd<=cmd_buf;pkt_value<=value_buf;pkt_seq<=0;pkt_extended<=0;
            pkt_valid<=1;good_count<=good_count+1'b1;
          end else bad_count<=bad_count+1'b1;
          phase<=0;
         end
      4: begin
         if(byte_in==expected_crc) begin
          pkt_cmd<=cmd_buf;pkt_value<=value_buf;pkt_seq<=seq_buf;pkt_extended<=1;
          pkt_valid<=1;good_count<=good_count+1'b1;
         end else bad_count<=bad_count+1'b1;
         phase<=0;
      end
      default: phase<=0;
     endcase
   end
 end
endmodule
