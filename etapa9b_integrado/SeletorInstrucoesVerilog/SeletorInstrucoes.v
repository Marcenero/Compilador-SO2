module SeletorInstrucoes (
    input wire modo_boot,

    input wire [31:0] instrucao_bios,
    input wire [31:0] instrucao_ram,

    output wire [31:0] instrucao_cpu
);

    assign instrucao_cpu = modo_boot ? instrucao_bios : instrucao_ram;
endmodule