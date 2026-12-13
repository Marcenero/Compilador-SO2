module extensorDeSinal(entrada26bits, entrada20bits, entrada14bits, entradaModuloIN, origemExt, saidaExtensor);
input [25:0] entrada26bits;
input [19:0] entrada20bits;
input [13:0] entrada14bits;
input [14:0] entradaModuloIN;
input [1:0] origemExt;
output reg [31:0] saidaExtensor;

always @(*)
begin
	case(origemExt)
		2'b00: //Entrada de 14 bits
			saidaExtensor = {18'b0, entrada14bits};
		2'b01: //Entrada de 20 bits
			saidaExtensor = {12'b0, entrada20bits};
		2'b10: //Entrada de 26 bits
			saidaExtensor = {6'b0, entrada26bits};
		2'b11: //Entrada de 15 bits (Módulo de entrada)
			saidaExtensor = {17'b0, entradaModuloIN};
		default:
			saidaExtensor = 32'd0;
	endcase
end
endmodule
	