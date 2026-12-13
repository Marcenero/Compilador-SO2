module unidadeDeControle(
	input [5:0] opcode,
	output reg ehBranch, memParaReg, escreveMem, leMem, origULA1, origULA2,
	output reg somaZero, escritaReg, origemRS, origemRT,
	output reg [1:0] origemExt,
	output reg origemEsc, ehJAL, jumpReg, jump, dadoMem,
	output reg sinalNOP, sinalHALT, sinalSTALL, atualiza,
	output wire sinalSYSCALL,
	output wire sinalIniciarUsuario,
	output wire sinalERET,
	output reg [3:0] controleULA
);

localparam [5:0] OP_SYSCALL = 6'b100110;
localparam [5:0] OP_INICIAR_USUARIO = 6'd45; // Modo usuário
localparam [5:0] OP_ERET = 6'd39; // Retorno privilegiado de interrupção

assign sinalSYSCALL = (opcode == OP_SYSCALL);
// Os sinais do datapath permanecem seguros (sem escrita) no case default.
assign sinalIniciarUsuario = (opcode == OP_INICIAR_USUARIO);
assign sinalERET = (opcode == OP_ERET);

always @(*)
begin
	case(opcode)
		6'b000000: begin //add
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b000001: begin //sub
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0001;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b000010: begin //mult
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0010;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b000011: begin //div
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0011;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b000100: begin //rem
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0100;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b000101: begin //and
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0101;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b000110: begin //or
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0110;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b000111: begin //xor
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0111;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b001000: begin //not
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //Don't care
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1000;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b001001: begin //slt
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //rt
			origemExt <= 2'b11; //Não há imediato nessa operação
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1001;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b001010: begin //addi
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b001011: begin //subi
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0001;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b001100: begin //multi
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0010;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b001101: begin //divi
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0011;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b001110: begin //andi
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0101;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b001111: begin //ori
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0110;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b010000: begin //slti
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //rs
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //rs
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 1;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1001;
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b010001: begin //loadIM
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //Don't care
			origULA2 <= 0; //Don't care
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0; //Don't care
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 0; //Banco recebe um imediato
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1111; //Don't care
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b010010: begin //load (direto)
			ehBranch <= 0;
			memParaReg <= 1; //Banco recebe dados da memória de dados
			escreveMem <= 0;
			leMem <= 1; //Leitura da memória de dados
			origULA1 <= 0; //Don't care
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 1; //Soma zero para não alterar o endereço
			escritaReg <= 1;
			origemRS <= 0; //Don't care
			origemRT <= 0; //Don't care
			origemExt <= 2'b01; //Recebe endereço como imediato de 20 bits
			origemEsc <= 1; //Banco recebe o dado da memória de dados para escrita
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000; //Soma
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b010011: begin //store (direto)
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 1; //Escrita na memória de dados
			leMem <= 0;
			origULA1 <= 0; //Don't care
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 1; //Soma zero para não alterar o endereço
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] para leitura
			origemRT <= 0; //Don't care
			origemExt <= 2'b01; //Recebe endereço como imediato de 20 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Memória de dados recebe o dado de inst[25:20] para escrita
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000; //Soma
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b010100: begin //loadI (indireto)
			ehBranch <= 0;
			memParaReg <= 1; //Banco recebe dados da memória de dados
			escreveMem <= 0;
			leMem <= 1; //Leitura da memória de dados
			origULA1 <= 0; //Don't care
			origULA2 <= 0; //ULA recebe dado do registrador (rs)
			somaZero <= 1; //Soma zero para não alterar o endereço
			escritaReg <= 1;
			origemRS <= 0; //Don't care
			origemRT <= 1; //Banco recebe inst[19:14] (rs) para leitura
			origemExt <= 2'b11; //Don't care
			origemEsc <= 1; //Banco recebe o dado da memória de dados para escrita
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000; //Soma
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b010101: begin //storeI (indireto)
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 1; //Escrita na memória de dados
			leMem <= 0;
			origULA1 <= 0; //Don't care
			origULA2 <= 0; //ULA recebe dado do registrador (rs)
			somaZero <= 1; //Soma zero para não alterar o endereço
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rd) para leitura
			origemRT <= 1; //Banco recebe inst[19:14] (rs) para leitura
			origemExt <= 2'b11; //Don't care
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Memória de dados recebe o dado de inst[25:20] para escrita
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000; //Soma
			sinalSTALL <= 0;
			atualiza <= 0;
		end

		6'b010110: begin //loadD (por deslocamento)
			ehBranch <= 0;
			memParaReg <= 1; //Banco recebe dados da memória de dados
			escreveMem <= 0;
			leMem <= 1; //Leitura da memória de dados
			origULA1 <= 0; //ULA recebe dado do registrador (rs)
			origULA2 <= 1; //ULA recebe o imediato
			somaZero <= 0; //Realiza deslocamento
			escritaReg <= 1;
			origemRS <= 0; //Banco recebe inst[19:14] (rs) para leitura
			origemRT <= 0; //Don't care
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 1; //Banco recebe o dado da memória de dados para escrita
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Don't care
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000; //Soma
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b010111: begin //storeD (por deslocamento)
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 1; //Escrita na memória de dados
			leMem <= 0;
			origULA1 <= 1; //ULA recebe dado do registrador (rs)
			origULA2 <= 1; //ULA recebe imediato
			somaZero <= 0; //Realiza deslocamento
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rd) para leitura
			origemRT <= 1; //Banco recebe inst[19:14] (rs) para leitura
			origemExt <= 2'b00; //Recebe o imediato de 14 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0; //Memória de dados recebe o dado de inst[25:20] para escrita
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000; //Soma
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b011000: begin //move
			ehBranch <= 0;
			memParaReg <= 0; //Resultado da ULA mandado para a escrita no banco
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //Don't care
			origULA2 <= 0; //ULA recebe dado do registrador
			somaZero <= 1; //Soma 0 para não alterar conteúdo do registrador
			escritaReg <= 1;
			origemRS <= 0; //Don't care
			origemRT <= 1; //Banco recebe inst[19:14] (rs) para leitura
			origemExt <= 2'b11; //Don't care
			origemEsc <= 1; //Banco recebe o dado do registrador rs lido para escrita
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b0000; //Soma
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b011001: begin //beq
			ehBranch <= 1; //Realização de branch
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //ULA recebe dado do registrador (rs)
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0; //Don't care
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rs) para leitura
			origemRT <= 1; //Banco recebe inst[19:14] (rt) para leitura
			origemExt <= 2'b00; //Recebe o endereço de branch como imediato de 14 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0; //Don't care
			jump <= 0; //Se não ocorrer branch, então há progressão normal
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1010; //beq
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b011010: begin //bne
			ehBranch <= 1; //Realização de branch
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //ULA recebe dado do registrador (rs)
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0; //Don't care
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rs) para leitura
			origemRT <= 1; //Banco recebe inst[19:14] (rt) para leitura
			origemExt <= 2'b00; //Recebe o endereço de branch como imediato de 14 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0; //Don't care
			jump <= 0; //Se não ocorrer branch, então há progressão normal
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1011; //bne
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b011011: begin //bgt
			ehBranch <= 1; //Realização de branch
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //ULA recebe dado do registrador (rs)
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0; //Don't care
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rs) para leitura
			origemRT <= 1; //Banco recebe inst[19:14] (rt) para leitura
			origemExt <= 2'b00; //Recebe o endereço de branch como imediato de 14 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0; //Don't care
			jump <= 0; //Se não ocorrer branch, então há progressão normal
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1100; //bgt
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b011100: begin //bge
			ehBranch <= 1; //Realização de branch
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //ULA recebe dado do registrador (rs)
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0; //Don't care
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rs) para leitura
			origemRT <= 1; //Banco recebe inst[19:14] (rt) para leitura
			origemExt <= 2'b00; //Recebe o endereço de branch como imediato de 14 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0; //Don't care
			jump <= 0; //Se não ocorrer branch, então há progressão normal
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1101; //bge
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b011101: begin //blt
			ehBranch <= 1; //Realização de branch
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //ULA recebe dado do registrador (rs)
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0; //Don't care
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rs) para leitura
			origemRT <= 1; //Banco recebe inst[19:14] (rt) para leitura
			origemExt <= 2'b00; //Recebe o endereço de branch como imediato de 14 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0; //Don't care
			jump <= 0; //Se não ocorrer branch, então há progressão normal
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1110; //blt
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b011110: begin //ble
			ehBranch <= 1; //Realização de branch
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0; //ULA recebe dado do registrador (rs)
			origULA2 <= 0; //ULA recebe dado do registrador (rt)
			somaZero <= 0; //Don't care
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rs) para leitura
			origemRT <= 1; //Banco recebe inst[19:14] (rt) para leitura
			origemExt <= 2'b00; //Recebe o endereço de branch como imediato de 14 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0; //Don't care
			jump <= 0; //Se não ocorrer branch, então há progressão normal
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1111; //ble
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b011111: begin //jump
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0;
			origULA2 <= 0;
			somaZero <= 0;
			escritaReg <= 0;
			origemRS <= 0;
			origemRT <= 0;
			origemExt <= 2'b10; //Recebe o endereço de branch como imediato de 26 bits
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0; //Don't care
			jump <= 1; //Ocorre jump
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1111; //Don't care
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b100000: begin //jumpR (registrador)
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0;
			origULA2 <= 0;
			somaZero <= 0;
			escritaReg <= 0;
			origemRS <= 1; //Banco recebe inst[25:20] (rs) para leitura
			origemRT <= 0;
			origemExt <= 2'b11; //Don't care
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 1; //Jump de registrador
			jump <= 1; //Ocorre jump
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1111; //Don't care
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b100001: begin //jal (jump e link)
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0;
			origULA2 <= 0;
			somaZero <= 0;
			escritaReg <= 0; //Don't care
			origemRS <= 0;
			origemRT <= 0;
			origemExt <= 2'b10; //Extensor recebe imediato de 26 bits
			origemEsc <= 1; //Banco recebe o endereço para retorno de jal
			ehJAL <= 1; //Jump e link, guarda o endereço para retornar com jumpR
			jumpReg <= 0;
			jump <= 1; //Ocorre jump
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1111; //Don't care
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b100010: begin //nop
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0;
			origULA2 <= 0;
			somaZero <= 0;
			escritaReg <= 0;
			origemRS <= 0;
			origemRT <= 0;
			origemExt <= 2'b11; //Don't care
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0;
			sinalNOP <= 1; //Não há leitura nenhuma do banco de registradores
			sinalHALT <= 0;
			controleULA <= 4'b1111; //Don't care
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b100011: begin //halt
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0;
			origULA2 <= 0;
			somaZero <= 0;
			escritaReg <= 0;
			origemRS <= 0;
			origemRT <= 0;
			origemExt <= 2'b11; //Don't care
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 1; //Impede o PC de ser atualizado
			controleULA <= 4'b1111; //Don't care
			sinalSTALL <= 0;
			atualiza <= 0;
		end
		
		6'b100100: begin //in
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0;
			origULA2 <= 0;
			somaZero <= 0;
			escritaReg <= 1;
			origemRS <= 0;
			origemRT <= 0;
			origemExt <= 2'b11; //Imediato do módulo de entrada
			origemEsc <= 0; //Banco recebe o imediato
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1111; //Don't care
			sinalSTALL <= 1; //Interrompe progresso do PC
			atualiza <= 0;
		end
		
		6'b100101: begin //out
			ehBranch <= 0;
			memParaReg <= 0;
			escreveMem <= 0;
			leMem <= 0;
			origULA1 <= 0;
			origULA2 <= 0;
			somaZero <= 0;
			escritaReg <= 0;
			origemRS <= 1;
			origemRT <= 0;
			origemExt <= 2'b11; //Don't care
			origemEsc <= 0;
			ehJAL <= 0;
			jumpReg <= 0;
			jump <= 0;
			dadoMem <= 0;
			sinalNOP <= 0;
			sinalHALT <= 0;
			controleULA <= 4'b1111; //Don't care
			sinalSTALL <= 1; //Ativa stall no PC
			atualiza <= 1; //Permite atualização dos displays para saída
		end
		
		default: begin
		   // Nenhuma operação no datapath.
		   // Também serve como comportamento
		   // temporário para SYSCALL.

		   ehBranch <= 0;
		   memParaReg <= 0;
		   escreveMem <= 0;
		   leMem <= 0;

		   origULA1 <= 0;
		   origULA2 <= 0;
		   somaZero <= 0;

		   escritaReg <= 0;
		   origemRS <= 0;
		   origemRT <= 0;
		   origemExt <= 2'b11;
		   origemEsc <= 0;

		   ehJAL <= 0;
		   jumpReg <= 0;
		   jump <= 0;
		   dadoMem <= 0;

		   sinalNOP <= 1;
		   sinalHALT <= 0;
		   sinalSTALL <= 0;
		   atualiza <= 0;

		   controleULA <= 4'b1111;
	  end
			
	endcase
end
endmodule