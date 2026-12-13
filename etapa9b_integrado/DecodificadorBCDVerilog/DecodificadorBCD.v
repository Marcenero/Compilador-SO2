module DecodificadorBCD (
    input clk,
    input reset,
    input [3:0] numero,
    input atualiza, // Sinal para atualizar display
    output reg [0:6] segmentos
);

// Registro para controle do estado inicial
reg inicializado;

always @(posedge clk or negedge reset) begin
    if (!reset) begin
        // Reset: apaga os segmentos e marca como não inicializado
        segmentos <= 7'b1111111;
        inicializado <= 1'b0;
    end
    else begin
        if (!inicializado) begin
            // Primeira inicialização: mantém apagado
            segmentos <= 7'b1111111;
            inicializado <= 1'b1;
        end
        else if (atualiza) begin
            // Atualiza apenas quando o sinal 'atualiza' está ativo
            case (numero)
                4'b0000: segmentos <= 7'b0000001; //0
                4'b0001: segmentos <= 7'b1001111; //1
                4'b0010: segmentos <= 7'b0010010; //2
                4'b0011: segmentos <= 7'b0000110; //3
                4'b0100: segmentos <= 7'b1001100; //4
                4'b0101: segmentos <= 7'b0100100; //5
                4'b0110: segmentos <= 7'b0100000; //6
                4'b0111: segmentos <= 7'b0001111; //7
                4'b1000: segmentos <= 7'b0000000; //8
                4'b1001: segmentos <= 7'b0000100; //9
                default: segmentos <= 7'b1111111; //Apagado
            endcase
        end
    end
end
endmodule