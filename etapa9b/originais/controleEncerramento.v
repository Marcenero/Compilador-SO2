// Etapa 6A.3: modo usuário, interrupção de quantum, EPC e retorno ERET.
// Reset ativo baixo (compatibilidade com as Etapas 5B/5C/6A.2b).
module controleEncerramento (
    input wire clk,
    input wire reset,

    // Transição privilegiada do kernel para o usuário
    input wire iniciar_usuario,

    // Instrução em execução
    input wire [5:0] opcode,
    input wire [25:0] imediato26,
    input wire [31:0] pc_atual,
    input wire instrucao_valida,
    input wire stall_instrucao,

    // Etapa 6A.3: temporizador e decodificação de ERET
    input wire interrupcao_pendente,
    input wire sinalERET,

    // 6D: permitir ERET para outro processo após HALT de usuário.
    input wire continuar_apos_encerramento,

    // Estado privilegiado
    output reg modo_usuario,
    output reg [2:0] causa,
    output reg [31:0] epc,
    output reg em_tratador_interrupcao,

    // Pedidos combinacionais atendidos na próxima borda positiva
    output wire aceitar_interrupcao,
    output wire retorno_eret,
    output wire trap_encerramento,
    output wire halt_kernel
);

    localparam [5:0]
        OP_HALT    = 6'b100011,
        OP_SYSCALL = 6'b100110;

    localparam [2:0]
        CAUSA_NENHUMA             = 3'd0,
        CAUSA_INTERRUPCAO_QUANTUM = 3'd1,
        CAUSA_ENCERRAMENTO        = 3'd4;

    wire eh_halt = (opcode == OP_HALT);
    wire eh_syscall_exit =
        (opcode == OP_SYSCALL) && (imediato26 == 26'd4);
    wire evento_encerramento =
        instrucao_valida && !stall_instrucao &&
        (eh_halt || eh_syscall_exit);

    // Ao entrar com IRQ, interrompemos ANTES de executar a instrução
    // que já está apresentada no PC atual. Por isso EPC = pc_atual.
    // Não reconhecer enquanto houver STALL ou fora do modo usuário.
    assign aceitar_interrupcao =
        modo_usuario && interrupcao_pendente &&
        instrucao_valida && !stall_instrucao;

    // IRQ tem prioridade sobre HALT/SYSCALL do usuário no PC atual.
    assign trap_encerramento =
        modo_usuario && evento_encerramento && !aceitar_interrupcao;

    assign halt_kernel =
        !modo_usuario && instrucao_valida && eh_halt;

    // Só o tratador de IRQ em modo kernel pode executar ERET.
    assign retorno_eret =
        !modo_usuario && em_tratador_interrupcao &&
        sinalERET && instrucao_valida && !stall_instrucao;

    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            modo_usuario <= 1'b0;
            causa <= CAUSA_NENHUMA;
            epc <= 32'd0;
            em_tratador_interrupcao <= 1'b0;
        end
        else if (aceitar_interrupcao) begin
            modo_usuario <= 1'b0;
            causa <= CAUSA_INTERRUPCAO_QUANTUM;
            epc <= pc_atual; // próxima instrução ainda NÃO executada
            em_tratador_interrupcao <= 1'b1;
        end
        else if (trap_encerramento) begin
            modo_usuario <= 1'b0;
            causa <= CAUSA_ENCERRAMENTO;
            epc <= pc_atual + 32'd1; // diagnóstico do processo encerrado
            em_tratador_interrupcao <= continuar_apos_encerramento;
        end
        else if (retorno_eret) begin
            modo_usuario <= 1'b1;
            causa <= CAUSA_NENHUMA;
            em_tratador_interrupcao <= 1'b0;
            // EPC permanece armazenado para observação.
        end
        else if (iniciar_usuario) begin
            modo_usuario <= 1'b1;
            em_tratador_interrupcao <= 1'b0;
        end
    end
endmodule