// Protótipo isolado: a autorização e sincronização de configurar ainda
// precisam ser fornecidas por uma interface privilegiada real.
module controle_slots (
 input wire clk, reset_n,
 input wire configurar, configuracao_segura,
 input wire [1:0] mascara_solicitada,
 input wire processo_atual, processo_destino,
 input wire confirmar_retorno, encerrar_processo,
 output reg [1:0] estado_p0, estado_p1,
 output reg [1:0] mascara_ativa,
 output reg config_aceita, config_erro,
 output reg inicio_permitido,
 output wire processo_inicial,
 output wire proximo_processo, outro_pronto,
 output wire quantum_habilitado, todos_finalizados
);
 localparam [1:0] PRONTO=0, EXECUTANDO=1, INATIVO=2, FINALIZADO=3;
 wire [1:0] estado_atual = processo_atual ? estado_p1 : estado_p0;
 wire [1:0] estado_outro = processo_atual ? estado_p0 : estado_p1;
 assign processo_inicial = !mascara_ativa[0] && mascara_ativa[1];
 assign outro_pronto = inicio_permitido && estado_outro == PRONTO;
 assign proximo_processo = outro_pronto ? ~processo_atual : processo_atual;
 assign quantum_habilitado = inicio_permitido && estado_atual == EXECUTANDO && outro_pronto;
 assign todos_finalizados = inicio_permitido && mascara_ativa != 0 &&
     (!mascara_ativa[0] || estado_p0 == FINALIZADO) &&
     (!mascara_ativa[1] || estado_p1 == FINALIZADO);
 always @(posedge clk or negedge reset_n) begin
  if(!reset_n) begin
   estado_p0<=EXECUTANDO; estado_p1<=PRONTO; mascara_ativa<=2'b11;
   config_aceita<=0; config_erro<=0; inicio_permitido<=1;
  end else begin
   config_aceita<=0; config_erro<=0;
   if(configurar && configuracao_segura) begin
    if(mascara_solicitada==0) begin
     config_erro<=1; inicio_permitido<=0;
    end else begin
     mascara_ativa<=mascara_solicitada; inicio_permitido<=1; config_aceita<=1;
     estado_p0<=mascara_solicitada[0] ? EXECUTANDO : INATIVO;
     estado_p1<=mascara_solicitada[1] ? (mascara_solicitada[0] ? PRONTO : EXECUTANDO) : INATIVO;
    end
   end else begin
    if(configurar) config_erro<=1;
    if(encerrar_processo && inicio_permitido && estado_atual==EXECUTANDO) begin
     if(processo_atual) estado_p1<=FINALIZADO; else estado_p0<=FINALIZADO;
    end else if(confirmar_retorno && processo_atual != processo_destino && outro_pronto) begin
     if(processo_atual) begin
      if(estado_p1==EXECUTANDO) estado_p1<=PRONTO;
      if(estado_p0==PRONTO) estado_p0<=EXECUTANDO;
     end else begin
      if(estado_p0==EXECUTANDO) estado_p0<=PRONTO;
      if(estado_p1==PRONTO) estado_p1<=EXECUTANDO;
     end
    end
   end
  end
 end
endmodule
