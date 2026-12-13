# Etapa 10F.4 — Kernel definitivo em C-

O kernel compilado em C- iniciou pela BIOS da 10E, despachou os executáveis aprovados da 10F.3, retomou pelo vetor 32 e apresentou os resultados antes de voltar ao menu. A lógica de seleção, persistência da sessão, publicação, leitura de buffers e apresentação está em C-. A ligação Assembly fornece os vetores e a inicialização de contexto. [Fonte C-](fontes/kernel.cm) · [Implementação](IMPLEMENTACAO_KERNEL_C.md)

| Entrega | Resultado |
|---|---|
| 10F.4A · Perfil e ligação | `kernel-so`, emissão tipada das instruções privilegiadas, guarda própria, vetores em 0, 32, 40 e 41 e retomada independente do banco do último usuário. |
| 10F.4B · Shell | Seleção de 1–10 PIDs, validação, IDs repetidos, API esparsa, agrupamento por PID/ID/índice, indicadores, confirmação e retorno sem reset. |
| 10F.4C · Imagem experimental | 279 palavras emitidas a partir do C- e 49 de ligação, total de 328, PC máximo 327. HD com 8.192 palavras e IDs 0–10. |
| 10F.4D · ModelSim | 79/79 rodadas integradas, 5/5 ensaios do shell, guarda privilegiada e controle de desempenho aprovados. |

Recompilar os dez fontes aprovados com o compilador desta etapa produziu os mesmos SHA-256 dos binários da 10F.3. A imagem usa os arquivos já aprovados como payload. Os 36 hashes de hardware inventariados na 10F.1 conferiram antes e depois das regressões, inclusive a imagem nominal da 10E. [Hashes dos executáveis](evidencias/compilador/resultados.json) · [Controle de hardware](imagens/sha256_hardware_depois.json)

O kernel ocupa 128–455 no HD. Os dez programas ocupam 456–1.672 e somam 1.217 palavras. Há 1.545 palavras de código, com catálogo em 0–54 e reserva até a origem do kernel. O primeiro endereço após todos os programas é 1.673, com 6.519 palavras de preenchimento até o fim do HD. A imagem completa tem SHA-256 `a17781dd0a55b0decd284ac1337f2dc3c9fac70ba0fea6ae9f1391b8109b8ce0`. [Imagem experimental](imagens/hd_10f4.mem) · [Manifesto](imagens/hd_10f4.json)

As mensagens de rejeição e de guarda de usuário continuam numéricas, conforme o protocolo existente de OUTPUT. A configuração esparsa foi demonstrada por uma variante C- dirigida. O menu nominal usa PIDs consecutivos. A 10F.4 valida a integração em simulação. Full Compilation e preparação para a placa pertencem à próxima etapa.

[Interface do compilador](INTERFACE_KERNEL_COMPILADOR.md) · [Mapa de memória](MAPA_MEMORIA_KERNEL.md) · [Vetores e ligação](VETORES_E_LIGACAO.md) · [Regressões e reprodução](RESULTADOS_REGRESSOES.md) · [Comparação medida](COMPARACAO_KERNEL_10E_10F4.md)
