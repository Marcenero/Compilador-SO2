// Etapa 6B.1: armazenamento isolado de contextos de processos.
// NÃO faz troca de contexto sozinho: exige sequenciador que copie
// todos os registradores e grave o PC antes de finalizar o salvamento.
// Leitura dos registradores é SÍNCRONA para facilitar a inferência de RAM.
module memoriaContextos #(
    parameter integer NUM_PROCESSOS = 2,
    parameter integer NUM_REGISTRADORES = 64,
    parameter integer LARGURA_DADO = 32,
    parameter integer BITS_PROCESSO = (NUM_PROCESSOS <= 1) ? 1 : $clog2(NUM_PROCESSOS),
    parameter integer BITS_REGISTRADOR = (NUM_REGISTRADORES <= 1) ? 1 : $clog2(NUM_REGISTRADORES)
)(
    input wire clk,
    input wire reset_n,
    input wire invalidar_todos,

    input wire [BITS_PROCESSO-1:0] id_processo,
    input wire iniciar_salvamento,
    input wire finalizar_salvamento,

    input wire habilita_escrita_registrador,
    input wire habilita_leitura_registrador,
    input wire [BITS_REGISTRADOR-1:0] indice_registrador,
    input wire [LARGURA_DADO-1:0] dado_registrador_entrada,
    output reg [LARGURA_DADO-1:0] dado_registrador_saida,

    input wire habilita_escrita_pc,
    input wire [31:0] pc_entrada,
    output wire [31:0] pc_salvo,
    output wire contexto_valido
);

    localparam integer NUM_PALAVRAS = NUM_PROCESSOS * NUM_REGISTRADORES;
    localparam integer BITS_ENDERECO = (NUM_PALAVRAS <= 1) ? 1 : $clog2(NUM_PALAVRAS);

    // Não zerar esta matriz no reset: permite inferência de RAM dedicada.
    reg [LARGURA_DADO-1:0] registradores_contexto [0:NUM_PALAVRAS-1];
    reg [31:0] pc_contexto [0:NUM_PROCESSOS-1];

    // Apenas os bits de validade recebem reset.
    reg [NUM_PROCESSOS-1:0] valido;

    wire id_valido = (id_processo < NUM_PROCESSOS);
    wire [BITS_ENDERECO-1:0] endereco_linear =
        (id_processo * NUM_REGISTRADORES) + indice_registrador;

    assign contexto_valido = id_valido && valido[id_processo];
    assign pc_salvo = contexto_valido ? pc_contexto[id_processo] : 32'd0;

    // Escrita/leitura síncrona do conjunto de registradores.
    always @(posedge clk) begin
        if (id_valido) begin
            if (habilita_escrita_registrador)
                registradores_contexto[endereco_linear] <= dado_registrador_entrada;
            if (habilita_leitura_registrador)
                dado_registrador_saida <= contexto_valido
                    ? registradores_contexto[endereco_linear]
                    : {LARGURA_DADO{1'b0}};
        end
        else if (habilita_leitura_registrador) begin
            dado_registrador_saida <= {LARGURA_DADO{1'b0}};
        end
    end

    // PC salvo separadamente. O reset invalida o contexto, não limpa o PC.
    always @(posedge clk) begin
        if (id_valido && habilita_escrita_pc)
            pc_contexto[id_processo] <= pc_entrada;
    end

    // Validade só é atribuída quando o CONTROLADOR afirmar que terminou
    // a cópia integral dos 64 registradores + PC. O módulo não conta
    // automaticamente quantos registradores foram copiados.
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            valido <= {NUM_PROCESSOS{1'b0}};
        else if (invalidar_todos)
            valido <= {NUM_PROCESSOS{1'b0}};
        else if (id_valido) begin
            if (iniciar_salvamento)
                valido[id_processo] <= 1'b0;
            else if (finalizar_salvamento)
                valido[id_processo] <= 1'b1;
        end
    end

endmodule
