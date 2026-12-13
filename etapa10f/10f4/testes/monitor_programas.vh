    // Acrescentado à bancada integrada 10F.3 sem substituir seus monitores.
    integer kernel_main, kernel_retomar, kernel_estatico;
    integer kernel_menu = 0, kernel_retomadas = 0, kernel_piso = 255;
    integer kernel_metas = 0, kernel_valores = 0, kernel_indice = 0, kernel_pid;
    integer kernel_total = 0, kernel_i;

    initial begin
        if (!$value$plusargs("kernel_main=%d", kernel_main) ||
            !$value$plusargs("kernel_retomar=%d", kernel_retomar) ||
            !$value$plusargs("ultimo_estatico=%d", kernel_estatico))
            $fatal(1, "Mapa de ligacao/dados ausente");
    end

    task conferir_kernel_final;
      begin
        for (kernel_i=0;kernel_i<n;kernel_i=kernel_i+1)
            kernel_total = kernel_total + `RAM.quantidade_saida[kernel_i];
        if (kernel_retomadas != 1 || kernel_menu != 2 || kernel_metas != n ||
            kernel_valores != kernel_total)
            $fatal(1, "Ciclo kernel menu=%0d retomadas=%0d meta=%0d valores=%0d total=%0d",
                   kernel_menu, kernel_retomadas, kernel_metas, kernel_valores, kernel_total);
        $display("KERNEL PILHA %0d META %0d RESULTADOS %0d", 255-kernel_piso, kernel_metas, kernel_valores);
      end
    endtask

    task conferir_sessao;
        integer i;
        begin
            if (`RAM.mem[16] !== ((1 << n) - 1)) $fatal(1, "Mascara persistente divergente");
            for (i=0;i<n;i=i+1)
                if (`RAM.mem[17+i] !== ids[i]) $fatal(1, "Sessao divergente PID=%0d", i);
        end
    endtask

    always @(posedge cpu) begin
        if (`CPU.iniciar_usuario) conferir_sessao();
        if (`CPU.retorno_eret && `CPU.pc != 41) $fatal(1, "ERET fora do vetor 41");
        if (`CPU.boot_concluido && !`CPU.modo_usuario && !`CPU.em_tratador_interrupcao) begin
            if (opcode == 38 || `CPU.halt_kernel) $fatal(1, "Saida inesperada do kernel");
            if (`CPU.pc == 32) conferir_sessao();
            if (`CPU.pc == kernel_retomar || `CPU.pc == kernel_main) begin
                if (`REGS[61] !== 32'd255 || `REGS[60] !== 32'd0)
                    $fatal(1, "SP/FP na entrada do kernel PC=%0d", `CPU.pc);
                if (`CPU.pc == kernel_retomar) begin
                    kernel_retomadas = kernel_retomadas + 1;
                    conferir_sessao();
                end else kernel_menu = kernel_menu + 1;
            end
        end
    end

    always @(negedge cpu) begin
        if (`CPU.boot_concluido && !`CPU.modo_usuario && !`CPU.em_tratador_interrupcao &&
            !`CPU.rodada_iniciada) begin
            if (`CPU.falha_dados) $fatal(1, "Acesso fisico invalido do kernel");
            if (opcode == 11 && `CPU.instrucao[25:20] == 61 && `CPU.resultado_ula < kernel_piso)
                kernel_piso = `CPU.resultado_ula;
            if (`RAM.escrever_cpu || (`CPU._leMem && `CPU.load_ativo)) begin
                if (pilha) begin
                    if (endereco <= kernel_estatico || endereco > 255)
                        $fatal(1, "Colisao da pilha do kernel END=%0d", endereco);
                end else if (endereco > kernel_estatico) begin
                    if (`RAM.escrever_cpu || !rodada_terminou || endereco < 256 || endereco > 905)
                        $fatal(1, "Acesso ao buffer fora da apresentacao END=%0d", endereco);
                    if (endereco >= 896) begin
                        if (kernel_metas >= n || endereco !== 896+kernel_metas ||
                            (kernel_metas != 0 && kernel_indice != `RAM.quantidade_saida[kernel_metas-1]))
                            $fatal(1, "Metadado inesperado END=%0d", endereco);
                        kernel_metas = kernel_metas + 1;
                        kernel_indice = 0;
                    end else begin
                        kernel_pid = kernel_metas-1;
                        if (kernel_pid < 0 || kernel_indice >= `RAM.quantidade_saida[kernel_pid] ||
                            endereco !== 256+64*kernel_pid+kernel_indice)
                            $fatal(1, "Leitura fora da ordem ou contagem END=%0d", endereco);
                        kernel_indice = kernel_indice + 1;
                        kernel_valores = kernel_valores + 1;
                    end
                end
            end
        end
    end
