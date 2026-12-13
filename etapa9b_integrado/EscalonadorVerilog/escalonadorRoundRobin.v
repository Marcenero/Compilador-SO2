// Fase 6D.1: Round Robin para exatamente dois processos.
// Não altera a CPU nem armazena registradores: somente gerencia estados.
// PRONTO=0, EXECUTANDO=1, BLOQUEADO=2 (reservado), FINALIZADO=3.
// O processo 0 começa executando; o processo 1 começa pronto.
module escalonadorRoundRobin (
    input wire clk,
    input wire reset_n,
    input wire processo_atual,
    input wire processo_destino,
    input wire confirmar_retorno,
    input wire encerrar_processo,
    input wire configurar,
    input wire [1:0] mascara_config,

    output wire proximo_processo,
    output wire destino_disponivel,
    output wire outro_processo_pronto,
    output wire todos_finalizados,
    output reg [1:0] estado_processo_0,
    output reg [1:0] estado_processo_1
);
    reg [1:0] selecionados;
    localparam [1:0]
        PRONTO      = 2'd0,
        EXECUTANDO  = 2'd1,
        BLOQUEADO   = 2'd2,
        FINALIZADO  = 2'd3;

    wire [1:0] estado_atual = processo_atual
        ? estado_processo_1 : estado_processo_0;
    wire [1:0] estado_outro = processo_atual
        ? estado_processo_0 : estado_processo_1;

    assign outro_processo_pronto = (processo_atual ? selecionados[0] : selecionados[1]) && (estado_outro == PRONTO);
    assign proximo_processo = outro_processo_pronto
        ? ~processo_atual : processo_atual;
    assign destino_disponivel = outro_processo_pronto ||
                                (estado_atual == EXECUTANDO);
    assign todos_finalizados =
        (!selecionados[0] || estado_processo_0 == FINALIZADO) &&
        (!selecionados[1] || estado_processo_1 == FINALIZADO);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            estado_processo_0 <= EXECUTANDO;
            estado_processo_1 <= PRONTO;
            selecionados <= 2'b11;
        end
        else if (configurar) begin
            selecionados <= mascara_config;
            estado_processo_0 <= mascara_config[0] ? EXECUTANDO : PRONTO;
            estado_processo_1 <= mascara_config[1] && !mascara_config[0] ? EXECUTANDO : PRONTO;
        end
        else if (encerrar_processo) begin
            // O processo encerrado não pode voltar a ser escolhido.
            if (!processo_atual)
                estado_processo_0 <= FINALIZADO;
            else
                estado_processo_1 <= FINALIZADO;
        end
        else if (confirmar_retorno) begin
            // Atualização atômica quando o ERET efetivamente acontece.
            if (processo_atual != processo_destino) begin
                if (!processo_atual) begin
                    if (estado_processo_0 == EXECUTANDO)
                        estado_processo_0 <= PRONTO;
                    if (estado_processo_1 == PRONTO)
                        estado_processo_1 <= EXECUTANDO;
                end
                else begin
                    if (estado_processo_1 == EXECUTANDO)
                        estado_processo_1 <= PRONTO;
                    if (estado_processo_0 == PRONTO)
                        estado_processo_0 <= EXECUTANDO;
                end
            end
        end
    end
endmodule
