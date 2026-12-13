module divisorDeFrequencia (
	input clk_50MHz,
	input reset,
	output reg clk_1MHz
);

reg [5:0] contador;

always @(posedge clk_50MHz or negedge reset)
begin
	if (!reset) begin
		contador <= 6'd0;
		clk_1MHz <= 1'd1;
	end
	else begin
		if (contador == 6'd24) begin
			contador <= 6'd0; //Reseta o contador
			clk_1MHz <= ~clk_1MHz; //Alterna a cada 25 ciclos: 50 MHz / 50 = 1 MHz
		end
		else begin
			contador <= contador + 6'd1;
		end
	end
end
endmodule