module MUX(
    input [31:0] entrada_0,
    input [31:0] entrada_1,
    input sel,
    output [31:0] saida
);

assign saida = sel ? entrada_1 : entrada_0;

endmodule