module carregadorProgramas (
    input wire clk,
    input wire reset_n,
    input wire iniciar,

    // Parâmetros da transferência
    input wire [12:0] origem_hd,
    input wire [10:0] destino_ram,
    input wire [11:0] quantidade,

    // Interface com o HD
    output wire habilita_leitura_hd,
    output wire [12:0] endereco_leitura_hd,
    input wire [31:0] dado_lido_hd,

    // Interface com a RAM de instruções
    output wire habilita_escrita_ram,
    output wire [10:0] endereco_escrita_ram,
    output wire [31:0] dado_escrita_ram,

    // Estado da transferência
    output wire ocupado,
    output wire concluido,
    output wire erro
);

    localparam [2:0]
        ESPERA     = 3'd0,
        LEITURA    = 3'd1,
        ESCRITA    = 3'd2,
        INCREMENTO = 3'd3,
        CONCLUIDO  = 3'd4,
        ERRO       = 3'd5;

    reg [2:0] estado;

    reg [12:0] endereco_hd_atual;
    reg [10:0] endereco_ram_atual;
    reg [11:0] palavras_restantes;

    // Verifica se a transferência cabe nas memórias.
    // Os bits adicionais evitam overflow nas somas.
    wire [13:0] fim_hd =
        {1'b0, origem_hd} + {2'b00, quantidade};

    wire [12:0] fim_ram =
        {2'b00, destino_ram} + {1'b0, quantidade};

    wire pedido_invalido =
        (quantidade == 12'd0) ||
        (fim_hd > 14'd8192) ||
        (fim_ram > 13'd2048);

    // Leitura do HD durante o estado LEITURA.
    assign habilita_leitura_hd = (estado == LEITURA);
    assign endereco_leitura_hd = endereco_hd_atual;

    // Escrita na RAM durante o estado ESCRITA.
    assign habilita_escrita_ram = (estado == ESCRITA);
    assign endereco_escrita_ram = endereco_ram_atual;
    assign dado_escrita_ram = dado_lido_hd;

    assign ocupado =
        (estado == LEITURA) ||
        (estado == ESCRITA) ||
        (estado == INCREMENTO);

    assign concluido = (estado == CONCLUIDO);
    assign erro = (estado == ERRO);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            estado <= ESPERA;
            endereco_hd_atual <= 13'd0;
            endereco_ram_atual <= 11'd0;
            palavras_restantes <= 12'd0;
        end
        else begin
            case (estado)

                ESPERA: begin
                    if (iniciar) begin
                        if (pedido_invalido) begin
                            estado <= ERRO;
                        end
                        else begin
                            endereco_hd_atual <= origem_hd;
                            endereco_ram_atual <= destino_ram;
                            palavras_restantes <= quantidade;
                            estado <= LEITURA;
                        end
                    end
                end

                LEITURA: begin
                    // HD captura o endereço nesta borda.
                    estado <= ESCRITA;
                end

                ESCRITA: begin
                    // RAM grava o dado nesta borda.
                    estado <= INCREMENTO;
                end

                INCREMENTO: begin
                    if (palavras_restantes == 12'd1) begin
                        estado <= CONCLUIDO;
                    end
                    else begin
                        palavras_restantes <=
                            palavras_restantes - 12'd1;

                        endereco_hd_atual <=
                            endereco_hd_atual + 13'd1;

                        endereco_ram_atual <=
                            endereco_ram_atual + 11'd1;

                        estado <= LEITURA;
                    end
                end

                CONCLUIDO: begin
                    estado <= ESPERA;
                end

                ERRO: begin
                    estado <= ESPERA;
                end

                default: begin
                    estado <= ESPERA;
                end

            endcase
        end
    end
endmodule