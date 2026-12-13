`timescale 1ns/1ns
module tb_privilegiado10f4;
    parameter integer GUARDA = 0;
    reg clk = 0, reset = 0, botao = 1;
    always #10 clk = ~clk;
    ProcessadorVerilog_Etapa10E #(.QUANTUM(4), .LCD_STARTUP(10),
        .LCD_FIRST(3), .LCD_NEXT(3), .LCD_CMD(3), .LCD_CLEAR(3),
        .LCD_SETUP(1), .LCD_PULSE(1), .LCD_HOLD(1)) dut (
        .clk(clk), .reset(reset), .botao(botao), ._switches(15'd0),
        ._display1(), ._display2(), ._display3(), ._display4(),
        ._display5(), ._display6(), ._display7(), ._display8(),
        .LCD_DATA(), .LCD_RS(), .LCD_RW(), .LCD_EN(), .LCD_ON()
    );
    `define C dut.processador
    `define R dut.processador.banco_reg.registradores
    `define M dut.processador.memoriaDeDados
    wire cpu = `C._clk_1MHz;
    integer preparados=0, aceitos=0, rejeitados=0, termino=0, cargas=0, leituras=0;
    integer guardas=0, args_estatico, pc_guarda;
    reg retomou=0;

    task clicar;
        begin
            repeat(8) @(negedge cpu);
            #2; botao=0;
            repeat(25) @(negedge cpu);
            #2; botao=1;
            repeat(13) @(negedge cpu);
            #2;
        end
    endtask

    always @(posedge cpu) begin
        if (`C.preparar_pid) preparados=preparados+1;
        if (`C.config_invalida) rejeitados=rejeitados+1;
        if (`C.config_aceita) begin
            if (`C.mascara_config!==10'b1000000010) $fatal(1,"Mascara aceita incorreta");
            aceitos=aceitos+1;
        end
        if (`C.iniciar_codigo) cargas=cargas+1;
        if (`C.iniciar_usuario)
            if (dut.pid!==1 || dut.id!==2 || `C.mapa_ativo!==40'h3000000020)
                $fatal(1,"Mapa ativo incorreto");
        if (`C.trap_encerramento) begin
            if ((termino==0 && (dut.pid!==1 || dut.id!==2)) ||
                (termino==1 && (dut.pid!==9 || dut.id!==3)) || termino>1)
                $fatal(1,"PID/ID incorreto no encerramento");
            if (`C.instrucao[31:26] != 38 || `C.instrucao[25:0] != 4)
                $fatal(1,"Encerramento sem SYSCALL 4");
            termino=termino+1;
        end
        if (`C.boot_concluido && !`C.modo_usuario && !`C.em_tratador_interrupcao && `C.pc == 32) begin
            if (`R[61] !== 5 || `R[60] !== 1234 || `R[63] !== 4321 || `R[0] !== 999 ||
                `M.mem[16] !== 514 || `M.mem[18] !== 2 || `M.mem[26] !== 3)
                $fatal(1,"Vetor 32 sem banco sujo ou sessao esperados");
            retomou=1;
        end
    end

    always @(negedge cpu) begin
        if (!GUARDA && retomou && `C._leMem && `C.load_ativo && `C.endereco_memoria >= 256) begin
            if ((leituras==0 && `C.endereco_memoria !== 897) ||
                (leituras==1 && `C.endereco_memoria !== 905) ||
                (leituras==2 && `C.endereco_memoria !== 832) || leituras>2)
                $fatal(1,"Leitura esparsa inesperada");
            leituras=leituras+1;
        end
        if (GUARDA && `C.boot_concluido && `M.escrever_cpu &&
            `C.instrucao[19:14] == 61 && `C.instrucao[31:26] == 21 &&
            (`C.endereco_memoria <= args_estatico || `C.endereco_memoria > 255))
            $fatal(1,"Escrita da pilha atravessou dados estaticos");
    end

    initial begin
        if (GUARDA && (!$value$plusargs("ultimo_estatico=%d",args_estatico) ||
                       !$value$plusargs("pc_guarda=%d",pc_guarda)))
            $fatal(1,"Mapa de dados/codigo ausente");
        #23; reset=0;
        #200; reset=1;
        if (GUARDA) begin
            wait(`C.mostrar_output);
            repeat(4) @(negedge cpu);
            if (`C.valor_reg1 !== 65538 || `R[62] !== 65538 || `M.mem[16] !== 77 ||
                `C.modo_usuario || `C.pc <= pc_guarda || `R[61] < args_estatico)
                $fatal(1,"Diagnostico privilegiado incorreto");
            $display("GUARDA PC %0d SP %0d ASSINATURA %0d", `C.pc, `R[61], `M.mem[16]);
            clicar();
            wait(`C.halt_kernel);
            pc_guarda = `C.pc;
            repeat(24) @(negedge cpu);
            if (`C.pc !== pc_guarda || `C.modo_usuario || termino != 0)
                $fatal(1,"HALT privilegiado nao reteve o PC");
            $display("PASS guarda kernel");
        end else begin
            wait(dut.fase == 1 && `C.ehInput);
            clicar();
            wait(dut.fase == 6 && `C.ehInput);
            repeat(4) @(negedge cpu);
            #2;
            if (dut.dados[7:0] !== 8'h21 || dut.linha2 !== "SEM RESULTADOS  ")
                $fatal(1,"PID 1 vazio dados=%h LCD=%s",dut.dados,dut.linha2);
            clicar();
            wait(dut.fase == 5 && `C.mostrar_output);
            repeat(4) @(negedge cpu);
            #2;
            if (dut.dados !== 21'h00139 || `C.valor_reg1 !== 77 || `R[60] !== 0 ||
                `R[61] > 255 || `R[61] < 40)
                $fatal(1,"Apresentacao esparsa");
            clicar();
            wait(dut.fase == 8 && `C.ehInput);
            clicar();
            wait(dut.fase == 1 && `C.ehInput);
            if (!retomou || `C.rodada_iniciada || preparados!=2 || aceitos!=1 ||
                rejeitados!=2 || termino!=2 || cargas!=2 || leituras!=3 ||
                `M.quantidade_saida[1] !== 0 || `M.quantidade_saida[9] !== 1 || `R[61] !== 255)
                $fatal(1,"Regressao esparsa");
            $display("PASS config esparsa P1=2 P9=3, sessao persistente e banco sujo no PC 32");
        end
        $finish;
    end

    initial begin
        #30000000;
        $fatal(1,"Timeout fase=%0d PC=%0d",dut.fase,`C.pc);
    end
endmodule
