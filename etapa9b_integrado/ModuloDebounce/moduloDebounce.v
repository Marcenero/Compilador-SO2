module moduloDebounce #(
    parameter integer COUNT_MAX = 50000  //50 ms em 1 MHz
)(
    input clk,
    input reset,
    input botao_in,
    output reg botao_out
);

reg botao_sync_0;
reg botao_sync_1;
reg [31:0] contador;

//Sincronização do botão ao clock
always @(posedge clk or negedge reset) begin
    if (!reset) begin
        botao_sync_0 <= 1'b1;
        botao_sync_1 <= 1'b1;
    end
    else begin
        botao_sync_0 <= botao_in;
        botao_sync_1 <= botao_sync_0;
    end
end

//Debounce por contador
always @(posedge clk or negedge reset) begin
    if (!reset) begin
        botao_out <= 1'b1;
        contador  <= 32'd0;
    end
    else if (botao_sync_1 == botao_out) begin
        contador <= 32'd0;
    end
    else if (contador >= COUNT_MAX) begin
        botao_out <= botao_sync_1;
        contador  <= 32'd0;
    end
    else begin
        contador <= contador + 1'b1;
    end
end
endmodule