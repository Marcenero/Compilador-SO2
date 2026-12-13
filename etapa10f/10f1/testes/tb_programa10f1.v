`timescale 1ns/1ns
module tb_programa10f1;
    parameter integer QUANTUM = 512;
    reg clk = 0, reset = 0, botao = 1;
    reg [14:0] switches = 0;
    always #10 clk = ~clk;

    ProcessadorVerilog_Etapa10E #(.QUANTUM(QUANTUM), .LCD_STARTUP(10),
        .LCD_FIRST(3), .LCD_NEXT(3), .LCD_CMD(3), .LCD_CLEAR(3),
        .LCD_SETUP(1), .LCD_PULSE(1), .LCD_HOLD(1)) dut (
        .clk(clk), .reset(reset), .botao(botao), ._switches(switches),
        ._display1(), ._display2(), ._display3(), ._display4(),
        ._display5(), ._display6(), ._display7(), ._display8(),
        .LCD_DATA(), .LCD_RS(), .LCD_RW(), .LCD_EN(), .LCD_ON()
    );

    `define CPU dut.processador
    `define RAM dut.processador.memoriaDeDados
    `define REGS dut.processador.banco_reg.registradores
    wire cpu = `CPU._clk_1MHz;
    wire [5:0] opcode = `CPU.instrucao[31:26];
    wire [31:0] endereco = `CPU.endereco_memoria;
    wire indireto = opcode >= 20 && opcode <= 23;
    wire pilha = indireto && `CPU.instrucao[19:14] == 61;
    wire memoria = opcode >= 18 && opcode <= 23;

    integer id, n, estatico, vetor, tamanho_vetor, sp_inicial, max_commits, max_ciclos;
    integer ciclo = 0, commits = 0, irqs = 0, cargas = 0, terminados = 0;
    integer quantidade_entradas [0:1], cursores [0:1];
    reg [14:0] entradas [0:23];
    reg rodou = 0, retornou_main = 0;
    integer pid, p, k, acesso, base, r;
    integer chamadas [0:1], profundidade [0:1], pico [0:1], piso [0:1];
    integer overflow_alu [0:1], underflow_alu [0:1], restos [0:1];
    reg [255:0] dados [0:1], vetores [0:1], pilhas [0:1];
    reg [31:0] retorno [0:1][0:255];
    reg [63:0] resultado_largo;

    task automatic concluir(input string motivo);
        integer proc, i;
        begin
            for (proc=0; proc<n; proc=proc+1) begin
                $display("PID %0d IN %0d DEPTH %0d CALLS %0d SP_LOW %0d OVER %0d UNDER %0d REM %0d COUNT %0d OUT_OVER %0d",
                    proc, cursores[proc], pico[proc], chamadas[proc], piso[proc], overflow_alu[proc],
                    underflow_alu[proc], restos[proc], `RAM.quantidade_saida[proc], `RAM.overflow_saida[proc]);
                $display("DADOS %0d %064h %064h %064h", proc, dados[proc], vetores[proc], pilhas[proc]);
                for (i=0; i<`RAM.quantidade_saida[proc]; i=i+1)
                    $display("BUFFER %0d %0d %08h", proc, i, `RAM.mem[256+64*proc+i]);
            end
            $display("FIM %s PC %0d COMMITS %0d CICLOS %0d IRQ %0d CARGAS %0d HALTS %0d",
                motivo, `CPU.pc, commits, ciclo, irqs, cargas, terminados);
            $finish;
        end
    endtask

    always @(negedge cpu) begin
        if (`CPU.modo_usuario && !`CPU.aceitar_interrupcao && !`CPU.bloquear_cpu_contexto && memoria) begin
            acesso = `CPU.processo_atual;
            if (`CPU.falha_dados) begin
                $display("LIMITE HARDWARE PC %0d END %08h OP %0d", `CPU.pc, endereco, opcode);
                concluir("ENDERECO_INVALIDO");
            end
            if (`RAM.escrever_cpu || (`CPU._leMem && `CPU.load_ativo)) begin
                if (pilha) begin
                    if (endereco <= estatico) begin
                        $display("LIMITE PILHA PC %0d END %0d OP %0d", `CPU.pc, endereco, opcode);
                        concluir("COLISAO_PILHA");
                    end
                    pilhas[acesso][endereco] = 1;
                    if (endereco < piso[acesso]) piso[acesso] = endereco;
                end else if (indireto && vetor >= 0) begin
                    if (endereco < vetor || endereco >= vetor + tamanho_vetor) begin
                        $display("LIMITE VETOR PC %0d END %0d OP %0d", `CPU.pc, endereco, opcode);
                        concluir("FORA_VETOR");
                    end
                    vetores[acesso][endereco] = 1;
                end else begin
                    dados[acesso][endereco] = 1;
                end
            end
        end
    end

    always @(posedge cpu) begin
        if (`CPU.iniciar_codigo) cargas = cargas + 1;
        if (`CPU.aceitar_interrupcao) irqs = irqs + 1;
        if (rodou) ciclo = ciclo + 1;
        if (`CPU.modo_usuario) begin
            rodou = 1;
            pid = `CPU.processo_atual;
            if (pid >= n || dut.id != id) $fatal(1, "PID ou ID inesperado");
            if (`CPU.fetch_falha) concluir("FETCH_INVALIDO");
            if (opcode > 38 ||
                (opcode == 38 && `CPU.instrucao[25:0] != 4)) concluir("OPCODE_INCOMPATIVEL");
            if (retornou_main && `CPU.pc == 0) concluir("MAIN_REINICIOU");
            if (`CPU.instrucao_concluida) begin
                commits = commits + 1;
                if (`CPU.pc == 0 && `REGS[61] !== sp_inicial)
                    $fatal(1, "SP inicial diferente do binario");
                if (opcode == 33) begin
                    if (profundidade[pid] >= 256) $fatal(1, "Pilha do monitor lotada");
                    retorno[pid][profundidade[pid]] = `CPU.pc + 1;
                    if (`REGS[63] !== `CPU.pc + 1) $fatal(1, "JAL nao gravou PC+1");
                    profundidade[pid] = profundidade[pid]+1;
                    chamadas[pid] = chamadas[pid]+1;
                    if (profundidade[pid]>pico[pid]) pico[pid]=profundidade[pid];
                    if (chamadas[pid] <= 4) begin
                        base = 1536 + 256*pid;
                        $display("JAL PID %0d PC %0d ALVO %0d A0 %0d A1 %0d A2 %0d",
                            pid, `CPU.pc, `CPU.instrucao[25:0], `RAM.mem[base],
                            `RAM.mem[base+1], `RAM.mem[base+2]);
                    end
                end
                if (opcode == 32) begin
                    if (profundidade[pid] == 0) begin
                        $display("JUMPR_MAIN PC %0d ALVO %0d", `CPU.pc, `CPU.valor_reg1);
                        retornou_main = 1;
                        if (`CPU.valor_reg1 != 0) concluir("MAIN_SALTOU_SEM_CHAMADA");
                    end else begin
                        profundidade[pid] = profundidade[pid]-1;
                        if (`CPU.valor_reg1 !== retorno[pid][profundidade[pid]])
                            concluir("RETORNO_INVALIDO");
                    end
                end

                resultado_largo = 0;
                case (opcode)
                    0, 10: resultado_largo = {32'd0,`CPU.ULA_A} + {32'd0,`CPU.ULA_B};
                    2, 12: resultado_largo = {32'd0,`CPU.ULA_A} * {32'd0,`CPU.ULA_B};
                endcase
                if (resultado_largo[63:32] != 0) begin
                    overflow_alu[pid] = overflow_alu[pid]+1;
                    if (overflow_alu[pid] == 1)
                        $display("ALU_OVER PC %0d OP %0d A %0d B %0d EXATO %0d MOD32 %0d",
                            `CPU.pc, opcode, `CPU.ULA_A, `CPU.ULA_B, resultado_largo, `CPU.resultado_ula);
                end
                if ((opcode == 1 || opcode == 11) && `CPU.ULA_A < `CPU.ULA_B) begin
                    underflow_alu[pid] = underflow_alu[pid]+1;
                    if (underflow_alu[pid] == 1)
                        $display("ALU_UNDER PC %0d OP %0d A %0d B %0d MOD32 %0d",
                            `CPU.pc, opcode, `CPU.ULA_A, `CPU.ULA_B, `CPU.resultado_ula);
                end
                if ((opcode == 3 || opcode == 4 || opcode == 13) && `CPU.ULA_B == 0)
                    concluir("DIVISAO_ZERO");
                if (opcode == 4) restos[pid] = restos[pid]+1;
                if (commits >= max_commits) concluir("ORCAMENTO_INSTRUCOES");
            end
            if (`CPU.trap_encerramento) begin
                terminados = terminados + 1;
                $display("ENCERROU PID %0d PC %0d OP %0d SP %0d RET %0d",
                    pid, `CPU.pc, opcode, `REGS[61], `REGS[62]);
                if (cursores[pid] != quantidade_entradas[pid] || profundidade[pid] != 0 ||
                    `REGS[61] !== sp_inicial) concluir("ENCERRAMENTO_INCONSISTENTE");
            end
        end
        if (rodou && !`CPU.modo_usuario && !`CPU.rodada_iniciada && terminados == n) begin
            if (`CPU.pc != 32) $fatal(1, "Vetor final diferente de 32");
            concluir("ENCERROU");
        end
        if (ciclo >= max_ciclos) concluir("ORCAMENTO_CICLOS");
    end

    task automatic confirmar(input integer valor);
        begin
            switches=valor;
            repeat(6) @(negedge cpu);
            #2; botao=0;
            repeat(25) @(negedge cpu);
            #2; botao=1;
            repeat(13) @(negedge cpu);
            #2;
        end
    endtask

    initial begin
        if (!$value$plusargs("id=%d",id) || !$value$plusargs("n=%d",n) ||
            !$value$plusargs("n0=%d",quantidade_entradas[0]) ||
            !$value$plusargs("n1=%d",quantidade_entradas[1]) ||
            !$value$plusargs("estatico=%d",estatico) || !$value$plusargs("vetor=%d",vetor) ||
            !$value$plusargs("tamanho_vetor=%d",tamanho_vetor) ||
            !$value$plusargs("sp=%d",sp_inicial) || !$value$plusargs("max_commits=%d",max_commits) ||
            !$value$plusargs("max_ciclos=%d",max_ciclos)) $fatal(1,"Parametros ausentes");
        $readmemh("entradas.hex", entradas);
        for (p=0; p<2; p=p+1) begin
            cursores[p]=0; chamadas[p]=0; profundidade[p]=0; pico[p]=0; piso[p]=256;
            dados[p]=0; vetores[p]=0; pilhas[p]=0; overflow_alu[p]=0; underflow_alu[p]=0; restos[p]=0;
        end
        #23; reset=0;
        #200; reset=1;
        wait(dut.fase == 1 && `CPU.ehInput);
        confirmar(n);
        for (k=0;k<n;k=k+1) begin
            wait(dut.fase == 2 && `CPU.ehInput && dut.dados[3:0] == k);
            confirmar(id);
        end
        forever begin
            wait(dut.input_usuario);
            r = dut.pid;
            if (cursores[r] >= quantidade_entradas[r]) concluir("INPUT_EXTRA");
            confirmar(entradas[12*r+cursores[r]++]);
        end
    end

    initial begin
        #(64'd500000000);
        concluir("PRAZO_GLOBAL");
    end
endmodule
