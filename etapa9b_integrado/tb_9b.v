`timescale 1ns/1ps
module tb_9b;
 reg clk=0,reset=0;
 reg [31:0] p0[0:63],p1[0:63];
 reg [31:0] snapreg[0:127];
 reg temsnap[0:1];
 integer l0,l1,mask,rounds,expected_first,expect_invalid,expect_user,expect_irqhalt,expect_unsafe;
 integer configs=0, starts=0, end0=0,end1=0,irq=0,eret=0,invalidos=0,usercfg=0,irqhalt=0,unsafe=0,bloqueados=0;
 integer i,executou0=0,executou1=0,primeiro=-1,resultado0,resultado1;
 reg [31:0] a;
 always #10 clk=~clk;
 ProcessadorVerilog #(.PROGRAMA_BOOT(0),.QUANTUM_USUARIO(4),.HABILITAR_CONTEXTO(1),
 .HABILITAR_TROCA_PROCESSOS(1),.HABILITAR_ROUND_ROBIN(1),.HD_INIT_FILE("hd_teste.mem")) dut
 (.clk(clk),.reset(reset),._switches(15'd0),.botao(1'b1),._display1(),._display2(),._display3(),._display4(),._display5(),._display6(),._display7(),._display8());
 always @(posedge dut._clk_1MHz) begin
  if(reset && dut.boot_concluido) begin
   if(dut.config_invalida) begin invalidos=invalidos+1; $display("CONFIG INVALIDA PC=%0d",dut.pc); end
   if(dut.config_aceita) begin configs=configs+1; temsnap[0]=0; temsnap[1]=0; $display("CONFIG ACEITA PC=%0d mascara=%0d rodada=%0d",dut.pc,dut.instrucao[1:0],configs); end
   if(dut.config_instrucao && !dut.modo_usuario && !dut.configuracao_segura) begin
    if(dut.config_aceita || dut.config_invalida) $fatal(1,"config insegura aceita");
    unsafe=unsafe+1; $display("CONFIG INSEGURA IGNORADA PC=%0d",dut.pc);
   end
   if(dut.inicio_config_bloqueado && dut.sinalIniciarUsuario && !dut.modo_usuario && !dut.iniciar_usuario) bloqueados=bloqueados+1;
   if(dut.modo_usuario && dut.config_instrucao) begin
    if(dut.config_aceita || dut.config_invalida) $fatal(1,"config de usuario aceita");
    usercfg=usercfg+1; $display("CONFIG USUARIO IGNORADA PC=%0d",dut.pc);
   end
   if(dut.iniciar_usuario) begin
    starts=starts+1;
    if(dut.contexto_ativo.gerenciador_contextos.memoria_contextos.valido !== 0) $fatal(1,"contextos antigos validos");
    for(i=0;i<64;i=i+1) if(dut.banco_reg.registradores[i]!==0) $fatal(1,"registro inicial nao zero r=%0d val=%h",i,dut.banco_reg.registradores[i]);
    if(dut.processo_atual !== ((starts==1 && mask==2) ? 1'b1 : 1'b0)) $fatal(1,"identidade inicial errada");
    if(dut.rr_ativo.escalonador.selecionados !== (starts==1 ? mask[1:0] : 2'b01)) $fatal(1,"mascara incorreta");
    if(starts==2 && (dut.memoriaDeDados.valido[9] !== 1'b1 || dut.memoriaDeDados.mem[9] !== 12)) $fatal(1,"RAM nao preservada entre rodadas");
    $display("INICIO rodada=%0d p=%0d registradores zerados e contextos invalidados",starts,dut.processo_atual);
   end
   if(dut.politica_configurada && !dut.outro_processo_pronto && dut.aceitar_interrupcao)
      $fatal(1,"IRQ QUANTUM COM SOMENTE UM PROCESSO");
   if((mask==1 || mask==2) && rounds==1 && starts>0 && dut.estado_contexto!=0)
      $fatal(1,"processo unico iniciou salvamento/restauracao de contexto");
   if(dut.aceitar_interrupcao) begin
    for(i=0;i<64;i=i+1) snapreg[dut.processo_atual*64+i]=dut.banco_reg.registradores[i];
    temsnap[dut.processo_atual]=1;
    irq=irq+1; $display("IRQ pc=%0d p=%0d",dut.pc,dut.processo_atual);
   end
   if(dut.retorno_eret) begin
    if(temsnap[dut.processo_destino]) begin
     for(i=0;i<64;i=i+1) if(dut.banco_reg.registradores[i]!==snapreg[dut.processo_destino*64+i]) $fatal(1,"registro restaurado incorreto p=%0d r=%0d",dut.processo_destino,i);
     $display("CONTEXTO p=%0d 64 registradores conferidos",dut.processo_destino);
    end
    eret=eret+1; $display("ERET p=%0d pc=%0d",dut.processo_destino,dut.pc_retorno_contexto);
   end
   if(dut.interrupcao_pendente && dut.modo_usuario && dut.instrucao[31:26]==38 && dut.instrucao[25:0]==4) begin
     if(dut.outro_processo_pronto && dut.aceitar_interrupcao && !dut.trap_encerramento) begin irqhalt=irqhalt+1; $display("IRQ PRIORITARIA SOBRE SYSCALL pc=%0d",dut.pc); end
   end
   if(dut.modo_usuario && dut.instrucao_concluida) begin
    if(dut.processo_atual==0) begin
      if(!dut.rr_ativo.escalonador.selecionados[0] || dut.estado_processo_0!==2'd1) $fatal(1,"P0 nao elegivel");
      if(dut.pc<64 || dut.pc>=64+l0 || dut.instrucao!==p0[dut.pc-64]) $fatal(1,"instrucao P0 pc=%0d",dut.pc);
      executou0=executou0+1;
    end else begin
      if(!dut.rr_ativo.escalonador.selecionados[1] || dut.estado_processo_1!==2'd1) $fatal(1,"P1 nao elegivel");
      if(dut.pc<128 || dut.pc>=128+l1 || dut.instrucao!==p1[dut.pc-128]) $fatal(1,"instrucao P1 pc=%0d",dut.pc);
      executou1=executou1+1;
    end
    $display("EXEC p=%0d PC=%0d op=%h estado=%0d/%0d",dut.processo_atual,dut.pc,dut.instrucao,dut.estado_processo_0,dut.estado_processo_1);
   end
   if(dut.trap_encerramento) begin
    if(dut.instrucao!==32'h98000004) $fatal(1,"termino diferente de syscall4");
    if(primeiro<0) primeiro=dut.processo_atual;
    if(dut.processo_atual==0) begin end0=end0+1; if(end0>rounds) $fatal(1,"duplo termino P0"); end
    else begin end1=end1+1; if(end1>rounds) $fatal(1,"duplo termino P1"); end
    $display("TERMINO p=%0d PC=%0d continuar=%0d",dut.processo_atual,dut.pc,dut.continuar_apos_encerramento);
   end
  end
 end
 initial begin
  temsnap[0]=0; temsnap[1]=0;
  if(!$value$plusargs("l0=%d",l0)||!$value$plusargs("l1=%d",l1)||!$value$plusargs("mask=%d",mask)||!$value$plusargs("rounds=%d",rounds)||
     !$value$plusargs("first=%d",expected_first)||!$value$plusargs("invalid=%d",expect_invalid)||!$value$plusargs("user=%d",expect_user)||
     !$value$plusargs("irqhalt=%d",expect_irqhalt)||!$value$plusargs("unsafe=%d",expect_unsafe)||!$value$plusargs("r0=%d",resultado0)||!$value$plusargs("r1=%d",resultado1)) $fatal(1,"parametros ausentes");
  $readmemb("p0.bin",p0,0,l0-1); $readmemb("p1.bin",p1,0,l1-1);
  repeat(10) @(posedge clk); @(negedge clk); reset=1;
  wait(dut.boot_concluido===1 || dut.boot_erro===1); #1; if(dut.boot_erro!==0) $fatal(1,"boot");
  for(i=0;i<l0;i=i+1) if(dut.memoria_instrucoes.mem[64+i]!==p0[i]) $fatal(1,"carga P0");
  for(i=0;i<l1;i=i+1) if(dut.memoria_instrucoes.mem[128+i]!==p1[i]) $fatal(1,"carga P1");
  wait(starts==rounds && dut.todos_processos_finalizados===1 && dut.pc===32 && dut.modo_usuario===0); #1;
  if(rounds==1) begin
   repeat(15) @(posedge dut._clk_1MHz); #1;
   if(dut.pc!==32 || dut.modo_usuario!==0 || dut.iniciar_usuario || dut.aceitar_interrupcao || !dut.todos_processos_finalizados)
      $fatal(1,"processo finalizado reativado");
  end
  if(configs!=rounds || invalidos!=expect_invalid || (expect_invalid && bloqueados==0) || (expect_user && usercfg==0) || (expect_irqhalt && irqhalt==0) || (expect_unsafe && unsafe==0) ||
     (expected_first>=0 && primeiro!=expected_first) || (mask==1 && (end1!=0 || executou1!=0)) || (mask==2 && (end0!=0 || executou0!=0)) ||
     (mask==3 && (end0<1 || end1<1 || irq<1 || eret<1)) ||
     (mask==1 && rounds==1 && (end0!=1 || irq!=0 || eret!=0)) || (mask==2 && rounds==1 && (end1!=1 || irq!=0 || eret!=0)) ||
     (resultado0>=0 && dut.memoriaDeDados.mem[9]!==resultado0) || (resultado1>=0 && dut.memoriaDeDados.mem[105]!==resultado1)) $fatal(1,"estado final testes");
  $display("PASSOU 9B mask=%0d rounds=%0d irq=%0d eret=%0d end=%0d/%0d invalid=%0d user=%0d irqhalt=%0d",mask,rounds,irq,eret,end0,end1,invalidos,usercfg,irqhalt); $finish;
 end
 initial begin repeat(3000000) @(posedge clk); $fatal(1,"TIMEOUT 9B"); end
endmodule
