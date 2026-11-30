// UART TX 8N1: pulso start de um clock quando busy==0.
module uart_tx #(parameter integer CLKS_PER_BIT = 434) (
    input wire clk, input wire rst,
    input wire start, input wire [7:0] data_in,
    output reg tx_pin, output reg busy
);
    reg [9:0] frame=10'h3ff;
    reg [3:0] bit_idx=0;
    reg [15:0] timer=0;
    always @(posedge clk) begin
        if (rst) begin
            tx_pin <= 1'b1; busy <= 1'b0;
            frame <= 10'h3ff; bit_idx <= 0; timer <= 0;
        end else if (!busy) begin
            tx_pin <= 1'b1;
            if (start) begin
                frame <= {1'b1, data_in, 1'b0};
                bit_idx <= 0; timer <= CLKS_PER_BIT-1;
                busy <= 1'b1;
                tx_pin <= 1'b0;
            end
        end else if (timer != 0) begin
            timer <= timer-1'b1;
        end else if (bit_idx == 9) begin
            tx_pin <= 1'b1; busy <= 1'b0;
        end else begin
            bit_idx <= bit_idx+1'b1;
            tx_pin <= frame[bit_idx+1'b1];
            timer <= CLKS_PER_BIT-1;
        end
    end
endmodule
