// Fase 6C: salvamento/restauração de contexto com alternância de 2 processos.
// Fase 6B.2 preservada quando TROCAR_PROCESSOS=0.
// Banco de registradores: leitura assíncrona; restauração no negedge.
// Memória de contextos: leitura/escrita no posedge.
module gerenciadorContextos #(
    parameter integer TROCAR_PROCESSOS = 0,
    parameter integer ESCALONAMENTO_EXTERNO = 0,
    parameter [31:0] PC_INICIAL_PROCESSO_0 = 32'd64,
    parameter [31:0] PC_INICIAL_PROCESSO_1 = 32'd128
)(
    input wire clk,
    input wire reset_n,
    input wire configurar,
    input wire processo_inicial_config,
    input wire solicitar_salvamento,
    input wire encerramento_para_troca,
    input wire processo_escolhido_rr,
    input wire solicitar_restauracao,
    input wire retorno_eret_executado,
    input wire [31:0] pc_para_salvar,

    output wire [5:0] indice_banco,
    input wire [31:0] dado_lido_banco,
    output wire habilita_restauracao_banco,
    output wire [31:0] dado_restauracao_banco,

    output wire bloquear_cpu,
    output wire retorno_pronto,
    output wire [31:0] pc_contexto_salvo,
    output wire [31:0] pc_retorno_contexto,
    output wire contexto_valido,
    output wire [3:0] estado_debug,
    output reg processo_atual,
    output reg processo_destino,
    output reg [7:0] trocas_realizadas
);
    localparam [3:0]
        ESPERA                 = 4'd0,
        SALVAR_REGISTRADORES   = 4'd1,
        SALVAR_PC              = 4'd2,
        FINALIZAR_SALVAMENTO   = 4'd3,
        EXECUTAR_TRATADOR      = 4'd4,
        LER_REGISTRADOR        = 4'd5,
        RESTAURAR_REGISTRADOR  = 4'd6,
        RETORNO_PRONTO         = 4'd7,
        FALHA                  = 4'd8,
        INICIALIZAR_REGISTRADOR= 4'd9;

    reg [3:0] estado;
    reg [5:0] indice;
    reg contexto_destino_novo;
    reg inicializando_config;
    wire [31:0] dado_memoria_contexto;

    // Escolha do destino acontece ao decodificar ERET (antes do posedge).
    // Na primeira troca, o processo 1 ainda não possui contexto salvo.
    wire proximo_processo = (ESCALONAMENTO_EXTERNO != 0)
        ? processo_escolhido_rr
        : ((TROCAR_PROCESSOS != 0) ? ~processo_atual : processo_atual);

    wire consultando_destino =
        (estado == EXECUTAR_TRATADOR && solicitar_restauracao) ||
        (estado == LER_REGISTRADOR) ||
        (estado == RESTAURAR_REGISTRADOR) ||
        (estado == INICIALIZAR_REGISTRADOR) ||
        (estado == RETORNO_PRONTO);

    wire id_contexto =
        (estado == EXECUTAR_TRATADOR && solicitar_restauracao)
            ? proximo_processo :
        consultando_destino ? processo_destino : processo_atual;

    wire [31:0] pc_inicial_destino = processo_destino
        ? PC_INICIAL_PROCESSO_1 : PC_INICIAL_PROCESSO_0;

    assign indice_banco = indice;
    assign estado_debug = estado;

    // Impede avanços de PC e efeitos colaterais durante a cópia.
    assign bloquear_cpu =
        (estado == SALVAR_REGISTRADORES) ||
        (estado == SALVAR_PC) ||
        (estado == FINALIZAR_SALVAMENTO) ||
        (estado == LER_REGISTRADOR) ||
        (estado == RESTAURAR_REGISTRADOR) ||
        (estado == INICIALIZAR_REGISTRADOR) ||
        (estado == FALHA);

    assign retorno_pronto = (estado == RETORNO_PRONTO);
    assign habilita_restauracao_banco =
        (estado == RESTAURAR_REGISTRADOR) ||
        (estado == INICIALIZAR_REGISTRADOR);
    assign dado_restauracao_banco = (estado == INICIALIZAR_REGISTRADOR)
        ? 32'd0 : dado_memoria_contexto;

    // Se o contexto ainda não existe, inicializa o banco com zeros
    // e escolhe o PC inicial da região reservada para esse processo.
    assign pc_retorno_contexto = contexto_destino_novo
        ? pc_inicial_destino : pc_contexto_salvo;

    memoriaContextos #(
        .NUM_PROCESSOS(2),
        .NUM_REGISTRADORES(64),
        .LARGURA_DADO(32)
    ) memoria_contextos (
        .clk(clk),
        .reset_n(reset_n),
        .invalidar_todos(configurar),
        .id_processo(id_contexto),
        .iniciar_salvamento(solicitar_salvamento),
        .finalizar_salvamento(estado == FINALIZAR_SALVAMENTO),
        .habilita_escrita_registrador(estado == SALVAR_REGISTRADORES),
        .habilita_leitura_registrador(estado == LER_REGISTRADOR),
        .indice_registrador(indice),
        .dado_registrador_entrada(dado_lido_banco),
        .dado_registrador_saida(dado_memoria_contexto),
        .habilita_escrita_pc(estado == SALVAR_PC),
        .pc_entrada(pc_para_salvar),
        .pc_salvo(pc_contexto_salvo),
        .contexto_valido(contexto_valido)
    );

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            estado <= ESPERA;
            indice <= 6'd0;
            processo_atual <= 1'b0;
            processo_destino <= 1'b0;
            contexto_destino_novo <= 1'b0;
            trocas_realizadas <= 8'd0;
            inicializando_config <= 1'b0;
        end
        else if (configurar) begin
            estado <= INICIALIZAR_REGISTRADOR;
            indice <= 6'd0;
            processo_atual <= processo_inicial_config;
            processo_destino <= processo_inicial_config;
            contexto_destino_novo <= 1'b1;
            inicializando_config <= 1'b1;
            trocas_realizadas <= 8'd0;
        end
        else begin
            case (estado)
                ESPERA: begin
                    if (solicitar_salvamento) begin
                        indice <= 6'd0;
                        estado <= SALVAR_REGISTRADORES;
                    end
                    else if (encerramento_para_troca) begin
                        // Processo finalizado não precisa de novo checkpoint.
                        // Em PC 41, ERET ficará parado até restaurar o próximo.
                        estado <= EXECUTAR_TRATADOR;
                    end
                end

                SALVAR_REGISTRADORES: begin
                    if (indice == 6'd63) begin
                        indice <= 6'd0;
                        estado <= SALVAR_PC;
                    end
                    else
                        indice <= indice + 6'd1;
                end

                SALVAR_PC:
                    estado <= FINALIZAR_SALVAMENTO;

                FINALIZAR_SALVAMENTO:
                    estado <= EXECUTAR_TRATADOR;

                EXECUTAR_TRATADOR: begin
                    if (solicitar_restauracao) begin
                        processo_destino <= proximo_processo;
                        contexto_destino_novo <= !contexto_valido;
                        indice <= 6'd0;
                        if (contexto_valido)
                            estado <= LER_REGISTRADOR;
                        else if (TROCAR_PROCESSOS != 0)
                            estado <= INICIALIZAR_REGISTRADOR;
                        else
                            estado <= FALHA; // Em 6B.2, deveria estar salvo.
                    end
                end

                // Leitura síncrona da RAM de contextos.
                LER_REGISTRADOR:
                    estado <= RESTAURAR_REGISTRADOR;

                // O banco grava no negedge enquanto este estado está ativo.
                RESTAURAR_REGISTRADOR: begin
                    if (indice == 6'd63)
                        estado <= RETORNO_PRONTO;
                    else begin
                        indice <= indice + 6'd1;
                        estado <= LER_REGISTRADOR;
                    end
                end

                // Primeira execução de processo novo: 64 registros zerados.
                INICIALIZAR_REGISTRADOR: begin
                    if (indice == 6'd63) begin
                        if (inicializando_config) begin
                            estado <= ESPERA;
                            inicializando_config <= 1'b0;
                        end else
                            estado <= RETORNO_PRONTO;
                    end
                    else
                        indice <= indice + 6'd1;
                end

                RETORNO_PRONTO: begin
                    if (retorno_eret_executado) begin
                        if (processo_atual != processo_destino)
                            trocas_realizadas <= trocas_realizadas + 8'd1;
                        processo_atual <= processo_destino;
                        estado <= ESPERA;
                    end
                end

                FALHA:
                    estado <= FALHA;

                default:
                    estado <= FALHA;
            endcase
        end
    end
endmodule
