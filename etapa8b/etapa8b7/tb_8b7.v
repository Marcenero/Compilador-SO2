`timescale 1ns/1ps
module tb_8b7;
 reg clk=0, reset=0;
 reg [31:0] esperado [0:63];
 integer len, result_addr, result_val, modo_retorno, opcode_fim;
 integer i, cont=0, irq=0, eret=0;
 reg viu_jump_retorno=0, viu_desvio_zero=0, terminou=0;
 always #10 clk=~clk;
 ProcessadorVerilog #(.PROGRAMA_BOOT(0), .QUANTUM_USUARIO(4), .HABILITAR_CONTEXTO(1),
 .HABILITAR_TROCA_PROCESSOS(1), .HABILITAR_ROUND_ROBIN(1), .HD_INIT_FILE("hd_teste.mem")) dut
 (.clk(clk), .reset(reset), ._switches(15'd0), .botao(1'b1),
 ._display1(), ._display2(), ._display3(), ._display4(), ._display5(), ._display6(), ._display7(), ._display8());

 always @(posedge dut._clk_1MHz) begin
   if (reset && dut.boot_concluido) begin
     if (dut.aceitar_interrupcao) irq=irq+1;
     if (dut.retorno_eret) eret=eret+1;
     if (dut.modo_usuario && dut.processo_atual==0 && dut.instrucao_concluida) begin
       if (modo_retorno && viu_jump_retorno && dut.pc==0) begin
         if (dut.banco_reg.registradores[63] !== 0 || dut.trap_encerramento !== 0)
           $fatal(1,"Retorno inesperado para PC 0");
         viu_desvio_zero=1;
         $display("RETORNO OBSERVADO: PC=0 ainda em modo usuario, t63=0, sem trap");
       end else begin
         if (dut.pc < 64 || dut.pc >= 64+len || dut.instrucao !== esperado[dut.pc-64])
           $fatal(1,"Instrucao P0 inesperada pc=%0d instrucao=%h",dut.pc,dut.instrucao);
         $display("EXEC pc=%0d instrucao=%h t61=%0d t63=%0d",dut.pc,dut.instrucao,dut.banco_reg.registradores[61],dut.banco_reg.registradores[63]);
         cont=cont+1;
         if (modo_retorno && dut.instrucao[31:26] == 6'd32) begin
           if (dut.banco_reg.registradores[63] !== 0) $fatal(1,"t63 nao e zero");
           viu_jump_retorno=1;
         end
       end
     end
     if (dut.trap_encerramento && dut.processo_atual==0) begin
       if (modo_retorno) $fatal(1,"Return nao deveria ser tratado como HALT neste teste");
       if (dut.pc < 64 || dut.pc >= 64+len || dut.instrucao !== esperado[dut.pc-64] ||
           dut.instrucao[31:26] !== opcode_fim || dut.memoriaDeDados.mem[result_addr] !== result_val)
         $fatal(1,"Resultado/encerramento inesperado pc=%0d valor=%0d esperado=%0d opcode=%0d", dut.pc,dut.memoriaDeDados.mem[result_addr],result_val,dut.instrucao[31:26]);
       terminou=1;
       $display("TRAP P0 pc=%0d opcode=%0d RAM[%0d]=%0d IRQ=%0d ERET=%0d",dut.pc,opcode_fim,result_addr,dut.memoriaDeDados.mem[result_addr],irq,eret);
     end
   end
 end
 initial begin
   if (!$value$plusargs("len=%d",len) || !$value$plusargs("addr=%d",result_addr) ||
       !$value$plusargs("val=%d",result_val) || !$value$plusargs("ret=%d",modo_retorno) ||
       !$value$plusargs("op=%d",opcode_fim)) $fatal(1,"faltam parametros");
   $readmemb("programa.bin",esperado,0,len-1);
   repeat(10) @(posedge clk); @(negedge clk); reset=1;
   wait(dut.boot_concluido===1'b1 || dut.boot_erro===1'b1); #1;
   if (dut.boot_erro!==0) $fatal(1,"falha boot");
   for(i=0;i<len;i=i+1) if(dut.memoria_instrucoes.mem[64+i] !== esperado[i]) $fatal(1,"carga invalida %0d",i);
   if (modo_retorno) begin
      wait(viu_desvio_zero); #1;
      $display("TESTE 8B7 PASSOU: falha de encerramento observada; instrucoes=%0d",cont); $finish;
   end else begin
      wait(terminou); @(negedge dut._clk_1MHz); #1;
      if(dut.estado_processo_0 !== 2'd3) $fatal(1,"P0 nao finalizado");
      $display("TESTE 8B7 PASSOU: P0 finalizado; instrucoes=%0d",cont); $finish;
   end
 end
 initial begin repeat(3000000) @(posedge clk); $fatal(1,"TIMEOUT 8B7"); end
endmodule
