// UART RX 8N1; clock 50 MHz; baud 115200; dois flip-flops de sincronizacao.
module uart_rx #(parameter integer CLKS_PER_BIT = 434) (
    input wire clk, input wire rst, input wire rx_pin,
    output reg [7:0] data_out, output reg data_valid
);
    localparam [1:0] IDLE=0, START=1, DATA=2, STOP=3;
    reg [1:0] state = IDLE;
    reg rx_meta=1'b1, rx_sync=1'b1;
    reg [15:0] timer=0;
    reg [2:0] bit_idx=0;
    reg [7:0] data_shift=0;
    always @(posedge clk) begin
        rx_meta <= rx_pin;
        rx_sync <= rx_meta;
        data_valid <= 1'b0;
        if (rst) begin
            state <= IDLE; timer <= 0; bit_idx <= 0;
            data_shift <= 0; data_out <= 0;
        end else begin
            case (state)
                IDLE: if (!rx_sync) begin
                    timer <= (CLKS_PER_BIT/2) - 1;
                    state <= START;
                end
                START: if (timer != 0) timer <= timer-1'b1;
                       else if (!rx_sync) begin
                           timer <= CLKS_PER_BIT-1;
                           bit_idx <= 0; state <= DATA;
                       end else state <= IDLE;
                DATA: if (timer != 0) timer <= timer-1'b1;
                      else begin
                          data_shift[bit_idx] <= rx_sync;
                          timer <= CLKS_PER_BIT-1;
                          if (bit_idx == 7) state <= STOP;
                          else bit_idx <= bit_idx+1'b1;
                      end
                STOP: if (timer != 0) timer <= timer-1'b1;
                      else begin
                          if (rx_sync) begin
                              data_out <= data_shift;
                              data_valid <= 1'b1;
                          end
                          state <= IDLE;
                      end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
