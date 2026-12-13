// Protótipo isolado de quantum: trata apenas a fonte de quantum.
module quantum_condicional #(parameter integer QUANTUM=4)(
 input wire clk, reset_n, modo_usuario, instrucao_concluida,
 input wire reconhecer_interrupcao, habilitado, reiniciar,
 output wire irq_quantum, output reg pendente,
 output reg [31:0] contador
);
 assign irq_quantum = habilitado && pendente;
 always @(posedge clk or negedge reset_n) begin
  if(!reset_n) begin contador<=0; pendente<=0; end
  else if(reiniciar || !habilitado || reconhecer_interrupcao) begin contador<=0; pendente<=0; end
  else if(modo_usuario && instrucao_concluida && !pendente) begin
   if(contador==QUANTUM-1) begin contador<=0; pendente<=1; end
   else contador<=contador+1;
  end
 end
endmodule
