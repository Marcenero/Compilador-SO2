`timescale 1ns/1ps
module tb_dois;
 reg clk=0,reset=0;
 reg [31:0] p0[0:7], p1[0:7];
 integer c0=0,c1=0,t0=0,t1=0,irq=0,eret=0,i;
 always #10 clk=~clk;
 ProcessadorVerilog #(.PROGRAMA_BOOT(0),.QUANTUM_USUARIO(4),.HABILITAR_CONTEXTO(1),
 .HABILITAR_TROCA_PROCESSOS(1),.HABILITAR_ROUND_ROBIN(1),.HD_INIT_FILE("hd_teste.mem")) dut
 (.clk(clk),.reset(reset),._switches(15'd0),.botao(1'b1),._display1(),._display2(),._display3(),._display4(),._display5(),._display6(),._display7(),._display8());
 always @(posedge dut._clk_1MHz) begin
  if(reset && dut.boot_concluido) begin
   if(dut.aceitar_interrupcao) begin irq=irq+1; $display("IRQ processo=%0d PC=%0d",dut.processo_atual,dut.pc); end
   if(dut.retorno_eret) begin eret=eret+1; $display("ERET destino=%0d PC=%0d",dut.processo_destino,dut.pc_retorno_contexto); end
   if(dut.modo_usuario && dut.instrucao_concluida) begin
    if(dut.processo_atual==0) begin
     if(c0>=7 || dut.pc !== 64+c0 || dut.instrucao !== p0[c0]) $fatal(1,"P0 divergente");
     $display("P0 PC=%0d instrucao=%h",dut.pc,dut.instrucao); c0=c0+1;
    end else begin
     if(c1>=7 || dut.pc !== 128+c1 || dut.instrucao !== p1[c1]) $fatal(1,"P1 divergente");
     $display("P1 PC=%0d instrucao=%h",dut.pc,dut.instrucao); c1=c1+1;
    end
   end
   if(dut.trap_encerramento) begin
    if(dut.processo_atual==0) begin
      if(t0!=0 || c0!=7 || dut.pc!==71 || dut.instrucao!==p0[7] || dut.memoriaDeDados.mem[16]!==12) $fatal(1,"P0 resultado/termino");
      t0=t0+1; $display("P0 HALT PC=71 RAM[16]=12");
    end else begin
      if(t1!=0 || c1!=7 || dut.pc!==135 || dut.instrucao!==p1[7] || dut.memoriaDeDados.mem[17]!==11) $fatal(1,"P1 resultado/termino");
      t1=t1+1; $display("P1 HALT PC=135 RAM[17]=11");
    end
   end
  end
 end
 initial begin
  $readmemb("p0.bin",p0); $readmemb("p1.bin",p1);
  repeat(10) @(posedge clk); @(negedge clk); reset=1;
  wait(dut.boot_concluido===1 || dut.boot_erro===1); #1;
  if(dut.boot_erro!==0) $fatal(1,"boot");
  for(i=0;i<8;i=i+1) if(dut.memoria_instrucoes.mem[64+i]!==p0[i] || dut.memoria_instrucoes.mem[128+i]!==p1[i]) $fatal(1,"carga");
  wait(dut.todos_processos_finalizados===1 && dut.pc===32 && dut.modo_usuario===0); #1;
  if(t0!=1 || t1!=1 || irq<1 || eret<1 || dut.memoriaDeDados.mem[16]!==12 || dut.memoriaDeDados.mem[17]!==11) $fatal(1,"estado final");
  $display("TESTE DOIS PASSOU IRQ=%0d ERET=%0d RAM[16]=12 RAM[17]=11",irq,eret); $finish;
 end
 initial begin repeat(3000000) @(posedge clk); $fatal(1,"TIMEOUT DOIS"); end
endmodule
