`timescale 1ns/1ps
module tb_8b9;
 reg clk=0,reset=0;
 reg [31:0] p0[0:26],p1[0:26];
 reg [31:0] snapreg[0:127],snapmem[0:191];
 reg snapvalid[0:191],temsnap[0:1];
 integer i,owner,base,irq=0,eret=0,retornos_conferidos=0,irq_funcao=0;
 integer escritas0=0,escritas1=0,leituras0=0,leituras1=0,stack0=0,stack1=0,exec0=0,exec1=0,term0=0,term1=0;
 reg [31:0] addr;
 always #10 clk=~clk;
 ProcessadorVerilog #(.PROGRAMA_BOOT(0),.QUANTUM_USUARIO(4),.HABILITAR_CONTEXTO(1),
 .HABILITAR_TROCA_PROCESSOS(1),.HABILITAR_ROUND_ROBIN(1),.HD_INIT_FILE("hd_8b9.mem")) dut
 (.clk(clk),.reset(reset),._switches(15'd0),.botao(1'b1),._display1(),._display2(),._display3(),._display4(),._display5(),._display6(),._display7(),._display8());

 // As escritas reais ocorrem no negedge do clock CPU; leituraMem indica o acesso de leitura.
 always @(negedge dut._clk_1MHz) begin
  if(reset && dut.boot_concluido && dut.modo_usuario && !dut.stall_cpu_total && !dut.aceitar_interrupcao) begin
   owner=dut.processo_atual; addr=dut.memoriaDeDados.endereco;
   if(dut.memoriaDeDados.escritaMem || dut.memoriaDeDados.leituraMem) begin
    if(addr > 255 || (owner==0 && addr>95) || (owner==1 && (addr<96 || addr>191)))
     $fatal(1,"Acesso fora do slot: p=%0d pc=%0d endereco=%0d",owner,dut.pc,addr);
    if(dut.memoriaDeDados.escritaMem) begin
      if(owner==0) begin escritas0=escritas0+1; if(addr>=64) stack0=stack0+1; end
      else begin escritas1=escritas1+1; if(addr>=160) stack1=stack1+1; end
      $display("RAM WRITE p=%0d PC=%0d end=%0d valor=%0d",owner,dut.pc,addr,dut.memoriaDeDados.dado_escrita);
    end
    if(dut.memoriaDeDados.leituraMem) begin
      if(owner==0) leituras0=leituras0+1; else leituras1=leituras1+1;
      $display("RAM READ p=%0d PC=%0d end=%0d",owner,dut.pc,addr);
    end
   end
  end
 end
 always @(posedge dut._clk_1MHz) begin
  if(reset && dut.boot_concluido) begin
   if(dut.aceitar_interrupcao) begin
    owner=dut.processo_atual; base=owner*96;
    for(i=0;i<64;i=i+1) snapreg[owner*64+i]=dut.banco_reg.registradores[i];
    for(i=0;i<96;i=i+1) begin snapmem[base+i]=dut.memoriaDeDados.mem[base+i]; snapvalid[base+i]=dut.memoriaDeDados.valido[base+i]; end
    temsnap[owner]=1; irq=irq+1;
    if((owner==0 && dut.pc>=66 && dut.pc<=76) || (owner==1 && dut.pc>=130 && dut.pc<=140)) irq_funcao=irq_funcao+1;
    $display("IRQ p=%0d PC=%0d SP=%0d RA=%0d",owner,dut.pc,dut.banco_reg.registradores[61],dut.banco_reg.registradores[63]);
   end
   if(dut.retorno_eret) begin
    owner=dut.processo_destino; base=owner*96; eret=eret+1;
    if(temsnap[owner]) begin
      for(i=0;i<64;i=i+1) if(dut.banco_reg.registradores[i] !== snapreg[owner*64+i]) $fatal(1,"Contexto incorreto p=%0d reg=%0d",owner,i);
      for(i=0;i<96;i=i+1) if(dut.memoriaDeDados.mem[base+i] !== snapmem[base+i] || dut.memoriaDeDados.valido[base+i] !== snapvalid[base+i]) $fatal(1,"Memoria alterada p=%0d endereco=%0d",owner,base+i);
      retornos_conferidos=retornos_conferidos+1;
      $display("ERET p=%0d restaurou 64 registros e 96 celulas; SP=%0d RA=%0d",owner,dut.banco_reg.registradores[61],dut.banco_reg.registradores[63]);
    end
   end
   if(dut.modo_usuario && dut.instrucao_concluida) begin
    if(dut.processo_atual==0) begin
      if(dut.pc<64 || dut.pc>90 || dut.instrucao!==p0[dut.pc-64]) $fatal(1,"codigo P0 pc=%0d",dut.pc);
      exec0=exec0+1;
    end else begin
      if(dut.pc<128 || dut.pc>154 || dut.instrucao!==p1[dut.pc-128]) $fatal(1,"codigo P1 pc=%0d",dut.pc);
      exec1=exec1+1;
    end
    $display("EXEC p=%0d pc=%0d op=%h SP=%0d RA=%0d",dut.processo_atual,dut.pc,dut.instrucao,dut.banco_reg.registradores[61],dut.banco_reg.registradores[63]);
   end
   if(dut.trap_encerramento) begin
    if(dut.instrucao!==32'h98000004) $fatal(1,"termino nao e syscall4");
    if(dut.processo_atual==0) begin
      if(term0!=0 || dut.memoriaDeDados.mem[9]!==12 || dut.banco_reg.registradores[61]!==95) $fatal(1,"resultado P0");
      term0=term0+1; $display("P0 SYSCALL RAM[9]=12 SP=95");
    end else begin
      if(term1!=0 || dut.memoriaDeDados.mem[105]!==18 || dut.banco_reg.registradores[61]!==191) $fatal(1,"resultado P1");
      term1=term1+1; $display("P1 SYSCALL RAM[105]=18 SP=191");
    end
   end
  end
 end
 initial begin
  temsnap[0]=0; temsnap[1]=0; $readmemb("p0.bin",p0); $readmemb("p1.bin",p1);
  repeat(10) @(posedge clk); @(negedge clk); reset=1;
  wait(dut.boot_concluido===1 || dut.boot_erro===1); #1; if(dut.boot_erro!==0) $fatal(1,"boot");
  for(i=0;i<27;i=i+1) if(dut.memoria_instrucoes.mem[64+i]!==p0[i] || dut.memoria_instrucoes.mem[128+i]!==p1[i]) $fatal(1,"carga %0d",i);
  wait(dut.todos_processos_finalizados===1 && dut.pc===32 && dut.modo_usuario===0); #1;
  if(term0!=1 || term1!=1 || !irq_funcao || retornos_conferidos<2 || !stack0 || !stack1 || !leituras0 || !leituras1 || !escritas0 || !escritas1 ||
     dut.memoriaDeDados.mem[9]!==12 || dut.memoriaDeDados.mem[105]!==18 ||
     dut.memoriaDeDados.mem[94]!==83 || dut.memoriaDeDados.mem[190]!==147) $fatal(1,"verificacoes finais");
  $display("PASSOU 8B9: P0=12 P1=18 IRQ=%0d ERET=%0d IRQ_FUNCAO=%0d RET_VERIFICADOS=%0d STK0=%0d STK1=%0d",irq,eret,irq_funcao,retornos_conferidos,stack0,stack1); $finish;
 end
 initial begin repeat(3000000) @(posedge clk); $fatal(1,"TIMEOUT 8B9"); end
endmodule
