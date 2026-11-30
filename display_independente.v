// Contador decimal independente, visivel em HEX0..HEX3 quando selecionado.
// Comando local so atua se web nao tiver prioridade.
module contador_display_independente(
    input wire clk, input wire rst,
    input wire local_show, input wire local_show_event,
    input wire key0_pulse, input wire key1_pulse,
    input wire web_set, input wire [7:0] web_value,
    input wire web_show_set, input wire web_show,
    input wire web_inc, input wire web_clear,
    output wire [13:0] count, output wire overlay
);
    reg [13:0] count_reg=0;
    reg display_overlay=0;
    assign count=count_reg;
    assign overlay=display_overlay;
    always @(posedge clk) begin
        if(rst) begin count_reg<=0;display_overlay<=0;end
        else begin
            if(local_show_event) display_overlay<=local_show;
            if(web_show_set) display_overlay<=web_show; // Web tem prioridade simultanea
            if(web_clear) count_reg<=0;
            else if(web_set) count_reg<={6'd0,web_value};
            else if(web_inc) begin
                if(count_reg==14'd9999) count_reg<=0;
                else count_reg<=count_reg+1'b1;
            end else if(display_overlay && key0_pulse && !web_show_set) count_reg<=0;
            else if(display_overlay && key1_pulse && !web_show_set) begin
                if(count_reg==14'd9999) count_reg<=0;
                else count_reg<=count_reg+1'b1;
            end
        end
    end
endmodule
