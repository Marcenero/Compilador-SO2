`timescale 1ns/1ns
module tb_programa10f3;
    parameter integer QUANTUM = 512;
    reg clk = 0, reset = 0, botao = 1;
    reg [14:0] switches = 0;
    wire [6:0] d1, d2, d3, d4, d5, d6, d7, d8;
    wire [55:0] displays = {d8,d7,d6,d5,d4,d3,d2,d1};
    always #10 clk = ~clk;

    ProcessadorVerilog_Etapa10E #(.QUANTUM(QUANTUM), .LCD_STARTUP(10),
        .LCD_FIRST(3), .LCD_NEXT(3), .LCD_CMD(3), .LCD_CLEAR(3),
        .LCD_SETUP(1), .LCD_PULSE(1), .LCD_HOLD(1)) dut (
        .clk(clk), .reset(reset), .botao(botao), ._switches(switches),
        ._display1(d1), ._display2(d2), ._display3(d3), ._display4(d4),
        ._display5(d5), ._display6(d6), ._display7(d7), ._display8(d8),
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

    integer n, sp_inicial, max_commits, max_ciclos, validar_menu;
    reg [31:0] parametros [0:69];
    integer ids [0:9], estaticos [0:9], bases_vetor [0:9];
    integer op_saida [0:9], pc_falha [0:9], endereco_assinatura [0:9];
    reg [31:0] valor_assinatura [0:9];
    reg encerrou_pid [0:9], contexto_salvo [0:9];
    reg [31:0] contexto [0:9][0:63], contexto_pc [0:9];
    integer destinos, reg_id, contextos_conferidos = 0, retomadas_conferidas = 0;
    integer ciclo = 0, commits = 0, irqs = 0, cargas = 0, terminados = 0;
    integer fisicos = 0, fora_display = 0;
    integer quantidade_entradas [0:9], cursores [0:9];
    reg [14:0] entradas [0:119];
    reg rodou = 0, retornou_main = 0, rodada_terminou = 0;
    integer pid, p, k, acesso, base, r;
    integer chamadas [0:9], profundidade [0:9], pico [0:9], piso [0:9];
    integer overflow_alu [0:9], underflow_alu [0:9], restos [0:9], divisoes [0:9];
    reg [255:0] dados [0:9], vetores [0:9], pilhas [0:9];
    reg [31:0] retorno [0:9][0:255];
    reg [63:0] resultado_largo;

    task automatic concluir(input string motivo);
        integer proc, i;
        begin
            for (proc=0; proc<n; proc=proc+1) begin
                $display("PID %0d IN %0d DEPTH %0d CALLS %0d SP_LOW %0d OVER %0d UNDER %0d REM %0d COUNT %0d OUT_OVER %0d",
                    proc, cursores[proc], pico[proc], chamadas[proc], piso[proc], overflow_alu[proc],
                    underflow_alu[proc], restos[proc], `RAM.quantidade_saida[proc], `RAM.overflow_saida[proc]);
                $display("DADOS %0d %064h %064h %064h", proc, dados[proc], vetores[proc], pilhas[proc]);
                $display("DIVISOES %0d %0d", proc, divisoes[proc]);
                for (i=0; i<`RAM.quantidade_saida[proc]; i=i+1)
                    $display("BUFFER %0d %0d %08h", proc, i, `RAM.mem[256+64*proc+i]);
            end
            $display("CONTEXTOS %0d RETOMADAS %0d", contextos_conferidos, retomadas_conferidas);
            $display("FIM %s PC %0d COMMITS %0d CICLOS %0d IRQ %0d CARGAS %0d HALTS %0d",
                motivo, rodada_terminou ? 32'd32 : `CPU.pc, commits, ciclo, irqs, cargas, terminados);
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
                    if (endereco <= estaticos[acesso]) begin
                        $display("LIMITE PILHA PC %0d END %0d OP %0d", `CPU.pc, endereco, opcode);
                        concluir("COLISAO_PILHA");
                    end
                    pilhas[acesso][endereco] = 1;
                    if (endereco < piso[acesso]) piso[acesso] = endereco;
                end else if (indireto && bases_vetor[acesso] >= 0) begin
                    if (endereco < bases_vetor[acesso] || endereco >= bases_vetor[acesso] + 10) begin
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
        if (`CPU.aceitar_interrupcao) begin
            irqs = irqs + 1;
            destinos = `CPU.processo_atual;
            contexto_salvo[destinos] = 1;
            contexto_pc[destinos] = `CPU.pc;
            for (reg_id=0; reg_id<64; reg_id=reg_id+1)
                contexto[destinos][reg_id] = `REGS[reg_id];
        end
        if (`CPU.retorno_eret) begin
            destinos = `CPU.processo_destino;
            if (destinos >= n || encerrou_pid[destinos])
                $fatal(1, "ERET selecionou PID invalido ou encerrado");
            for (reg_id=0;reg_id<64;reg_id=reg_id+1)
                if (`REGS[reg_id] !== (contexto_salvo[destinos] ? contexto[destinos][reg_id] : 32'd0))
                    $fatal(1, "Contexto divergente PID=%0d r%0d", destinos, reg_id);
            if (`CPU.pc_retorno_contexto !== (contexto_salvo[destinos] ? contexto_pc[destinos] : 32'd0))
                $fatal(1, "PC de contexto divergente PID=%0d", destinos);
            contextos_conferidos = contextos_conferidos + 1;
            if (contexto_salvo[destinos])
                retomadas_conferidas = retomadas_conferidas + 1;
        end
        if (rodou && !rodada_terminou) ciclo = ciclo + 1;
        if (`CPU.modo_usuario) begin
            rodou = 1;
            pid = `CPU.processo_atual;
            if (pid >= n || dut.id != ids[pid]) $fatal(1, "PID ou ID inesperado");
            if (`CPU.fetch_falha) concluir("FETCH_INVALIDO");
            if (opcode > 38 ||
                (opcode == 38 && `CPU.instrucao[25:0] != 4)) concluir("OPCODE_INCOMPATIVEL");
            if (retornou_main && `CPU.pc == 0) concluir("MAIN_REINICIOU");
            if (`CPU.instrucao_concluida) begin
                commits = commits + 1;
                if (`CPU.pc == 0 && `REGS[61] !== sp_inicial)
                    $fatal(1, "SP inicial diferente do binario");
                if (opcode == 11 && `CPU.instrucao[25:20] == 61) begin
                    if (`REGS[61] > 255 || `REGS[61] < estaticos[pid])
                        $fatal(1, "Reserva de pilha atravessou os dados estaticos");
                    if (`REGS[61]+1 < piso[pid]) piso[pid] = `REGS[61]+1;
                end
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
                if (opcode == 3 || opcode == 13) divisoes[pid] = divisoes[pid]+1;
                if (commits >= max_commits) concluir("ORCAMENTO_INSTRUCOES");
            end
            if (`CPU.trap_encerramento) begin
                if (encerrou_pid[pid] || opcode != op_saida[pid])
                    $fatal(1, "Terminacao incorreta PID=%0d OP=%0d", pid, opcode);
                encerrou_pid[pid] = 1;
                terminados = terminados + 1;
                $display("ENCERROU PID %0d PC %0d OP %0d SP %0d RET %0d",
                    pid, `CPU.pc, opcode, `REGS[61], `REGS[62]);
                if (cursores[pid] != quantidade_entradas[pid]) concluir("INPUT_FALTANTE");
                if (pc_falha[pid] >= 0) begin
                    if (`CPU.pc != pc_falha[pid] || `REGS[62] !== 32'd65538 ||
                        `RAM.mem[1536+256*pid+endereco_assinatura[pid]] !== valor_assinatura[pid])
                        $fatal(1, "Guarda ou dados estaticos divergiram PID=%0d", pid);
                    $display("GUARDA PID %0d PC %0d SP %0d ESTATICO %0d ASSINATURA %0d",
                        pid, `CPU.pc, `REGS[61], endereco_assinatura[pid], valor_assinatura[pid]);
                end else if (profundidade[pid] != 0 || `REGS[61] !== sp_inicial) begin
                    concluir("ENCERRAMENTO_INCONSISTENTE");
                end
            end
        end
        if (rodou && !rodada_terminou && !`CPU.modo_usuario && !`CPU.rodada_iniciada && terminados == n) begin
            if (`CPU.pc != 32) $fatal(1, "Vetor final diferente de 32");
            rodada_terminou = 1;
            if (!validar_menu) concluir("ENCERROU");
        end
        if (!rodada_terminou && ciclo >= max_ciclos) concluir("ORCAMENTO_CICLOS");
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

    function [6:0] segmentos(input integer digito);
        case (digito)
            0: segmentos=7'b0000001; 1: segmentos=7'b1001111; 2: segmentos=7'b0010010;
            3: segmentos=7'b0000110; 4: segmentos=7'b1001100; 5: segmentos=7'b0100100;
            6: segmentos=7'b0100000; 7: segmentos=7'b0001111; 8: segmentos=7'b0000000;
            9: segmentos=7'b0000100; default: segmentos=7'b1111111;
        endcase
    endfunction

    task automatic apresentar;
        integer proc, indice, digito;
        reg [31:0] valor, restante;
        begin
            for (proc=0;proc<n;proc=proc+1) begin
                if (`RAM.quantidade_saida[proc] == 0) begin
                    wait(dut.fase == 6 && `CPU.ehInput);
                    confirmar(0);
                end
                if (`RAM.overflow_saida[proc]) begin
                    wait(dut.fase == 7 && `CPU.ehInput);
                    confirmar(0);
                end
                for (indice=0;indice<`RAM.quantidade_saida[proc];indice=indice+1) begin
                    wait(dut.fase == 5 && `CPU.mostrar_output);
                    repeat(4) @(negedge cpu);
                    #2;
                    valor = `RAM.mem[256+64*proc+indice];
                    if (dut.dados[3:0] !== proc[3:0] || dut.dados[7:4] !== ids[proc][3:0] ||
                        dut.dados[14:8] !== `RAM.quantidade_saida[proc] ||
                        dut.dados[20:15] !== indice[5:0] || `CPU.valor_reg1 !== valor)
                        $fatal(1, "Apresentacao diferente do buffer PID=%0d indice=%0d", proc, indice);
                    if (dut.fora_faixa !== (valor > 32'd99999999))
                        $fatal(1, "Faixa de display incorreta");
                    if (dut.fora_faixa) begin
                        if (displays !== {8{7'b1111111}} || dut.linha2 !== "FORA DOS 8 DIG. ")
                            $fatal(1, "Sinalizacao de valor fora da faixa incorreta");
                        fora_display = fora_display + 1;
                    end else begin
                        restante = valor;
                        for (digito=0;digito<8;digito=digito+1) begin
                            if (displays[7*digito +: 7] !== segmentos(restante % 10))
                                $fatal(1, "Display incorreto");
                            restante = restante / 10;
                        end
                    end
                    $display("APRESENTA %0d %0d %0d %0d", proc, indice, valor, dut.fora_faixa);
                    fisicos = fisicos + 1;
                    confirmar(0);
                end
            end
            wait(dut.fase == 8 && `CPU.ehInput);
            confirmar(0);
            wait(dut.fase == 1 && `CPU.ehInput);
            if (`CPU.modo_usuario || `CPU.rodada_iniciada || dut.linha1 !== "QUANT. PROCESSOS")
                $fatal(1, "Retorno ao menu incompleto");
            $display("MENU PC %0d APRESENTADOS %0d FORA_FAIXA %0d", `CPU.pc, fisicos, fora_display);
            concluir("ENCERROU");
        end
    endtask

    initial begin
        if (!$value$plusargs("n=%d",n) || !$value$plusargs("menu=%d",validar_menu) ||
            !$value$plusargs("sp=%d",sp_inicial) || !$value$plusargs("max_commits=%d",max_commits) ||
            !$value$plusargs("max_ciclos=%d",max_ciclos) || n<1 || n>10) $fatal(1,"Parametros ausentes");
        $readmemh("entradas.hex", entradas);
        $readmemh("config.hex", parametros);
        for (p=0; p<10; p=p+1) begin
            ids[p]=parametros[7*p]; quantidade_entradas[p]=parametros[7*p+1];
            estaticos[p]=parametros[7*p+2]; bases_vetor[p]=parametros[7*p+3];
            op_saida[p]=parametros[7*p+4]; pc_falha[p]=parametros[7*p+5];
            endereco_assinatura[p]=parametros[7*p+6]; valor_assinatura[p]=32'd77;
            encerrou_pid[p]=0; contexto_salvo[p]=0;
            cursores[p]=0; chamadas[p]=0; profundidade[p]=0; pico[p]=0; piso[p]=256;
            dados[p]=0; vetores[p]=0; pilhas[p]=0;
            overflow_alu[p]=0; underflow_alu[p]=0; restos[p]=0; divisoes[p]=0;
        end
        #23; reset=0;
        #200; reset=1;
        wait(dut.fase == 1 && `CPU.ehInput);
        confirmar(n);
        for (k=0;k<n;k=k+1) begin
            wait(dut.fase == 2 && `CPU.ehInput && dut.dados[3:0] == k);
            confirmar(ids[k]);
        end
        while (!rodada_terminou) begin
            wait(dut.input_usuario || rodada_terminou);
            if (!rodada_terminou) begin
                r = dut.pid;
                if (cursores[r] >= quantidade_entradas[r]) concluir("INPUT_EXTRA");
                confirmar(entradas[12*r+cursores[r]++]);
            end
        end
        if (validar_menu) apresentar();
    end

    initial begin
        #(64'd1600000000);
        concluir("PRAZO_GLOBAL");
    end
endmodule
