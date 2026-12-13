
module memoriaInstrucoes
#(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 11, // Suporte para até 2048 instruções
    parameter INIT_FILE = "C:/Users/ohnom/OneDrive/Desktop/ProjetoCompiladoresAtualizado/algoritmos/gcdBin.txt"
)
(
    input wire clk,

    // Leitura de instruções pela CPU
    input wire [DATA_WIDTH-1:0] valor_pc,
    output wire [DATA_WIDTH-1:0] instrucao,

    // Escrita de instruções pelo carregador
    input wire habilita_escrita,
    input wire [ADDR_WIDTH-1:0] endereco_escrita,
    input wire [DATA_WIDTH-1:0] dado_escrita
);

    // Quantidade total de posições da memória
    localparam integer PROFUNDIDADE = (1 << ADDR_WIDTH);

    // Memória de instruções
    reg [DATA_WIDTH-1:0] mem [0:PROFUNDIDADE-1];

    // Inicialização opcional por arquivo
    initial begin
        if (INIT_FILE != "")
            $readmemb(INIT_FILE, mem);
    end

    // Escrita síncrona pelo carregador
    always @(posedge clk) begin
        if (habilita_escrita)
            mem[endereco_escrita] <= dado_escrita;
    end

    // Leitura assíncrona pela CPU
    assign instrucao = (valor_pc < PROFUNDIDADE)
        ? mem[valor_pc[ADDR_WIDTH-1:0]]
        : {DATA_WIDTH{1'b0}};
endmodule