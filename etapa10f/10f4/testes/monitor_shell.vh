    // Medições idênticas para a referência 10E e o kernel compilado.
    `define RAM_SHELL dut.processador.memoriaDeDados
    `define REGS_SHELL dut.processador.banco_reg.registradores
    integer ks_ciclo = 0, ks_ultimo_id = -1, ks_publicacao = -1;
    integer ks_final = -1, ks_primeira_tela = -1, ks_fim_clique = -1, ks_partida = -1;
    integer ks_quantidade = -1, ks_primeiro_id = -1, ks_menu = -1;
    integer ks_selecao = 0, ks_apresentacao = 0, ks_piso = 255;
    reg [255:0] ks_dados = 0;

    always @(posedge cpu) begin
        ks_ciclo = ks_ciclo + 1;
        if (`CPU.boot_concluido && !`CPU.modo_usuario && !`CPU.em_tratador_interrupcao) begin
            if (`CPU.menu_entrada_confirmada && dut.fase == 1) begin
                ks_ultimo_id = -1; ks_publicacao = -1; ks_final = -1;
                ks_primeira_tela = -1; ks_fim_clique = -1; ks_partida = -1;
                ks_selecao = 0; ks_apresentacao = 0;
                ks_quantidade = ks_ciclo; ks_primeiro_id = -1; ks_menu = -1;
            end
            if (ks_quantidade != -1 && ks_primeiro_id == -1 && dut.fase == 2 && `CPU.ehInput)
                ks_primeiro_id = ks_ciclo;
            if (`CPU.menu_entrada_confirmada && dut.fase == 2 && dut.dados[3:0] == n-1)
                ks_ultimo_id = ks_ciclo;
            if (`CPU.config_aceita) ks_publicacao = ks_ciclo;
            if (`CPU.instrucao_concluida && !`CPU.ehInput && !`CPU.ehOutput) begin
                if (ks_final == -1) ks_selecao = ks_selecao + 1;
                else ks_apresentacao = ks_apresentacao + 1;
            end
            if (ks_final != -1 && ks_primeira_tela == -1 &&
                ((dut.fase == 5 && `CPU.mostrar_output) ||
                 ((dut.fase == 6 || dut.fase == 7) && `CPU.ehInput)))
                ks_primeira_tela = ks_ciclo;
            if (`CPU.menu_entrada_confirmada && dut.fase == 8) ks_fim_clique = ks_ciclo;
            if (ks_fim_clique != -1 && ks_menu == -1 && dut.fase == 1 && `CPU.ehInput)
                ks_menu = ks_ciclo;
        end
        if (`CPU.trap_encerramento && !`CPU.continuar_apos_encerramento) ks_final = ks_ciclo;
        if (`CPU.iniciar_usuario) ks_partida = ks_ciclo;
    end

    always @(negedge cpu) begin
        if (`CPU.boot_concluido && !`CPU.modo_usuario && !`CPU.em_tratador_interrupcao) begin
            if (`CPU.instrucao[31:26] == 11 && `CPU.instrucao[25:20] == 61 &&
                `CPU.resultado_ula < ks_piso)
                ks_piso = `CPU.resultado_ula;
            if ((`RAM_SHELL.escrever_cpu || (`CPU._leMem && `CPU.load_ativo)) &&
                `CPU.endereco_memoria <= 255 &&
                !(`CPU.instrucao[31:26] >= 20 && `CPU.instrucao[19:14] == 61))
                ks_dados[`CPU.endereco_memoria] = 1;
        end
    end

    task medir_shell;
        begin
            if (ks_ultimo_id < 0 || ks_publicacao < 0 || ks_partida < 0 || ks_final < 0 ||
                ks_primeira_tela < 0 || ks_fim_clique < 0 || ks_primeiro_id < 0 || ks_menu < 0)
                $fatal(1, "Marcador de tempo ausente");
            $display("PERFIL n=%0d saidas=%0d quantidade_id=%0d id_publicar=%0d publicar_usuario=%0d trap_tela=%0d fim_menu=%0d selecao_instrucoes=%0d apresentacao_instrucoes=%0d dados=%0d pilha=%0d",
                n, esperado, ks_primeiro_id-ks_quantidade, ks_publicacao-ks_ultimo_id, ks_partida-ks_publicacao,
                ks_primeira_tela-ks_final, ks_menu-ks_fim_clique, ks_selecao, ks_apresentacao,
                $countones(ks_dados), 255-ks_piso);
        end
    endtask
