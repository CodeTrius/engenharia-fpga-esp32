// Debounce individual por canal: evita que o bouncing de SW9 atrase SW0.
// Dois flip-flops de sincronizacao + 10 ms de estabilidade a 50 MHz.
module debounce_switches #(parameter WIDTH=10)(
    input wire clk, input wire rst, input wire [WIDTH-1:0] raw,
    output wire [WIDTH-1:0] stable
);
    genvar j;
    generate for(j=0;j<WIDTH;j=j+1) begin: each_switch
        reg meta=0, sync=0, debounced=0;
        reg [18:0] timer=0;
        always @(posedge clk) begin
            meta<=raw[j]; sync<=meta;
            if(rst) begin debounced<=0;timer<=0;end
            else if(sync==debounced) timer<=0;
            else if(timer==19'd499999) begin debounced<=sync;timer<=0;end
            else timer<=timer+1'b1;
        end
        assign stable[j]=debounced;
    end endgenerate
endmodule
