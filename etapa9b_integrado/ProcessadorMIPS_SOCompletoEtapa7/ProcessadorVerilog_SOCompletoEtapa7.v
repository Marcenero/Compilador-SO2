// Wrapper de configuração da Etapa 7.
// Não contém lógica funcional: somente fixa os parâmetros do top-level
// original para o cenário de teste da Etapa 6D.3.
module ProcessadorVerilog_SOCompletoEtapa7 (
    input wire clk,
    input wire reset,
    input wire [14:0] _switches,
    input wire botao,
    output wire [6:0] _display1,
    output wire [6:0] _display2,
    output wire [6:0] _display3,
    output wire [6:0] _display4,
    output wire [6:0] _display5,
    output wire [6:0] _display6,
    output wire [6:0] _display7,
    output wire [6:0] _display8
);

    ProcessadorVerilog #(
        .PROGRAMA_BOOT(0),
        .QUANTUM_USUARIO(4),
        .HABILITAR_CONTEXTO(1),
        .HABILITAR_TROCA_PROCESSOS(1),
        .HABILITAR_ROUND_ROBIN(1),
        .HD_INIT_FILE("../HDSimuladoVerilog/hd_etapa6D3_encerramento.mem")
    ) processador (
        .clk(clk),
        .reset(reset),
        ._switches(_switches),
        .botao(botao),
        ._display1(_display1),
        ._display2(_display2),
        ._display3(_display3),
        ._display4(_display4),
        ._display5(_display5),
        ._display6(_display6),
        ._display7(_display7),
        ._display8(_display8)
    );
endmodule
