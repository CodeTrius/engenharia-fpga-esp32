// Decimal 0..9999 por double dabble (sintetizavel, sem divisao).
module bin_to_bcd4(input wire [13:0] binary, output reg [15:0] bcd);
    integer i, j;
    always @(*) begin
        bcd=0;
        for (i=13;i>=0;i=i-1) begin
            for(j=0;j<4;j=j+1) begin
                if (bcd[4*j +: 4] >= 5)
                    bcd[4*j +: 4] = bcd[4*j +: 4] + 4'd3;
            end
            bcd = {bcd[14:0], binary[i]};
        end
    end
endmodule

// LEDs dos displays da DE10-Lite sao ativos em nivel baixo: {g,f,e,d,c,b,a}
// hex[0] = segmento a, hex[6] = segmento g.
module sevenseg(input wire [3:0] val, output reg [6:0] hex);
    always @(*) begin
        case(val)
            4'd0: hex=7'b1000000;
            4'd1: hex=7'b1111001;
            4'd2: hex=7'b0100100;
            4'd3: hex=7'b0110000;
            4'd4: hex=7'b0011001;
            4'd5: hex=7'b0010010;
            4'd6: hex=7'b0000010;
            4'd7: hex=7'b1111000;
            4'd8: hex=7'b0000000;
            4'd9: hex=7'b0010000;
            default: hex=7'b1111111; // apaga
        endcase
    end
endmodule
