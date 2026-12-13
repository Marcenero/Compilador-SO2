module moduloPC (
    input wire clk,
    input wire reset,

    input wire sinalHALT,
    input wire sinalSTALL,
    input wire [31:0] entrada_pc,

    // Controle do sistema operacional
    input wire redirecionar_pc,
    input wire [31:0] endereco_redirecionamento,

    output reg [31:0] pc
);

    wire bloquear_pc;
    wire [31:0] proximo_pc;

    // HALT e STALL só bloqueiam quando
    // não existe redirecionamento.
    assign bloquear_pc =
        (sinalHALT || sinalSTALL) &&
        !redirecionar_pc;

    // Toda seleção do próximo PC ocorre
    // no caminho combinacional de dados.
    assign proximo_pc =
        redirecionar_pc ? endereco_redirecionamento :
        bloquear_pc    ? pc :
                         entrada_pc;

    // Registrador do PC
    always @(posedge clk or negedge reset) begin
        if (!reset)
            pc <= 32'd0;
        else
            pc <= proximo_pc;
    end

endmodule