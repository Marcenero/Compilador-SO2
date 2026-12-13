`timescale 1ns/1ps
module tb_cminus_8b6;
    reg clk = 0;
    reg reset = 0;
    reg [31:0] programa [0:7];
    integer executadas = 0;
    integer encerramentos_p0 = 0;
    integer i;
    always #10 clk = ~clk;

    ProcessadorVerilog #(
        .PROGRAMA_BOOT(0), .QUANTUM_USUARIO(4),
        .HABILITAR_CONTEXTO(1), .HABILITAR_TROCA_PROCESSOS(1),
        .HABILITAR_ROUND_ROBIN(1), .HD_INIT_FILE("hd_8b6.mem")
    ) dut (
        .clk(clk), .reset(reset), ._switches(15'd0), .botao(1'b1),
        ._display1(), ._display2(), ._display3(), ._display4(),
        ._display5(), ._display6(), ._display7(), ._display8()
    );

    always @(posedge dut._clk_1MHz) begin
        if (reset && dut.boot_concluido && dut.modo_usuario &&
            dut.processo_atual == 0 && dut.instrucao_concluida) begin
            if (executadas >= 7 || dut.pc !== 64 + executadas ||
                dut.instrucao !== programa[executadas])
                $fatal(1, "P0 inesperado: indice=%0d pc=%0d instrucao=%h", executadas, dut.pc, dut.instrucao);
            $display("EXEC P0 pc=%0d palavra=%h", dut.pc, dut.instrucao);
            executadas = executadas + 1;
        end
        if (reset && dut.trap_encerramento && dut.processo_atual == 0) begin
            if (encerramentos_p0 != 0 || executadas != 7 || dut.pc !== 32'd71 ||
                dut.instrucao !== programa[7] || dut.instrucao[31:26] !== 6'd35 ||
                dut.memoriaDeDados.mem[16] !== 32'd12 || dut.continuar_apos_encerramento !== 1'b1)
                $fatal(1, "HALT P0 ou resultado incorreto: pc=%0d dados=%0d count=%0d", dut.pc, dut.memoriaDeDados.mem[16], executadas);
            encerramentos_p0 = encerramentos_p0 + 1;
            $display("OK HALT P0 pc=%0d RAM_DADOS[16]=%0d continuar=%b", dut.pc, dut.memoriaDeDados.mem[16], dut.continuar_apos_encerramento);
        end
    end

    initial begin
        $readmemb("programa_64.bin.txt", programa);
        repeat (10) @(posedge clk);
        @(negedge clk); reset = 1;
        wait (dut.boot_concluido === 1'b1 || dut.boot_erro === 1'b1);
        #1;
        if (dut.boot_erro !== 0) $fatal(1, "Falha no boot");
        for (i=0; i<8; i=i+1)
            if (dut.memoria_instrucoes.mem[64+i] !== programa[i])
                $fatal(1, "RAM nao carregou palavra %0d", i);
        if (dut.memoria_instrucoes.mem[0] !== 32'hb4000040 ||
            dut.memoria_instrucoes.mem[40] !== 32'h4430004d ||
            dut.memoria_instrucoes.mem[41] !== 32'h9c000000 ||
            dut.memoria_instrucoes.mem[128] !== 32'h44100064)
            $fatal(1, "Estruturas historicas nao preservadas");
        $display("OK BOOT: kernel, tratadores, P0 compilado e P1 carregados");
        wait (dut.todos_processos_finalizados === 1'b1 && dut.pc === 32'd32 && dut.modo_usuario === 1'b0);
        #1;
        if (encerramentos_p0 != 1 || executadas != 7 || dut.memoriaDeDados.mem[16] !== 32'd12 ||
            dut.estado_processo_0 !== 2'd3 || dut.estado_processo_1 !== 2'd3)
            $fatal(1, "Estado final incorreto");
        $display("OK FINAL: P0 e P1 finalizados, PC kernel=32, resultado=12");
        $display("TESTE 8B6 PASSOU!");
        $finish;
    end
    initial begin
        repeat (3000000) @(posedge clk);
        $fatal(1, "TIMEOUT 8B6 apos 3000000 ciclos de 50 MHz");
    end
endmodule
