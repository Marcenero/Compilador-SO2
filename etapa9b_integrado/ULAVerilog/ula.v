module ula(A, B, controleULA, resultado, sinalZero);
input[31:0] A, B;
input[3:0] controleULA;
output reg[31:0] resultado;
output reg sinalZero;

always @(*)
begin
	resultado = 32'd0;
   sinalZero = 1'b0;

	case(controleULA)
		4'b0000: resultado = A + B; //add ou addi
		4'b0001: resultado = A - B; //sub ou subi
		4'b0010: resultado = A * B; //mult ou multi
		4'b0011: resultado = A / B; //div ou divi
		4'b0100: resultado = A % B; //rem (adicionado posteriormente para reduzir complexidade)
		4'b0101: resultado = A & B; //and ou andi
		4'b0110: resultado = A | B; //or ou ori
		4'b0111: resultado = A ^ B; //xor
		4'b1000: resultado = ~A; //not
		4'b1001: resultado = (A < B) ? 32'd1 : 32'd0; //slt ou slti
		4'b1010: sinalZero = (A == B); //beq
		4'b1011: sinalZero = (A != B); //bne
		4'b1100: sinalZero = (A > B); //bgt
		4'b1101: sinalZero = (A >= B); //bge
		4'b1110: sinalZero = (A < B); //blt
		4'b1111: sinalZero = (A <= B); //ble
		default: begin
			resultado = 32'd0;
			sinalZero = 1'b0;
		end
	endcase
end
endmodule 