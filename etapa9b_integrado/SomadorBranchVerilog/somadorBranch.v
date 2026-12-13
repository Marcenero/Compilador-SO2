module somadorBranch(entradaPC, entradaBranch, saida);
input [31:0] entradaPC, entradaBranch;
output [31:0] saida;

assign saida = entradaPC + entradaBranch;
endmodule
