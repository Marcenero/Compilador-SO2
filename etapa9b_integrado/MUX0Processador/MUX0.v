module MUX0(
    input [31:0] entrada_0,
    input sel,
    output [31:0] saida
);

assign saida = sel ? 32'd0 : entrada_0;

endmodule