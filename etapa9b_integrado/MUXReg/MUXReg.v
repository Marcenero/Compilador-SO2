module MUXReg(
    input [5:0] entrada_0,
    input [5:0] entrada_1,
    input sel,
    output [5:0] saida
);

assign saida = sel ? entrada_1 : entrada_0;

endmodule