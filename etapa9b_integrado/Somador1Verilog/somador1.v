module somador1(pc, pc_prox);
input [31:0] pc;
output [31:0] pc_prox;

assign pc_prox = pc + 32'd1;
endmodule