
module BiosROM #(
    parameter [25:0] ID_BOOT = 26'd4
)(
    input wire [31:0] endereco,
    output reg [31:0] instrucao
);

    // BIOS executada pela CPU.
    // BOOTLOAD = opcode 44
    // BOOTEND  = opcode 42

    always @(*) begin
        case (endereco)

            // PC 0: NOP
            32'd0: instrucao = {6'd34, 26'd0};

            // PC 1: loadIM r5, 7
            32'd1: instrucao = {6'd17, 6'd5, 20'd7};

            // PC 2: BOOTLOAD ID_BOOT
            32'd2: instrucao = {6'd44, ID_BOOT};

            // PC 3: limpa registrador temporário
            32'd3: instrucao = {6'd17, 6'd5, 20'd0};

            // PC 4: finaliza BIOS
            32'd4: instrucao = {6'd42, 26'd0};

            // Demais endereços
            default: instrucao = {6'd34, 26'd0};

        endcase
    end
endmodule