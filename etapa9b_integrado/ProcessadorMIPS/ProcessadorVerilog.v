module ProcessadorVerilog #(
	parameter integer PROGRAMA_BOOT = 4,
	parameter integer QUANTUM_USUARIO = 32,
	parameter integer HABILITAR_CONTEXTO = 0,
	parameter integer HABILITAR_TROCA_PROCESSOS = 0,
	parameter integer HABILITAR_ROUND_ROBIN = 0,
	parameter HD_INIT_FILE = "C:/Users/ohnom/OneDrive/Desktop/Unifesp/Lab. CD/FPGA/HDSimuladoVerilog/hd_10_programas.mem"
)(
    input clk, reset,
	 input [14:0] _switches,
	 input botao,
    output reg [0:6] _display1,
	 output reg [0:6] _display2,
	 output reg [0:6] _display3,
	 output reg [0:6] _display4,
	 output reg [0:6] _display5,
	 output reg [0:6] _display6,
	 output reg [0:6] _display7,
	 output reg [0:6] _display8
);

/* Declaração de todos os sinais */

//Sinal do divisor de frequência
wire _clk_1MHz;

// Sinais do debounce / botão
wire botao_db;
reg botao_pulso;
reg botao_anterior;
wire escreve_input;
reg pronto_para_novo_input;

//Sinais do PC
wire [31:0] entrada_pc;
wire [31:0] pc;
wire [31:0] pc_prox;
wire stall_pc;
wire _botao_pressionado;

// Controle do sistema operacional
wire modo_usuario;
wire[2:0] causa;
wire[31:0] epc;
	 
wire trap_encerramento;
wire halt_kernel;
wire _sinalSYSCALL;

// Fase 6A.2b: início de programa de usuário pelo kernel (opcode 45).
wire sinalIniciarUsuario;
wire sinalERET;
wire iniciar_usuario;
wire aceitar_interrupcao;
wire retorno_eret;
wire em_tratador_interrupcao;

// Fase 6A.2a: interface observável do temporizador.
wire instrucao_concluida;
wire interrupcao_pendente;
wire [31:0] contador_instrucoes_quantum;

// Fase 6B.2: interface de salvamento/restauração de contexto.
wire [5:0] indice_banco_contexto;
wire [31:0] dado_banco_contexto;
wire [31:0] dado_restauracao_contexto;
wire habilita_restauracao_banco;
wire bloquear_cpu_contexto;
wire aguardar_eret_contexto;
wire retorno_contexto_pronto;
wire [31:0] pc_contexto_salvo;
	wire [31:0] pc_retorno_contexto;
	wire processo_atual;
	wire processo_destino;
	wire [7:0] trocas_realizadas;
wire contexto_salvo_valido;
wire [3:0] estado_contexto;
wire stall_cpu_total;
wire stall_controle;

// Fase 6D: estados do escalonador e continuidade após HALT de usuário.
wire proximo_processo_rr;
wire destino_rr_valido;
wire outro_processo_pronto;
wire continuar_apos_encerramento;
wire todos_processos_finalizados;
wire [1:0] estado_processo_0;
wire [1:0] estado_processo_1;
// CONFIG_SLOTS usa opcode 40 e só altera estado no kernel em repouso.
reg politica_configurada;
reg rodada_iniciada;
reg inicio_config_bloqueado;
reg partida_config_disponivel;
wire configuracao_segura;
wire config_instrucao;
wire config_aceita;
wire config_invalida;
wire permitir_quantum;
wire irq_quantum_efetiva;

// Endereço provisório do tratador de encerramento
localparam[31:0] ENDERECO_TRATADOR = 32'd32; // encerramento
localparam[31:0] ENDERECO_TRATADOR_IRQ = 32'd40; // temporizador

//Sinais da memória de instruções
wire [31:0] instrucao;

// Etapa 5B: BIOS em execução com comandos de boot
wire [31:0] instrucao_bios;
wire [31:0] instrucao_ram;
wire modo_boot;
wire boot_concluido;
wire boot_erro;
wire reiniciar_pc;
wire carga_pronta;
wire solicitar_carga_bios;
wire finalizar_boot_bios;
wire stall_boot;

wire habilita_consulta_hd;
wire [12:0] consulta_hd_endereco;
wire hd_para_carregador;
wire iniciar_carga;
wire [12:0] origem_hd;
wire [10:0] destino_ram;
wire [11:0] quantidade;
wire habilita_leitura_hd_carregador;
wire [12:0] carregador_hd_endereco;
wire habilita_leitura_hd;
wire [12:0] hd_endereco;
wire [31:0] hd_dado;
wire habilita_escrita_ram;
wire [10:0] endereco_escrita_ram;
wire [31:0] dado_escrita_ram;
wire carregador_ocupado;
wire carregador_concluido;
wire carregador_erro;

//Sinais da unidade de controle
wire _ehBranch, _memParaReg, _escreveMem, _leMem;
wire _origULA1, _origULA2, _somaZero;
wire _escritaReg, _origemRS, _origemRT, _origemEsc;
wire _ehJAL, _jumpReg, _jump, _dadoMem, _sinalNOP, _sinalHALT, _sinalSTALL;
wire _atualiza;
wire [3:0] _controleULA;
wire [1:0] _origemExt;

//Sinal do módulo de entrada
wire [14:0] _saida_moduloEntrada;

//Sinais do extensor
wire [31:0] _saidaExtensor;

//Sinais do banco de registradores
wire [5:0] saida_rs;
wire [5:0] saida_rt;
wire [31:0] valor_reg1, valor_reg2;
wire [31:0] dado_MUX_jal;
wire [31:0] dado_para_escrita;

wire ehInput;
wire ehOutput;

wire confirma_output;
wire confirma_io;

wire permite_escrita_final;
wire atualiza_display;

//Sinais do módulo de saída
wire [3:0] valor_display1;
wire [3:0] valor_display2;
wire [3:0] valor_display3;
wire [3:0] valor_display4;
wire [3:0] valor_display5;
wire [3:0] valor_display6;
wire [3:0] valor_display7;
wire [3:0] valor_display8;

//Sinais para os decodificadores BCD
wire [0:6] w_display1;
wire [0:6] w_display2;
wire [0:6] w_display3;
wire [0:6] w_display4;
wire [0:6] w_display5;
wire [0:6] w_display6;
wire [0:6] w_display7;
wire [0:6] w_display8;

//Sinais da ULA
wire [31:0] def_entradaULA;
wire [31:0] ULA_A;
wire [31:0] ULA_B;
wire [31:0] resultado_ula;
wire _sinalZero;

//Sinais de controle de fluxo
wire sinal_branch;
wire [31:0] saida_jumpR;
wire [31:0] saida_jump;
wire [31:0] endereco_branch;

//Sinais da memória de dados
wire [31:0] dado_escrita_memoria;
wire [31:0] leitura_memoria_dados;
wire [31:0] dado_banco;

`ifdef SIMULATION
    localparam integer DEBOUNCE_COUNT_MAX = 5;
`else
    localparam integer DEBOUNCE_COUNT_MAX = 50000;
`endif

/* Instanciação dos módulos em ordem lógica */

assign config_instrucao = (instrucao[31:26] == 6'd40);
assign configuracao_segura = reset && boot_concluido && !modo_boot && !boot_erro &&
    !modo_usuario && !em_tratador_interrupcao && !rodada_iniciada && !interrupcao_pendente &&
    estado_contexto == 4'd0 && !stall_cpu_total && !halt_kernel &&
    HABILITAR_ROUND_ROBIN != 0 && HABILITAR_TROCA_PROCESSOS != 0;
assign config_aceita = config_instrucao && configuracao_segura &&
    instrucao[25:2] == 0 && instrucao[1:0] != 0;
assign config_invalida = config_instrucao && configuracao_segura &&
    (instrucao[25:2] != 0 || instrucao[1:0] == 0);
assign permitir_quantum = !politica_configurada || outro_processo_pronto;
assign irq_quantum_efetiva = interrupcao_pendente && permitir_quantum;
always @(posedge _clk_1MHz or negedge reset) begin
    if (!reset) begin
        politica_configurada <= 1'b0;
        rodada_iniciada <= 1'b0;
        inicio_config_bloqueado <= 1'b0;
        partida_config_disponivel <= 1'b0;
    end else begin
        if (config_aceita) begin
            politica_configurada <= 1'b1;
            inicio_config_bloqueado <= 1'b0;
            partida_config_disponivel <= 1'b1;
        end else if (config_invalida)
            inicio_config_bloqueado <= 1'b1;
        if (iniciar_usuario) begin
            rodada_iniciada <= 1'b1;
            partida_config_disponivel <= 1'b0;
        end
        else if (trap_encerramento && !continuar_apos_encerramento)
            rodada_iniciada <= 1'b0;
    end
end


	 

/* Divisor de frequência (50 MHz -> 1 MHz) */
divisorDeFrequencia divisor (
	 .clk_50MHz(clk),
	 .reset(reset),
	 .clk_1MHz(_clk_1MHz)
);

// CPU avança normalmente na BIOS, exceto durante o BOOTLOAD
// que só termina quando o controlador conclui a transferência.
localparam [25:0] ID_BOOT = PROGRAMA_BOOT;

assign solicitar_carga_bios = modo_boot &&
    (instrucao[31:26] == 6'd44) && (instrucao[25:0] == ID_BOOT);
assign finalizar_boot_bios = modo_boot &&
    (instrucao[31:26] == 6'd42);
assign stall_boot = solicitar_carga_bios && !carga_pronta;
assign stall_pc = stall_boot | (_sinalSTALL & ~confirma_io);

// Etapa 6A.3: evento de progresso da CPU.
// IRQ pendente impede contar a instrução apresentada no EPC.
// Ainda limitado a instruções simples/sem pipeline neste teste.
// A CPU escreve registradores na borda negativa; na positiva
// o PC pode avançar. Essa aproximação deve ser refinada antes
// do atendimento de IRQ, sobretudo para branches e instruções
// com efeitos colaterais.
assign instrucao_concluida =
    reset &&
    boot_concluido &&
    !modo_boot &&
    !boot_erro &&
    !stall_pc &&
    !halt_kernel &&
    !trap_encerramento &&
    !aceitar_interrupcao &&
    !retorno_eret &&
    !stall_cpu_total &&
    (instrucao[31:26] != 6'd35); // HALT

// Etapa 6A.3: temporizador reconhecido pelo controle de interrupção.
// A detecção de conclusão permanece preliminar para instruções
// complexas (desvios, IO, traps); o teste usa LOADIM/ADDI/HALT.
TemporizadorQuantum #(
    .QUANTUM(QUANTUM_USUARIO)
) temporizador_quantum (
    .clk(_clk_1MHz),
    .reset_n(reset),
    .modo_usuario(modo_usuario),
    .instrucao_concluida(instrucao_concluida),
    // Zera o quantum ao atender IRQ ou ao trocar de processo por HALT.
    .reconhecer_interrupcao(aceitar_interrupcao |
        (trap_encerramento && continuar_apos_encerramento)),
    .permitir_quantum(permitir_quantum),
    .limpar_quantum(config_aceita),
    .interrupcao_pendente(interrupcao_pendente),
    .contador_instrucoes(contador_instrucoes_quantum)
);

// O escalonador só decide qual processo está apto a executar.
// A cópia de registradores continua a cargo do gerenciadorContextos.
generate
    if (HABILITAR_ROUND_ROBIN != 0) begin : rr_ativo
        escalonadorRoundRobin escalonador (
            .clk(_clk_1MHz),
            .reset_n(reset),
            .processo_atual(processo_atual),
            .processo_destino(processo_destino),
            .confirmar_retorno(retorno_eret),
            .encerrar_processo(trap_encerramento),
            .configurar(config_aceita),
            .mascara_config(instrucao[1:0]),
            .proximo_processo(proximo_processo_rr),
            .destino_disponivel(destino_rr_valido),
            .outro_processo_pronto(outro_processo_pronto),
            .todos_finalizados(todos_processos_finalizados),
            .estado_processo_0(estado_processo_0),
            .estado_processo_1(estado_processo_1)
        );
    end
    else begin : rr_desativado
        assign proximo_processo_rr = ~processo_atual;
        assign destino_rr_valido = 1'b1;
        assign outro_processo_pronto = 1'b0;
        assign todos_processos_finalizados = 1'b0;
        assign estado_processo_0 = 2'd1;
        assign estado_processo_1 = 2'd0;
    end
endgenerate

// Se outro processo está pronto, HALT de usuário não encerra a CPU.
assign continuar_apos_encerramento =
    (HABILITAR_ROUND_ROBIN != 0) && outro_processo_pronto;

// Fase 6B.2: bloqueia ERET enquanto a restauração não terminou.
// O moduloPC continua sem alterações; apenas recebe STALL adicional.
assign aguardar_eret_contexto =
    ((HABILITAR_CONTEXTO != 0) || (HABILITAR_TROCA_PROCESSOS != 0)) &&
    em_tratador_interrupcao && sinalERET && !retorno_contexto_pronto;
assign stall_cpu_total = stall_pc | bloquear_cpu_contexto | aguardar_eret_contexto;

// O controle de IRQ não pode depender da confirmação autorizada pela IRQ.
// IN/OUT mantém o STALL no controle mesmo no ciclo de confirmação:
// conclui o I/O uma única vez e atende a IRQ pendente no próximo PC.
// Para as demais instruções este sinal equivale a stall_cpu_total.
assign stall_controle = stall_boot | _sinalSTALL |
    bloquear_cpu_contexto | aguardar_eret_contexto;

generate
    if ((HABILITAR_CONTEXTO != 0) || (HABILITAR_TROCA_PROCESSOS != 0)) begin : contexto_ativo
        gerenciadorContextos #(
            .TROCAR_PROCESSOS(HABILITAR_TROCA_PROCESSOS),
            .ESCALONAMENTO_EXTERNO(HABILITAR_ROUND_ROBIN),
            .PC_INICIAL_PROCESSO_0(32'd64),
            .PC_INICIAL_PROCESSO_1(32'd128)
        ) gerenciador_contextos (
            .clk(_clk_1MHz),
            .reset_n(reset),
            .configurar(config_aceita),
            .processo_inicial_config(!instrucao[0] && instrucao[1]),
            .solicitar_salvamento(aceitar_interrupcao),
            .encerramento_para_troca(trap_encerramento && continuar_apos_encerramento),
            .processo_escolhido_rr(proximo_processo_rr),
            .solicitar_restauracao(aguardar_eret_contexto),
            .retorno_eret_executado(retorno_eret),
            .pc_para_salvar(epc),
            .indice_banco(indice_banco_contexto),
            .dado_lido_banco(dado_banco_contexto),
            .habilita_restauracao_banco(habilita_restauracao_banco),
            .dado_restauracao_banco(dado_restauracao_contexto),
            .bloquear_cpu(bloquear_cpu_contexto),
            .retorno_pronto(retorno_contexto_pronto),
            .pc_contexto_salvo(pc_contexto_salvo),
            .pc_retorno_contexto(pc_retorno_contexto),
            .contexto_valido(contexto_salvo_valido),
            .processo_atual(processo_atual),
            .processo_destino(processo_destino),
            .trocas_realizadas(trocas_realizadas),
            .estado_debug(estado_contexto)
        );
    end
    else begin : contexto_desativado
        assign indice_banco_contexto = 6'd0;
        assign dado_restauracao_contexto = 32'd0;
        assign habilita_restauracao_banco = 1'b0;
        assign bloquear_cpu_contexto = 1'b0;
        assign retorno_contexto_pronto = 1'b1;
        assign pc_contexto_salvo = epc;
        assign pc_retorno_contexto = epc;
        assign processo_atual = 1'b0;
        assign processo_destino = 1'b0;
        assign trocas_realizadas = 8'd0;
        assign contexto_salvo_valido = 1'b0;
        assign estado_contexto = 4'd0;
    end
endgenerate

// Apenas o kernel, após o boot e sem STALL, pode executar
// INICIAR_USUARIO. Seu campo imediato26 indica o PC de destino.
assign iniciar_usuario =
    sinalIniciarUsuario &&
    reset && boot_concluido && !modo_boot && !boot_erro &&
    !modo_usuario && !halt_kernel && !inicio_config_bloqueado &&
    (politica_configurada ? (!stall_cpu_total && partida_config_disponivel) : !stall_pc);

/* Módulo PC */
moduloPC PC (
    .clk(_clk_1MHz),
    .reset(reset),

    .sinalHALT(halt_kernel),
    .sinalSTALL(stall_cpu_total),

    .entrada_pc(entrada_pc),

    // Prioridade: boot > IRQ > encerramento > ERET > início usuário.
    .redirecionar_pc(reiniciar_pc | aceitar_interrupcao |
                     trap_encerramento | retorno_eret | iniciar_usuario),
    .endereco_redirecionamento(
        reiniciar_pc ? 32'd0 :
        aceitar_interrupcao ? ENDERECO_TRATADOR_IRQ :
        trap_encerramento ?
            (continuar_apos_encerramento ? 32'd41 : ENDERECO_TRATADOR) :
        retorno_eret ? pc_retorno_contexto :
        politica_configurada ? (processo_atual ? 32'd128 : 32'd64) : {6'd0, instrucao[25:0]}
    ),

    .pc(pc)
);

/* Somador do PC */
somador1 somador1 (
    .pc(pc),
    .pc_prox(pc_prox)
);

/* RAM de instruções: uma única instância, compartilhada com o carregador */
memoriaInstrucoes #(
    .DATA_WIDTH(32),
    .ADDR_WIDTH(11),
    .INIT_FILE("")
) memoria_instrucoes (
    .clk(_clk_1MHz),
    .valor_pc(pc),
    .instrucao(instrucao_ram),
    .habilita_escrita(habilita_escrita_ram),
    .endereco_escrita(endereco_escrita_ram),
    .dado_escrita(dado_escrita_ram)
);

// Na Etapa 5B, a consulta só inicia após BOOTLOAD executado na CPU.
ControladorBoot #(
    .ID_PROGRAMA(PROGRAMA_BOOT)
) controlador_boot (
    .clk(_clk_1MHz),
    .reset_n(reset),
    .solicitar_carga_bios(solicitar_carga_bios),
    .finalizar_boot_bios(finalizar_boot_bios),
	 .habilita_consulta_hd(habilita_consulta_hd),
	 .endereco_consulta_hd(consulta_hd_endereco),
	 .dado_hd(hd_dado),
    .hd_para_carregador(hd_para_carregador),
    .iniciar_carga(iniciar_carga),
    .origem_hd(origem_hd),
    .destino_ram(destino_ram),
    .quantidade(quantidade),
    .carregador_concluido(carregador_concluido),
    .carregador_erro(carregador_erro),
    .modo_boot(modo_boot),
    .boot_concluido(boot_concluido),
    .boot_erro(boot_erro),
    .carga_pronta(carga_pronta),
    .reiniciar_pc(reiniciar_pc)
);

assign habilita_leitura_hd = hd_para_carregador
    ? habilita_leitura_hd_carregador
    : habilita_consulta_hd;

assign hd_endereco = hd_para_carregador
    ? carregador_hd_endereco
    : consulta_hd_endereco;

HDSimulado #(
    .INIT_FILE(HD_INIT_FILE)
) hd_simulado (
    .clk(_clk_1MHz),
    .leitura_habilitada(habilita_leitura_hd),
    .endereco(hd_endereco),
    .dado_leitura(hd_dado)
);

carregadorProgramas carregador (
    .clk(_clk_1MHz),
    .reset_n(reset),
    .iniciar(iniciar_carga),
    .origem_hd(origem_hd),
    .destino_ram(destino_ram),
    .quantidade(quantidade),
    .habilita_leitura_hd(habilita_leitura_hd_carregador),
    .endereco_leitura_hd(carregador_hd_endereco),
    .dado_lido_hd(hd_dado),
    .habilita_escrita_ram(habilita_escrita_ram),
    .endereco_escrita_ram(endereco_escrita_ram),
    .dado_escrita_ram(dado_escrita_ram),
    .ocupado(carregador_ocupado),
    .concluido(carregador_concluido),
    .erro(carregador_erro)
);

BiosROM #(
	.ID_BOOT(ID_BOOT)
) bios (
    .endereco(pc),
    .instrucao(instrucao_bios)
);

SeletorInstrucoes seletor (
    .modo_boot(modo_boot),
    .instrucao_bios(instrucao_bios),
    .instrucao_ram(instrucao_ram),
    .instrucao_cpu(instrucao)
);

/* Debounce do botão */
moduloDebounce #(
    .COUNT_MAX(DEBOUNCE_COUNT_MAX)   // 50 ms em 1 MHz (hardware)
) db_botao (
    .clk(_clk_1MHz),
    .reset(reset),
    .botao_in(botao),
    .botao_out(botao_db)
);

/* Lógica de entrada/saída com botão */

assign ehInput  = (instrucao[31:26] == 6'b100100); 
assign ehOutput = _atualiza;

assign escreve_input = ehInput & botao_pulso & ~aceitar_interrupcao & ~bloquear_cpu_contexto;
assign confirma_output = ehOutput & botao_pulso & ~aceitar_interrupcao & ~bloquear_cpu_contexto;

assign confirma_io = escreve_input | confirma_output;

assign atualiza_display = ehOutput & botao_pulso & ~modo_boot & ~aceitar_interrupcao & ~bloquear_cpu_contexto;

always @(posedge _clk_1MHz or negedge reset) begin
    if (!reset) begin
        botao_anterior <= 1'b1;
        botao_pulso <= 1'b0;
        pronto_para_novo_input <= 1'b1;
    end
    else begin
        botao_pulso <= 1'b0;

        // Rearma quando o botão for solto
        if (botao_db == 1'b1)
            pronto_para_novo_input <= 1'b1;

        // Gera um pulso só na borda de descida, e só se estiver armado
        if (pronto_para_novo_input && botao_anterior && ~botao_db) begin
            botao_pulso <= 1'b1;
            pronto_para_novo_input <= 1'b0;
        end

        botao_anterior <= botao_db;
    end
end

// A BIOS pode executar instruções normais, como loadIM.
// BOOTLOAD/BOOTEND não escrevem registradores (default seguro da UC).
assign permite_escrita_final =
    (ehInput ? (_escritaReg & escreve_input) : _escritaReg) &
    ~aceitar_interrupcao & ~bloquear_cpu_contexto & ~aguardar_eret_contexto; // IRQ/contexto

/* Unidade de controle */
unidadeDeControle unid_controle (
    .opcode(instrucao[31:26]),
    .ehBranch(_ehBranch),
    .memParaReg(_memParaReg),
    .escreveMem(_escreveMem),
    .leMem(_leMem),
    .controleULA(_controleULA),
    .origULA1(_origULA1),
    .origULA2(_origULA2),
    .somaZero(_somaZero),
    .escritaReg(_escritaReg),
    .origemRS(_origemRS),
    .origemRT(_origemRT),
    .origemExt(_origemExt),
    .origemEsc(_origemEsc),
    .ehJAL(_ehJAL),
    .jumpReg(_jumpReg),
    .jump(_jump),
    .dadoMem(_dadoMem),
    .sinalNOP(_sinalNOP),
    .sinalHALT(_sinalHALT),
	 .sinalSTALL(_sinalSTALL),
	 .sinalSYSCALL(_sinalSYSCALL),
		.sinalIniciarUsuario(sinalIniciarUsuario), // Fase 6A.2b
	.sinalERET(sinalERET), // Fase 6A.3
	 .atualiza(_atualiza)
);

/* Controle de encerramento */
controleEncerramento controle_fim (
    .clk(_clk_1MHz),
    .reset(reset),

    // Disparo real pela instrução privilegiada INICIAR_USUARIO.
    .iniciar_usuario(iniciar_usuario),

    .opcode(instrucao[31:26]),
    .imediato26(instrucao[25:0]),
    .pc_atual(pc),

    .instrucao_valida(1'b1),
    .stall_instrucao(stall_controle),
    .interrupcao_pendente(irq_quantum_efetiva),
    .sinalERET(sinalERET & retorno_contexto_pronto),
    .continuar_apos_encerramento(continuar_apos_encerramento),

    .modo_usuario(modo_usuario),
    .causa(causa),
    .epc(epc),
    .em_tratador_interrupcao(em_tratador_interrupcao),
    .aceitar_interrupcao(aceitar_interrupcao),
    .retorno_eret(retorno_eret),

    .trap_encerramento(trap_encerramento),
    .halt_kernel(halt_kernel)
);

/* Módulo de entrada */
moduloEntrada entradaProcessador (
	 .switches(_switches),
	 .saida_moduloEntrada(_saida_moduloEntrada)
);

/* Extensor de sinal */
extensorDeSinal extensorDeSinal (
    .entrada26bits(instrucao[25:0]),
    .entrada20bits(instrucao[19:0]),
    .entrada14bits(instrucao[13:0]),
	 .entradaModuloIN(_saida_moduloEntrada),
    .origemExt(_origemExt),
    .saidaExtensor(_saidaExtensor)
);

/* MUX para endereço RS */
MUXReg mux_entradaRS (  // MUX de 6 bits
    .entrada_0(instrucao[19:14]),
    .entrada_1(instrucao[25:20]),
    .sel(_origemRS),
    .saida(saida_rs)
);

/* MUX para endereço RT */
MUXReg mux_entradaRT (
    .entrada_0(instrucao[13:8]),
    .entrada_1(instrucao[19:14]),
    .sel(_origemRT),
    .saida(saida_rt)
);

/* Banco de registradores */
bancoDeRegistradores banco_reg (
    .clk(_clk_1MHz),
    .reset(reset),
    .sinalNOP(_sinalNOP),
    .sinalJAL(_ehJAL & ~bloquear_cpu_contexto & ~aguardar_eret_contexto),
    .permite_escrita(permite_escrita_final),
    .endereco_leitura1(saida_rs),
    .endereco_leitura2(saida_rt),
    .endereco_escrita(instrucao[25:20]),
    .dado_escrita(dado_para_escrita),
    .dado_lido1(valor_reg1),
    .dado_lido2(valor_reg2),
    // Porta dedicada ao contexto (também conectada no modo legado).
    .indice_contexto(indice_banco_contexto),
    .dado_contexto_lido(dado_banco_contexto),
    .habilita_restauracao_contexto(habilita_restauracao_banco),
    .dado_contexto_restaurar(dado_restauracao_contexto)
);

/* Módulo de saída */
moduloSaida saidaProcessador (
	 .saida(valor_reg1),
	 .display1(valor_display1),
	 .display2(valor_display2),
	 .display3(valor_display3),
	 .display4(valor_display4),
	 .display5(valor_display5),
	 .display6(valor_display6),
	 .display7(valor_display7),
	 .display8(valor_display8)
);

/* Decodificadores para cada display */

DecodificadorBCD display1 (
	 .clk(_clk_1MHz),
	 .reset(reset),
	 .numero(valor_display1),
	 .atualiza(atualiza_display),
	 .segmentos(w_display1)
);

DecodificadorBCD display2 (
	 .clk(_clk_1MHz),
	 .reset(reset),
	 .numero(valor_display2),
	 .atualiza(atualiza_display),
	 .segmentos(w_display2)
);

DecodificadorBCD display3 (
	 .clk(_clk_1MHz),
	 .reset(reset),
	 .numero(valor_display3),
	 .atualiza(atualiza_display),
	 .segmentos(w_display3)
);

DecodificadorBCD display4 (
	 .clk(_clk_1MHz),
	 .reset(reset),
	 .numero(valor_display4),
	 .atualiza(atualiza_display),
	 .segmentos(w_display4)
);

DecodificadorBCD display5 (
	 .clk(_clk_1MHz),
	 .reset(reset),
	 .numero(valor_display5),
	 .atualiza(atualiza_display),
	 .segmentos(w_display5)
);

DecodificadorBCD display6 (
	 .clk(_clk_1MHz),
	 .reset(reset),
	 .numero(valor_display6),
	 .atualiza(atualiza_display),
	 .segmentos(w_display6)
);

DecodificadorBCD display7 (
	 .clk(_clk_1MHz),
	 .reset(reset),
	 .numero(valor_display7),
	 .atualiza(atualiza_display),
	 .segmentos(w_display7)
);

DecodificadorBCD display8 (
	 .clk(_clk_1MHz),
	 .reset(reset),
	 .numero(valor_display8),
	 .atualiza(atualiza_display),
	 .segmentos(w_display8)
);

/* MUX para dado JAL */
MUX mux_JAL (
    .entrada_0(dado_banco),
    .entrada_1(pc_prox),
    .sel(_ehJAL),
    .saida(dado_MUX_jal)
);

/* MUX para escrita no banco */
MUX escrita_banco (
    .entrada_0(_saidaExtensor),
    .entrada_1(dado_MUX_jal),
    .sel(_origemEsc),
    .saida(dado_para_escrita)
);

/* MUX para entrada A da ULA */
MUX origemULA1 (
    .entrada_0(valor_reg1),
    .entrada_1(valor_reg2),
    .sel(_origULA1),
    .saida(def_entradaULA)
);

/* MUX especial para entrada A (somaZero) */
MUX0 entradaA_ULA (
    .entrada_0(def_entradaULA),
    .sel(_somaZero),
    .saida(ULA_A)
);

/* MUX para entrada B da ULA */
MUX entradaB_ULA (
    .entrada_0(valor_reg2),
    .entrada_1(_saidaExtensor),
    .sel(_origULA2),
    .saida(ULA_B)
);

/* ULA */
ula ula (
    .A(ULA_A),
    .B(ULA_B),
    .controleULA(_controleULA),
    .resultado(resultado_ula),
    .sinalZero(_sinalZero)
);

/* Lógica de branch */
assign sinal_branch = _ehBranch & _sinalZero;

/* MUX para Jump Register */
MUX mux_jumpR (
    .entrada_0(_saidaExtensor),
    .entrada_1(valor_reg1),
    .sel(_jumpReg),
    .saida(saida_jumpR)
);

/* MUX para Jump */
MUX mux_jump (
    .entrada_0(pc_prox),
    .entrada_1(saida_jumpR),
    .sel(_jump),
    .saida(saida_jump)
);

/* Somador de branch */
somadorBranch endbranch (
    .entradaPC(pc_prox),
    .entradaBranch(_saidaExtensor),
    .saida(endereco_branch)
);

/* MUX final para PC */
MUX retorno_pc (
    .entrada_0(saida_jump),
    .entrada_1(endereco_branch),
    .sel(sinal_branch),
    .saida(entrada_pc)
);

/* MUX para escrita na memória */
MUX escrita_memoria (
    .entrada_0(valor_reg1),
    .entrada_1(valor_reg2),
    .sel(_dadoMem),
    .saida(dado_escrita_memoria)
);

/* Memória de dados */
MemoriaDados memoriaDeDados (
    .clk(_clk_1MHz),
	 .clk_50MHz(clk),
	 .reset(reset),
    .escritaMem(_escreveMem & ~modo_boot & ~aceitar_interrupcao & ~bloquear_cpu_contexto & ~aguardar_eret_contexto),
    .leituraMem(_leMem),
    .dado_escrita(dado_escrita_memoria),
    .endereco(resultado_ula),
    .dado_leitura(leitura_memoria_dados)
);

/* MUX para dado do banco */
MUX mem_reg (
    .entrada_0(resultado_ula),
    .entrada_1(leitura_memoria_dados),
    .sel(_memParaReg),
    .saida(dado_banco)
);

always @(*) begin
    _display1 = w_display1;
	 _display2 = w_display2;
	 _display3 = w_display3;
	 _display4 = w_display4;
	 _display5 = w_display5;
	 _display6 = w_display6;
	 _display7 = w_display7;
	 _display8 = w_display8;
end

endmodule
