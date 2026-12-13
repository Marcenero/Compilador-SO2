`timescale 1ns/1ps
module tb_8b8;
 reg clk=0,reset=0;
 reg [31:0] programa[0:63];
 integer len,epc,valor,tem_valor,min_jumpr,has_jump,memaddr,memval;
 integer i,count=0,rcount=0,jcount=0,irq=0,eret=0;
 reg fim=0,aguardando=0;
 reg [31:0] destino_ret;
 always #10 clk=~clk;
 ProcessadorVerilog #(.PROGRAMA_BOOT(0),.QUANTUM_USUARIO(4),.HABILITAR_CONTEXTO(1),
 .HABILITAR_TROCA_PROCESSOS(1),.HABILITAR_ROUND_ROBIN(1),.HD_INIT_FILE("hd_8b8.mem")) dut
 (.clk(clk),.reset(reset),._switches(15'd0),.botao(1'b1),._display1(),._display2(),._display3(),._display4(),._display5(),._display6(),._display7(),._display8());
 always @(posedge dut._clk_1MHz) begin
  if(reset && dut.boot_concluido) begin
   if(dut.aceitar_interrupcao) irq=irq+1;
   if(dut.retorno_eret) eret=eret+1;
   if(dut.modo_usuario && dut.processo_atual==0 && dut.instrucao_concluida) begin
    if(dut.pc<64 || dut.pc>=64+len || dut.instrucao!==programa[dut.pc-64]) $fatal(1,"PC/palavra inesperada PC=%0d op=%h",dut.pc,dut.instrucao);
    if(aguardando) begin
      if(dut.pc!==destino_ret) $fatal(1,"jumpR retornou PC=%0d esperado=%0d",dut.pc,destino_ret);
      aguardando=0;
    end
    $display("EXEC PC=%0d op=%h t61=%0d t62=%0d t63=%0d",dut.pc,dut.instrucao,dut.banco_reg.registradores[61],dut.banco_reg.registradores[62],dut.banco_reg.registradores[63]);
    count=count+1;
    if(dut.instrucao[31:26]==32) begin
      rcount=rcount+1; destino_ret=dut.banco_reg.registradores[63]; aguardando=1;
      $display("JUMPR auxiliar destino=%0d",destino_ret);
    end
    if(dut.instrucao[31:26]==31 && dut.instrucao[25:0]==epc) jcount=jcount+1;
   end
   if(dut.trap_encerramento && dut.processo_atual==0) begin
    if(!dut.modo_usuario || dut.pc!==epc || dut.instrucao!==32'h98000004 ||
       rcount<min_jumpr || (has_jump && jcount==0) ||
       (tem_valor && dut.banco_reg.registradores[62]!==valor) ||
       (memaddr>=0 && dut.memoriaDeDados.mem[memaddr]!==memval))
      $fatal(1,"syscall incorreta PC=%0d t62=%0d t63=%0d r=%0d jump=%0d",dut.pc,dut.banco_reg.registradores[62],dut.banco_reg.registradores[63],rcount,jcount);
    $display("TRAP SYSCALL 4 PC=%0d t62=%0d t63=%0d jumpR=%0d IRQ=%0d ERET=%0d",dut.pc,dut.banco_reg.registradores[62],dut.banco_reg.registradores[63],rcount,irq,eret);
    fim=1;
   end
  end
 end
 initial begin
  if(!$value$plusargs("len=%d",len)||!$value$plusargs("epc=%d",epc)||!$value$plusargs("valor=%d",valor)||
     !$value$plusargs("tem=%d",tem_valor)||!$value$plusargs("jumpr=%d",min_jumpr)||!$value$plusargs("jump=%d",has_jump)||
     !$value$plusargs("memaddr=%d",memaddr)||!$value$plusargs("memval=%d",memval)) $fatal(1,"parametros");
  $readmemb("programa.bin",programa,0,len-1);
  repeat(10) @(posedge clk); @(negedge clk); reset=1;
  wait(dut.boot_concluido===1 || dut.boot_erro===1); #1;
  if(dut.boot_erro!==0) $fatal(1,"boot");
  for(i=0;i<len;i=i+1) if(dut.memoria_instrucoes.mem[64+i]!==programa[i]) $fatal(1,"carga incorreta");
  wait(fim); @(negedge dut._clk_1MHz); #1;
  if(dut.estado_processo_0!==2'd3 || dut.modo_usuario!==0) $fatal(1,"P0 nao finalizado ou modo incorreto");
  $display("PASSOU 8B8 P0 finalizado, modo kernel, instrucoes=%0d",count); $finish;
 end
 initial begin repeat(3000000) @(posedge clk); $fatal(1,"TIMEOUT 8B8"); end
endmodule
