module moduloSaida (
	input [31:0] saida,
	output reg [3:0] display1,
	output reg [3:0] display2,
	output reg [3:0] display3,
	output reg [3:0] display4,
	output reg [3:0] display5,
	output reg [3:0] display6,
	output reg [3:0] display7,
	output reg [3:0] display8
);

always @(*)
begin
	display1 = (saida % 10);
	display2 = (saida / 10) % 10;
	display3 = (saida / 100) % 10;
	display4 = (saida / 1000) % 10;
	display5 = (saida / 10000) % 10;
	display6 = (saida / 100000) % 10;
	display7 = (saida / 1000000) % 10;
	display8 = (saida / 10000000) % 10;
end
endmodule