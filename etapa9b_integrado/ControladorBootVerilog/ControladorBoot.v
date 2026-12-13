 // O controlador consulta o HD e inicia a cópia após BOOTLOAD.
 module ControladorBoot #(
     parameter integer ID_PROGRAMA = 4
 )(
     input wire clk,
     input wire reset_n,
     input wire solicitar_carga_bios,
     input wire finalizar_boot_bios,

     output wire habilita_consulta_hd,
     output reg [12:0] endereco_consulta_hd,
     input wire [31:0] dado_hd,
     output wire hd_para_carregador,

     output reg iniciar_carga,
     output reg [12:0] origem_hd,
     output wire [10:0] destino_ram,
     output reg [11:0] quantidade,
     input wire carregador_concluido,
     input wire carregador_erro,

     output reg modo_boot,
     output reg boot_concluido,
     output reg boot_erro,
     output reg carga_pronta,
     output wire reiniciar_pc
 );

     localparam [12:0] BASE_TABELA = ID_PROGRAMA * 5;

     localparam [3:0]
         ESPERA_BIOS    = 4'd0,
         LER_ATIVO      = 4'd1,
         VER_ATIVO      = 4'd2,
         LER_ID         = 4'd3,
         VER_ID         = 4'd4,
         LER_INICIO     = 4'd5,
         SALVAR_INICIO  = 4'd6,
         LER_TAMANHO    = 4'd7,
         SALVAR_TAMANHO = 4'd8,
         INICIAR_CARGA  = 4'd9,
         AGUARDAR_CARGA = 4'd10,
         AGUARDAR_FIM   = 4'd11,
         OPERANDO       = 4'd12,
         FALHA          = 4'd13;

     reg [3:0] estado;

     // Programa carregado a partir do início da RAM.
     assign destino_ram = 11'd0;

     assign habilita_consulta_hd =
         (estado == LER_ATIVO) ||
         (estado == LER_ID) ||
         (estado == LER_INICIO) ||
         (estado == LER_TAMANHO);

     assign hd_para_carregador =
         (estado == INICIAR_CARGA) ||
         (estado == AGUARDAR_CARGA);

     // Redireciona o PC na mesma borda
     // em que o modo BIOS é desativado.
     assign reiniciar_pc =
         (estado == AGUARDAR_FIM) &&
         finalizar_boot_bios &&
         modo_boot;

     always @(*) begin
         endereco_consulta_hd = BASE_TABELA;

         case (estado)
             LER_ID:
                 endereco_consulta_hd = BASE_TABELA + 13'd1;

             LER_INICIO:
                 endereco_consulta_hd = BASE_TABELA + 13'd2;

             LER_TAMANHO:
                 endereco_consulta_hd = BASE_TABELA + 13'd3;

             default:
                 endereco_consulta_hd = BASE_TABELA;
         endcase
     end

     always @(posedge clk or negedge reset_n) begin
         if (!reset_n) begin
             estado <= ESPERA_BIOS;
             iniciar_carga <= 1'b0;
             origem_hd <= 13'd0;
             quantidade <= 12'd0;
             modo_boot <= 1'b1;
             boot_concluido <= 1'b0;
             boot_erro <= 1'b0;
             carga_pronta <= 1'b0;
         end
         else begin
             iniciar_carga <= 1'b0;

             case (estado)

                 ESPERA_BIOS: begin
                     if (solicitar_carga_bios && modo_boot)
                         estado <= LER_ATIVO;
                 end

                 LER_ATIVO:
                     estado <= VER_ATIVO;

                 VER_ATIVO: begin
                     if (dado_hd == 32'd1)
                         estado <= LER_ID;
                     else
                         estado <= FALHA;
                 end

                 LER_ID:
                     estado <= VER_ID;

                 VER_ID: begin
                     if (dado_hd == ID_PROGRAMA)
                         estado <= LER_INICIO;
                     else
                         estado <= FALHA;
                 end

                 LER_INICIO:
                     estado <= SALVAR_INICIO;

                 SALVAR_INICIO: begin
                     if (dado_hd < 32'd64 ||
                         dado_hd > 32'd8191)
                         estado <= FALHA;
                     else begin
                         origem_hd <= dado_hd[12:0];
                         estado <= LER_TAMANHO;
                     end
                 end

                 LER_TAMANHO:
                     estado <= SALVAR_TAMANHO;

                 SALVAR_TAMANHO: begin
                     if (dado_hd == 32'd0 ||
                         dado_hd > 32'd1024)
                         estado <= FALHA;
                     else begin
                         quantidade <= dado_hd[11:0];
                         estado <= INICIAR_CARGA;
                     end
                 end

                 INICIAR_CARGA: begin
                     iniciar_carga <= 1'b1;
                     estado <= AGUARDAR_CARGA;
                 end

                 AGUARDAR_CARGA: begin
                     if (carregador_erro)
                         estado <= FALHA;
                     else if (carregador_concluido) begin
                         carga_pronta <= 1'b1;
                         estado <= AGUARDAR_FIM;
                     end
                 end

                 AGUARDAR_FIM: begin
                     if (finalizar_boot_bios) begin
                         modo_boot <= 1'b0;
                         boot_concluido <= 1'b1;
                         estado <= OPERANDO;
                     end
                 end

                 OPERANDO:
                     estado <= OPERANDO;

                 FALHA: begin
                     boot_erro <= 1'b1;
                     estado <= FALHA;
                 end

                 default:
                     estado <= FALHA;

             endcase
         end
     end
 endmodule