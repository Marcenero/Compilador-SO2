`timescale 1ns/1ps
module tb_controle_slots;
 reg clk=0,reset_n=0,configurar=0,seguro=0;
 reg [1:0] mascara=0;
 reg atual=0,destino=0,retorno=0,encerrar=0,modo_usuario=1,concluida=1,reconhecer=0;
 wire [1:0] p0,p1,ativos;
 wire aceita,erro,inicio,inicial,proximo,outro,habilitado,todos,irq,pendente;
 wire [31:0] contador;
 always #5 clk=~clk;
 controle_slots s(clk,reset_n,configurar,seguro,mascara,atual,destino,retorno,encerrar,p0,p1,ativos,aceita,erro,inicio,inicial,proximo,outro,habilitado,todos);
 quantum_condicional #(.QUANTUM(4)) q(clk,reset_n,modo_usuario,concluida,reconhecer,habilitado,aceita,irq,pendente,contador);
 task configurar_mascara(input [1:0] m);
  begin @(negedge clk); configurar=1; seguro=1; mascara=m;
   @(posedge clk); #1; if(!aceita || erro) $fatal(1,"config falhou %b",m);
   @(negedge clk); configurar=0; seguro=0; end
 endtask
 task fim_atual;
  begin @(negedge clk); encerrar=1; @(posedge clk); #1; @(negedge clk); encerrar=0; end
 endtask
 task troca(input bit novo);
  begin @(negedge clk); destino=novo; retorno=1;
   @(posedge clk); #1; @(negedge clk); retorno=0; atual=novo; end
 endtask
 initial begin
  repeat(2) @(posedge clk); @(negedge clk); reset_n=1;
  #1; if(p0!==1 || p1!==0 || !habilitado) $fatal(1,"padrao");
  configurar_mascara(2'b01); atual=0; #1;
  if(p0!==1 || p1!==2 || inicial!==0 || habilitado) $fatal(1,"P0 unico");
  repeat(12) begin @(posedge clk); #1; if(irq || pendente || contador) $fatal(1,"quantum unico P0"); end
  fim_atual(); #1; if(!todos || p0!==3 || p1!==2) $fatal(1,"fim P0");
  configurar_mascara(2'b10); atual=1; #1;
  if(p0!==2 || p1!==1 || inicial!==1 || habilitado) $fatal(1,"P1 unico");
  repeat(12) begin @(posedge clk); #1; if(irq || pendente || contador) $fatal(1,"quantum unico P1"); end
  fim_atual(); #1; if(!todos || p0!==2 || p1!==3) $fatal(1,"fim P1");
  @(negedge clk); configurar=1; seguro=1; mascara=0;
  @(posedge clk); #1; if(!erro || aceita || inicio || todos) $fatal(1,"mascara 00");
  @(negedge clk); configurar=0; seguro=0;
  configurar_mascara(2'b11); atual=0; #1;
  if(p0!==1 || p1!==0 || !habilitado || proximo!==1) $fatal(1,"dois");
  wait(irq===1); #1; if(!pendente) $fatal(1,"sem irq dois");
  @(negedge clk); reconhecer=1; @(posedge clk); #1; if(irq || pendente) $fatal(1,"ack");
  @(negedge clk); reconhecer=0; troca(1); #1;
  if(p0!==0 || p1!==1 || !habilitado || proximo!==0) $fatal(1,"RR");
  // P1 termina e P0 permanece pronto. IRQ antigo deve ser mascarado e limpo.
  wait(irq===1); fim_atual(); #1;
  if(p1!==3 || p0!==0 || irq || habilitado) $fatal(1,"transicao 2 para 1");
  troca(0); repeat(10) @(posedge clk); #1;
  if(p0!==1 || p1!==3 || irq || pendente || contador) $fatal(1,"sobrevivente P0");
  fim_atual(); #1; if(!todos) $fatal(1,"todos finalizados");
  configurar_mascara(2'b11); atual=0; fim_atual(); #1;
  if(p0!==3 || p1!==0 || irq || habilitado) $fatal(1,"P0 primeiro");
  troca(1); repeat(10) @(posedge clk); #1;
  if(p1!==1 || irq || pendente) $fatal(1,"sobrevivente P1");
  // Uma configuração insegura não pode alterar os estados de um processo vivo.
  @(negedge clk); configurar=1; seguro=0; mascara=2'b01;
  @(posedge clk); #1; if(!erro || aceita || p0!==3 || p1!==1) $fatal(1,"config insegura");
  @(negedge clk); configurar=0;
  @(negedge clk); configurar=1; seguro=0; encerrar=1;
  @(posedge clk); #1; if(!erro || p1!==3 || !todos) $fatal(1,"config insegura perdeu encerramento");
  @(negedge clk); configurar=0; encerrar=0;
  $display("PASSOU unidade slots/quantum; NAO E TESTE INTEGRADO DA CPU"); $finish;
 end
 initial begin #20000; $fatal(1,"TIMEOUT"); end
endmodule
