module HDSimulado #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 13,
    parameter INIT_FILE = "C:/Users/ohnom/OneDrive/Desktop/Unifesp/Lab. CD/FPGA/HDSimuladoVerilog/hd_10_programas.mem"
)(
    input wire clk,
    input wire leitura_habilitada,
    input wire [ADDR_WIDTH-1:0] endereco,
    output reg [DATA_WIDTH-1:0] dado_leitura
);

    reg [DATA_WIDTH-1:0] mem [0:(1 << ADDR_WIDTH)-1];

    initial begin
        $readmemb(INIT_FILE, mem);
    end

    always @(posedge clk) begin
        if (leitura_habilitada)
            dado_leitura <= mem[endereco];
    end

endmodule